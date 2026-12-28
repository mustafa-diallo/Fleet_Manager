import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import 'drivers/conducteurs_screen.dart';
import 'stations/stations_screen.dart';
import 'vehicles/vehicules_screen.dart';

/// Regroupe les trois référentiels gérés par le gestionnaire.
class FlotteScreen extends StatelessWidget {
  const FlotteScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Flotte'),
          bottom: TabBar(
            labelStyle: Theme.of(context).textTheme.labelLarge,
            labelColor: AppColors.marine,
            unselectedLabelColor: AppColors.texteSecondaire,
            indicatorColor: AppColors.bleu,
            indicatorSize: TabBarIndicatorSize.label,
            dividerColor: AppColors.bordure,
            labelPadding: const EdgeInsets.symmetric(horizontal: 4),
            tabs: const [_Onglet('Véhicules'), _Onglet('Conducteurs'), _Onglet('Stations')],
          ),
        ),
        body: const TabBarView(
          children: [VehiculesScreen(), ConducteursScreen(), StationsScreen()],
        ),
      ),
    );
  }
}

class _Onglet extends StatelessWidget {
  const _Onglet(this.texte);

  final String texte;

  @override
  Widget build(BuildContext context) => Tab(
    child: FittedBox(fit: BoxFit.scaleDown, child: Text(texte)),
  );
}
