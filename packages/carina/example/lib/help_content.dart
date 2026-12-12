import 'package:carina/help.dart';
import 'package:flutter/material.dart';

import 'about_content.dart';
import 'carina.g.dart';

/// The answer behind the one question the word "repot" appears in.
///
/// Named so the integration suite can search for a query that narrows the FAQ
/// to a single entry and then assert the body it opened.
const gardenFaqRepotAnswer =
    'When roots show through the drainage holes, or the plant dries out '
    'within a day of watering. Spring is the kindest time.';

/// Label of the link under that answer.
const gardenFaqRepotLinkLabel = 'Watering guide';

/// What following that link puts on screen.
const gardenWateringGuide = 'Water when the top inch of soil is dry.';

/// Label of the hub row that opens the licence list.
const gardenLicencesRowLabel = 'Open-source licences';

/// Everything Carina Garden's help surface renders.
///
/// Carina ships the structure and five structural labels — "Help", "FAQ",
/// "Back", the search hint and the empty-results line. Every question, answer,
/// category and row label below is this app's copy, passed in at the call
/// site. Replace the lot with yours; the surface does not change.
HelpContent gardenHelp(BuildContext context) => HelpContent(
  sections: [
    gardenAbout(context),
    HelpSection(
      title: 'Carina Garden',
      rows: [
        const HelpFaqRow(),
        HelpActionRow(
          icon: Icons.description_outlined,
          label: gardenLicencesRowLabel,
          onTap: () => showLicensePage(
            context: context,
            applicationName: gardenDisplayName(Localizations.localeOf(context)),
            applicationVersion: carinaAppVersion,
          ),
        ),
      ],
    ),
  ],
  faq: [
    const HelpFaqEntry(
      category: 'Care',
      question: 'How often should I water?',
      answer:
          'Succulents every three weeks, ferns twice a week, everything '
          'else when the soil has dried out.',
    ),
    HelpFaqEntry(
      category: 'Care',
      question: 'When should I repot?',
      answer: gardenFaqRepotAnswer,
      link: HelpFaqLink(
        label: gardenFaqRepotLinkLabel,
        onFollow: () => ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text(gardenWateringGuide))),
      ),
    ),
    const HelpFaqEntry(
      category: 'The app',
      question: 'What does the long press do?',
      answer:
          'It opens the menu this app wrote: water, repot and remove. The '
          'gesture is the framework\'s, the words are the app\'s.',
    ),
    const HelpFaqEntry(
      category: 'The app',
      question: 'Why is the shelf ordered this way?',
      answer:
          'Thirstiest first. The framework sorts by "last opened"; here '
          'that field holds the day a plant was last watered.',
    ),
    const HelpFaqEntry(
      question: 'Where did my plant go?',
      answer: 'Removing a plant deletes its row. There is no undo yet.',
    ),
  ],
);
