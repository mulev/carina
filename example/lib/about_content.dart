import 'package:carina/design_system.dart';
import 'package:carina/help.dart';
import 'package:flutter/material.dart';

import 'carina.g.dart';
import 'l10n/app_localizations.dart';

/// The launcher name this app carries in [locale].
///
/// `app.display_names` is keyed by BCP-47 tag, so an exact tag wins, a bare
/// language is the next best answer, and `app.display_name` is what an app
/// that declared no override ships — which is Carina Garden's case today.
///
/// [names] and [fallback] default to the generated constants and are
/// parameters only so the lookup can be tested against a map this app does not
/// declare.
///
/// `resolveLocale` from `package:carina/utils.dart` is deliberately not used:
/// its no-match answer is a hardcoded `Locale('en')`, so a German device would
/// be handed an English override instead of falling through to [fallback].
String gardenDisplayName(
  Locale locale, {
  Map<String, String> names = carinaDisplayNames,
  String fallback = carinaAppName,
}) => names[locale.toLanguageTag()] ?? names[locale.languageCode] ?? fallback;

/// Carina Garden's About section: what the app is, and where to reach it.
///
/// Every value comes from `lib/carina.g.dart`, so `carina.yaml` is the only
/// place they are written. Carina ships the rows; the labels are this app's.
HelpSection gardenAbout(BuildContext context) {
  final l10n = AppLocalizations.of(context)!;
  return HelpSection(
    title: l10n.aboutSectionTitle,
    rows: [
      HelpCustomRow(
        child: _AboutFact(
          label: l10n.aboutVersionLabel,
          value: carinaAppVersion,
        ),
      ),
      // No url_launcher in this app's pubspec, and one dependency is a high
      // price for an address a user can read. The rows show the value.
      HelpActionRow(
        icon: Icons.mail_outline,
        label: l10n.aboutSupportLabel,
        showChevron: false,
        onTap: () => _show(context, carinaSupportEmail),
      ),
      HelpActionRow(
        icon: Icons.public,
        label: l10n.aboutHomepageLabel,
        showChevron: false,
        onTap: () => _show(context, carinaHomepage),
      ),
    ],
  );
}

void _show(BuildContext context, String value) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));

/// One label-and-value line, sized and padded like the rows carina draws
/// around it so the section reads as one list.
class _AboutFact extends StatelessWidget {
  const _AboutFact({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: CarinaSpacing.minTouchTarget,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: CarinaSpacing.lg),
      child: Row(
        children: [
          Expanded(child: Text(label, style: CarinaTypography.body)),
          Text(
            value,
            style: CarinaTypography.body.copyWith(
              color: context.carinaColors.secondaryLabel,
            ),
          ),
        ],
      ),
    ),
  );
}
