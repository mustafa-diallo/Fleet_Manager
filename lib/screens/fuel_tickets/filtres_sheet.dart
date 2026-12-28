import 'package:flutter/material.dart';

import '../../models/conducteur.dart';
import '../../models/enums.dart';
import '../../models/station.dart';
import '../../models/vehicule.dart';
import '../../repositories/filtre_bons.dart';
import '../../services/app_services.dart';
import '../../services/droits.dart';
import '../../widgets/boutons.dart';
import '../../widgets/champs.dart';

/// Panneau des filtres détaillés de la liste des bons.
class FiltresSheet extends StatefulWidget {
  const FiltresSheet._(this.initial);

  final FiltreBons initial;

  static Future<FiltreBons?> ouvrir(BuildContext context, FiltreBons initial) =>
      showModalBottomSheet<FiltreBons>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (_) => FiltresSheet._(initial),
      );

  @override
  State<FiltresSheet> createState() => _FiltresSheetState();
}

class _FiltresSheetState extends State<FiltresSheet> {
  late DateTime? _debut = widget.initial.debut;
  late DateTime? _fin = widget.initial.fin;
  late String? _vehiculeId = widget.initial.vehiculeId;
  late String? _conducteurId = widget.initial.conducteurId;
  late String? _stationId = widget.initial.stationId;
  late TypeCarburant? _carburant = widget.initial.carburant;

  List<Vehicule> _vehicules = [];
  List<Conducteur> _conducteurs = [];
  List<Station> _stations = [];

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    final s = Services.of(context);
    final vehicules = await s.vehicules.lister();
    final conducteurs = await s.conducteurs.lister();
    final stations = await s.stations.lister();
    if (!mounted) return;
    setState(() {
      _vehicules = vehicules;
      _conducteurs = conducteurs;
      _stations = stations;
    });
  }

  void _appliquer() => Navigator.pop(
    context,
    FiltreBons(
      recherche: widget.initial.recherche,
      statut: widget.initial.statut,
      debut: _debut,
      fin: _fin,
      vehiculeId: _vehiculeId,
      conducteurId: _conducteurId,
      stationId: _stationId,
      carburant: _carburant,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final gestion = Services.of(context).session.peut(Permission.voirToutLaFlotte);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Filtrer les bons', style: Theme.of(context).textTheme.titleLarge),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(
                    context,
                    FiltreBons(recherche: widget.initial.recherche, statut: widget.initial.statut),
                  ),
                  child: const Text('Tout effacer'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ChampDate(
                    libelle: 'Du',
                    valeur: _debut,
                    onChange: (d) => setState(() => _debut = d),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ChampDate(
                    libelle: 'Au',
                    valeur: _fin,
                    onChange: (d) => setState(() => _fin = d),
                  ),
                ),
              ],
            ),
            ChampChoix<Vehicule>(
              libelle: 'Véhicule',
              valeur: _vehicules.where((v) => v.id == _vehiculeId).firstOrNull,
              options: _vehicules,
              afficher: (v) => v.libelle,
              detail: (v) => v.immatriculation,
              obligatoire: false,
              onChange: (v) => setState(() => _vehiculeId = v?.id),
            ),
            if (gestion)
              ChampChoix<Conducteur>(
                libelle: 'Conducteur',
                valeur: _conducteurs.where((c) => c.id == _conducteurId).firstOrNull,
                options: _conducteurs,
                afficher: (c) => c.nomComplet,
                obligatoire: false,
                onChange: (c) => setState(() => _conducteurId = c?.id),
              ),
            ChampChoix<Station>(
              libelle: 'Station',
              vide: 'Toutes',
              valeur: _stations.where((s) => s.id == _stationId).firstOrNull,
              options: _stations,
              afficher: (s) => s.nom,
              obligatoire: false,
              onChange: (s) => setState(() => _stationId = s?.id),
            ),
            ChampChoix<TypeCarburant>(
              libelle: 'Carburant',
              valeur: _carburant,
              options: TypeCarburant.values,
              afficher: (c) => c.libelle,
              obligatoire: false,
              onChange: (c) => setState(() => _carburant = c),
            ),
            const SizedBox(height: 4),
            BoutonPrincipal(texte: 'Appliquer les filtres', onPressed: _appliquer),
          ],
        ),
      ),
    );
  }
}
