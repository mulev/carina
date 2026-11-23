import 'package:carina/collection.dart';
import 'package:carina/design_system.dart';
import 'package:carina/help.dart';
import 'package:flutter/material.dart';

import 'catalog_screen.dart';
import 'garden.dart';
import 'guidance_lessons.dart';
import 'help_content.dart';
import 'l10n/app_localizations.dart';
import 'plant.dart';
import 'viewer_screen.dart';

/// The app's first screen: every plant it holds, as a grid.
///
/// Carina owns the grid, the cards, the long-press menu, the app bar and the
/// empty state. What a plant is, where the list comes from, what opening one
/// means and what the menu says are this app's.
class PlantCollectionScreen extends StatefulWidget {
  /// Shows [garden].
  const PlantCollectionScreen({required this.garden, super.key});

  /// Identifies the help affordance, for the integration suite.
  static const helpButtonKey = Key('collection_help');

  /// The plants on the shelf, and the three things this app does to one.
  final Garden garden;

  @override
  State<PlantCollectionScreen> createState() => _PlantCollectionScreenState();
}

class _PlantCollectionScreenState extends State<PlantCollectionScreen> {
  @override
  void initState() {
    super.initState();
    widget.garden.addListener(_rebuild);
  }

  @override
  void didUpdateWidget(covariant PlantCollectionScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.garden, widget.garden)) {
      oldWidget.garden.removeListener(_rebuild);
      widget.garden.addListener(_rebuild);
    }
  }

  @override
  void dispose() {
    widget.garden.removeListener(_rebuild);
    super.dispose();
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  Future<void> _add() => widget.garden.plant(
    Plant(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      nickname: 'New plant',
      species: const Species(
        commonName: 'Basil',
        latinName: 'Ocimum basilicum',
        kind: PlantKind.herb,
      ),
      addedAt: DateTime.now().toUtc(),
      lastWatered: DateTime.now().toUtc(),
    ),
  );

  void _open(Plant plant) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) => PlantViewerScreen(item: plant),
    ),
  );

  void _browse() => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (context) => const CatalogScreen()));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: CarinaAppBar(
        title: l10n.appTitle,
        actions: [
          IconButton(
            icon: const Icon(Icons.travel_explore),
            tooltip: l10n.browseCatalog,
            onPressed: _browse,
          ),
          IconButton(
            key: PlantCollectionScreen.helpButtonKey,
            icon: const Icon(Icons.help_outline),
            tooltip: l10n.helpTooltip,
            onPressed: () => HelpSheet.show(
              context,
              contentBuilder: (context, _) => gardenHelp(context),
            ),
          ),
        ],
      ),
      floatingActionButton: CarinaFab(onPressed: _add),
      body: CollectionGrid<Plant>(
        items: widget.garden.plants,
        onOpen: _open,
        actions: widget.garden.actionsFor,
        emptyState: Text(l10n.emptyCollection),
        firstCellKey: guidanceAnchor,
      ),
    );
  }
}
