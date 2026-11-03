import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../design_system/theme/colors.dart';
import '../design_system/theme/spacing.dart';
import '../design_system/theme/typography.dart';
import '../services/external_link_launcher.dart';

/// One run of description text; [href] non-null means the source linked it,
/// and the run owns the recognizer that opens it.
class _Run {
  _Run(this.text, [this.href]);

  final String text;
  final String? href;

  /// Built with the run and disposed with it. A recognizer per link per
  /// rebuild would leak one for every frame the page is on screen.
  TapGestureRecognizer? recognizer;
}

/// The source's description, in the source's own words: its paragraphs, its
/// inline links, nothing truncated and nothing reworded.
///
/// The markup is walked once, when the widget is built into the tree — not per
/// frame. An acquisition in progress rebuilds the page several times a second,
/// and re-parsing a block on every one of them is work nobody asked for.
class CatalogItemDescription extends StatefulWidget {
  /// Renders [markup], or [text] where the source sent no markup.
  const CatalogItemDescription({
    super.key,
    this.markup,
    this.text,
    this.linkTitles = const {},
    this.launch = launchUrl,
  });

  /// The description's own markup, or null where the source sent plain text.
  final String? markup;

  /// The plain-text description, used when there is no markup.
  final String? text;

  /// The titles of every link on the entry, so a paragraph that only repeats
  /// one of them can go: the sentence goes, the link stays — it is one of the
  /// ways out.
  final Set<String> linkTitles;

  /// Injected so a test asserts the call instead of opening a browser.
  final ExternalUrlLaunch launch;

  @override
  State<CatalogItemDescription> createState() => _CatalogItemDescriptionState();
}

class _CatalogItemDescriptionState extends State<CatalogItemDescription> {
  var _paragraphs = const <List<_Run>>[];

  @override
  void initState() {
    super.initState();
    _parse();
  }

