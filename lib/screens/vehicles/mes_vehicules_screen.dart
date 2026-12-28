import 'package:flutter/material.dart';

import '../../core/theme/app_icons.dart';
import '../../models/vehicule.dart';
import '../../widgets/etats.dart';
import 'vehicules_screen.dart';

/// Véhicules actuellement confiés au conducteur connecté.
class MesVehiculesScreen extends StatelessWidget {
  const MesVehiculesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mes véhicules')),
      body: Chargeur<List<Vehicule>>(
        charger: (s) async {
          final fiche = await s.conducteurs.maFiche();
          return fiche == null ? [] : s.vehicules.affectesA(fiche.id);
        },
        construire: (context, vehicules) => vehicules.isEmpty
            ? const EtatVide(
                icone: AppIcons.vehicule,
                titre: 'Aucun véhicule affecté',
                message: 'Votre gestionnaire doit vous confier un véhicule.',
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                children: [for (final v in vehicules) CarteVehicule(v)],
              ),
      ),
    );
  }
}
