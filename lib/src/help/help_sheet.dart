import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../design_system/components/bottom_sheet.dart';
import '../design_system/components/icon_button.dart';
import '../design_system/theme/colors.dart';
import '../design_system/theme/spacing.dart';
import '../design_system/theme/typography.dart';
import '../l10n/carina_l10n_context.dart';
import 'help_content.dart';
import 'help_faq_view.dart';
import 'help_hub_view.dart';

enum _HelpView { hub, faq }

/// The help surface as a bottom sheet: the hub, and the FAQ view behind it.
///
/// An app that wants help as a page instead embeds [HelpHubView] and
/// [HelpFaqView] directly; this is the small-screen presentation of the same
/// two views.
class HelpSheet {
  const HelpSheet._();

  /// Identifies the hub view inside the sheet, for tests and for an app
  /// pointing a guidance lesson at it.
  static const hubKey = Key('help_view_hub');

  /// Identifies the FAQ view inside the sheet.
  static const faqKey = Key('help_view_faq');

  /// Opens the sheet over what [content] builds, and completes when it closes.
  ///
  /// [content] is a builder rather than a value because an answer can quote
  /// something that moves — a quota, a count, a setting — and the sheet is
  /// open while it moves. [refreshOn] is what says it moved: the sheet
  /// rebuilds on it and asks [content] again.
  static Future<void> show(
    BuildContext context, {
    required HelpContent Function(BuildContext context) content,
    Listenable? refreshOn,
  }) => CarinaBottomSheet.show(
    context: context,
    initialChildSize: 0.85,
    maxChildSize: 0.85,
    builder: (scrollController) => _HelpSheetContent(
      content: content,
      refreshOn: refreshOn,
      scrollController: scrollController,
    ),
  );
}

class _HelpSheetContent extends StatefulWidget {
  const _HelpSheetContent({
    required this.content,
    required this.scrollController,
    this.refreshOn,
  });

  final HelpContent Function(BuildContext context) content;
  final Listenable? refreshOn;
  final ScrollController scrollController;

  @override
  State<_HelpSheetContent> createState() => _HelpSheetContentState();
}

class _HelpSheetContentState extends State<_HelpSheetContent> {
  _HelpView _view = _HelpView.hub;

  // Both views share the sheet's one controller, so a view change without a
  // jump would land the new view at the old view's offset.
  void _show(_HelpView view) {
    setState(() => _view = view);
    if (widget.scrollController.hasClients) {
      widget.scrollController.jumpTo(0);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    // Nothing to listen to is the common case: a sheet whose answers are
    // fixed rebuilds on a view change and no more.
    listenable: widget.refreshOn ?? Listenable.merge(const []),
    builder: (context, _) {
      final content = widget.content(context);
      // The donor read `Platform.isAndroid` from `dart:io`, which throws on
      // web and cannot be driven from a widget test.
      final isAndroid = defaultTargetPlatform == TargetPlatform.android;
      return PopScope(
        canPop: !isAndroid || _view == _HelpView.hub,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && isAndroid) _show(_HelpView.hub);
        },
        child: CarinaBottomSheet(
          titleWidget: _buildTitle(context),
          content: switch (_view) {
            _HelpView.hub => HelpHubView(
              key: HelpSheet.hubKey,
              content: content,
              onOpenFaq: () => _show(_HelpView.faq),
              scrollController: widget.scrollController,
            ),
            _HelpView.faq => HelpFaqView(
              key: HelpSheet.faqKey,
              entries: content.faq,
              scrollController: widget.scrollController,
            ),
          },
        ),
      );
    },
  );

  Widget _buildTitle(BuildContext context) {
    final colors = context.carinaColors;
    final style = CarinaTypography.headline.copyWith(color: colors.label);

    if (_view == _HelpView.hub) {
      return Text(context.carinaL10n.helpTitle, style: style);
    }

    return Row(
      children: [
        Padding(
          padding: const EdgeInsets.only(right: CarinaSpacing.sm),
          child: CarinaIconButton(
            icon: Icons.arrow_back_ios_new,
            onPressed: () => _show(_HelpView.hub),
            // Flutter already translates its own back affordance in every
            // locale carina ships, so this label costs no ARB key.
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          ),
        ),
        Expanded(
          child: Text(
            context.carinaL10n.helpFaq,
            style: style,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