  @override
  void didUpdateWidget(CatalogItemDescription oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.markup != oldWidget.markup || widget.text != oldWidget.text) {
      _parse();
    }
  }

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  /// The runs own their recognizers, so they are drained exactly when the runs
  /// they belong to are replaced.
  void _disposeRecognizers() {
    for (final paragraph in _paragraphs) {
      for (final run in paragraph) {
        run.recognizer?.dispose();
      }
    }
  }

  void _parse() {
    _disposeRecognizers();
    final markup = widget.markup;
    final paragraphs = markup == null
        ? _plainParagraphs(widget.text)
        : _markupParagraphs(markup);
    _paragraphs = [
      for (final paragraph in paragraphs)
        if (!_repeatsALink(paragraph, widget.linkTitles)) paragraph,
    ];
    for (final paragraph in _paragraphs) {
      for (final run in paragraph) {
        final href = run.href;
        if (href == null) continue;
        run.recognizer = TapGestureRecognizer()
          ..onTap = () => launchExternalWebUrl(href, launch: widget.launch);
      }
    }
  }

  /// Plain text: a blank line ends a paragraph, which is the only structure a
  /// source that sent none can be read to have.
  static List<List<_Run>> _plainParagraphs(String? text) => [
    for (final block in (text ?? '').split(RegExp(r'\n\s*\n')))
      if (block.trim().isNotEmpty) [_Run(block.trim())],
  ];

  /// One tag: whether it closes, what it is called, and its attributes.
  static final RegExp _tag = RegExp(r'<\s*(/?)\s*([a-zA-Z0-9]+)([^>]*)>');

  /// The address an opening anchor carries, in either quote.
  static final RegExp _href = RegExp(
    '''href\\s*=\\s*(?:"([^"]*)"|'([^']*)')''',
  );

  static final RegExp _entity = RegExp(r'&(#x?[0-9a-fA-F]+|[a-zA-Z]+);');

  static const Map<String, String> _namedEntities = {
    'amp': '&',
    'lt': '<',
    'gt': '>',
    'quot': '"',
    'apos': "'",
    'nbsp': '\u00a0',
  };

  /// Markup: `<p>` and `<br>` end a paragraph, `<a href>` becomes a linked
  /// run, and every other element contributes its own text —
  /// `<strong>Series:</strong>` contributes `Series:` and nothing else.
  ///
  /// ponytail: a tag scanner over the subset descriptions are written in, not
  /// an HTML parser — carina takes no XML dependency for one widget. Markup
  /// that nests an anchor inside an anchor, or carries a `>` inside an
  /// attribute value, renders as text; move to a real parser if a source is
  /// found that needs one.
  static List<List<_Run>> _markupParagraphs(String markup) {
    final paragraphs = <List<_Run>>[];
    var current = <_Run>[];
    String? href;
    var cursor = 0;

    void flush() {
      if (current.any((run) => run.text.trim().isNotEmpty)) {
        paragraphs.add(current);
      }
      current = [];
    }

    void addText(String raw) {
      final text = _decode(raw).replaceAll(RegExp(r'\s+'), ' ');
      if (text.trim().isEmpty && current.isEmpty) return;
      current.add(_Run(text, href));
    }

    for (final match in _tag.allMatches(markup)) {
      addText(markup.substring(cursor, match.start));
      cursor = match.end;
      final closing = match[1] == '/';
      switch (match[2]!.toLowerCase()) {
        case 'br' || 'p':
          flush();
        case 'a':
          href = closing ? null : _hrefIn(match[3]!);
      }
    }
    addText(markup.substring(cursor));
    flush();
    return paragraphs;
  }

  /// The address in one tag's attributes, or null where it carries none.
  static String? _hrefIn(String attributes) {
    final match = _href.firstMatch(attributes);
    return match == null ? null : (match[1] ?? match[2]);
  }

  /// The handful of entities a description carries, plus numeric references.
  static String _decode(String raw) => raw.replaceAllMapped(_entity, (match) {
    final body = match[1]!;
    if (!body.startsWith('#')) {
      return _namedEntities[body.toLowerCase()] ?? match[0]!;
    }
    final hex = body.startsWith('#x') || body.startsWith('#X');
    final digits = body.substring(hex ? 2 : 1);
    final code = int.tryParse(digits, radix: hex ? 16 : 10);
    return code == null ? match[0]! : String.fromCharCode(code);
  });

  /// Whether [paragraph] only repeats something the source already published
  /// as a link.
  ///
  /// Comparison is case-insensitive, on the paragraph's text with a leading
  /// "Label:" removed, against link titles with their trailing ellipsis
  /// trimmed.
  static bool _repeatsALink(List<_Run> paragraph, Set<String> linkTitles) {
    if (linkTitles.isEmpty) return false;
    final text = paragraph
        .map((run) => run.text)
        .join()
        .replaceFirst(RegExp(r'^[^:]{1,30}:\s*'), '')
        .trim()
        .toLowerCase();
    if (text.isEmpty) return false;
    return linkTitles.any(
      (title) => _trimEllipsis(title).toLowerCase() == text,
    );
  }

  static String _trimEllipsis(String title) =>
      title.trim().replaceFirst(RegExp(r'(…|\.\.\.)$'), '').trim();

  @override
  Widget build(BuildContext context) {
    if (_paragraphs.isEmpty) return const SizedBox.shrink();
    final colors = context.carinaColors;
    final body = CarinaTypography.body.copyWith(color: colors.label);
    final link = body.copyWith(color: colors.primary);

    return Semantics(
      container: true,
      readOnly: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final paragraph in _paragraphs)
            Padding(
              padding: const EdgeInsets.only(bottom: CarinaSpacing.sm),
              child: Text.rich(
                TextSpan(
                  children: [
                    for (final run in paragraph)
                      TextSpan(
                        text: run.text,
                        style: run.href == null ? body : link,
                        recognizer: run.recognizer,
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
