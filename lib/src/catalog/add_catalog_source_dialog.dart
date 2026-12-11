import 'package:flutter/material.dart';

import '../design_system/components/button.dart';
import '../design_system/components/dialog.dart';
import '../design_system/components/loading_indicator.dart';
import '../design_system/components/text_field.dart';
import '../design_system/theme/spacing.dart';
import '../l10n/carina_l10n_context.dart';
import 'catalog_source.dart';

/// What a probed address turned out to be: the name the source answered with,
/// and the address as it was typed.
typedef CatalogSourceCandidate = ({String title, String address});

/// Collects an address for a new source and checks that it answers.
///
/// Carina saves nothing: the dialog hands the caller a candidate and the app
/// decides what keeping it means.
class AddCatalogSourceDialog extends StatefulWidget {
  /// Probes typed addresses through [source].
  const AddCatalogSourceDialog({
    required this.source,
    super.key,
    this.isAlreadySaved,
  });

  /// Where a typed address is asked whether it answers.
  final CatalogSource source;

  /// Whether the list already holds an address. Null treats every address as
  /// new.
  final bool Function(String address)? isAlreadySaved;

  /// Raises the dialog, completing with the candidate the reader added, or
  /// null when they left without one.
  static Future<CatalogSourceCandidate?> show({
    required BuildContext context,
    required CatalogSource source,
    bool Function(String address)? isAlreadySaved,
  }) => showDialog<CatalogSourceCandidate>(
    context: context,
    builder: (context) =>
        AddCatalogSourceDialog(source: source, isAlreadySaved: isAlreadySaved),
  );

  @override
  State<AddCatalogSourceDialog> createState() => _AddCatalogSourceDialogState();
}

class _AddCatalogSourceDialogState extends State<AddCatalogSourceDialog> {
  final TextEditingController _address = TextEditingController();
  bool _checking = false;
  String? _error;

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final l10n = context.carinaL10n;
    final address = _address.text.trim();
    if (address.isEmpty) return;
    if (widget.isAlreadySaved?.call(address) ?? false) {
      setState(() => _error = l10n.catalogSourceAlreadySaved(address));
      return;
    }
    setState(() {
      _checking = true;
      _error = null;
    });
    try {
      // The front page itself, not the record: a source that cannot be read
      // is not one to save, and a record is the one answer that never fails.
      final feed = await widget.source.fetch(Uri.parse(address));
      if (!mounted) return;
      Navigator.of(context).pop((title: feed.title, address: address));
    } on Object catch (_) {
      if (!mounted) return;
      setState(() {
        _checking = false;
        _error = l10n.catalogAddSourceUnreachable;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.carinaL10n;
    return CarinaDialog(
      title: l10n.catalogAddSourceTitle,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CarinaTextField(
            controller: _address,
            hintText: l10n.catalogAddSourceHint,
            errorText: _error,
            enabled: !_checking,
            autofocus: true,
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.go,
            autocorrect: false,
            onSubmitted: (_) => _add(),
          ),
          if (_checking) ...[
            const SizedBox(height: CarinaSpacing.md),
            const Center(child: CarinaLoadingIndicator()),
          ],
        ],
      ),
      actions: [
        CarinaButton.text(
          label: l10n.commonCancel,
          onPressed: _checking ? null : () => Navigator.of(context).pop(),
        ),
        CarinaButton.primary(
          label: l10n.catalogAddSourceAction,
          onPressed: _checking ? null : _add,
        ),
      ],
    );
  }
}
