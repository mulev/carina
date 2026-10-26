import 'package:flutter/material.dart';

import '../../l10n/carina_localizations.dart';
import '../design_system/components/button.dart';
import '../design_system/theme/spacing.dart';
import '../design_system/theme/typography.dart';
import '../l10n/language_display.dart';
import '../services/locale_notifier.dart';

/// Switches the running app to a chosen supported locale without touching the
/// device setting.
///
/// The override lives in [LocaleNotifier], so the app's `MaterialApp` must
/// read `LocaleNotifier.instance.locale` and rebuild on its notifications for
/// the choice to reach the screen.
class CarinaLocaleOverridePanel extends StatelessWidget {
  /// Creates the picker over [CarinaLocalizations.supportedLocales].
  const CarinaLocaleOverridePanel({super.key});

  @override
  Widget build(BuildContext context) {
    final current = LocaleNotifier.instance.locale;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.all(CarinaSpacing.lg),
          child: Text(
            current != null
                ? 'Override: ${current.toLanguageTag()}'
                : 'Using device locale',
            style: CarinaTypography.subheadline,
          ),
        ),
        if (current != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: CarinaSpacing.lg),
            child: CarinaButton.secondary(
              label: 'Reset to device default',
              onPressed: () {
                LocaleNotifier.instance.setLocale(null);
                Navigator.pop(context);
              },
            ),
          ),
        const SizedBox(height: CarinaSpacing.sm),
        const Divider(),
        Flexible(
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: CarinaLocalizations.supportedLocales.length,
            itemBuilder: (context, index) {
              final locale = CarinaLocalizations.supportedLocales[index];
              final tag = locale.toLanguageTag();
              final selected = current == locale;

              return ListTile(
                title: Text(localizedLanguageName(context, tag)),
                subtitle: Text(tag),
                trailing: selected ? const Icon(Icons.check) : null,
                selected: selected,
                onTap: () {
                  LocaleNotifier.instance.setLocale(locale);
                  Navigator.pop(context);
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
