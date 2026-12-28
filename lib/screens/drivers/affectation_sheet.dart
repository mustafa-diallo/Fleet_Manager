import 'package:flutter/material.dart';

import '../../models/conducteur.dart';
import '../../models/vehicule.dart';
import '../../services/app_services.dart';
import '../../widgets/boutons.dart';
import '../../widgets/champs.dart';
import '../../widgets/dialogues.dart';

/// Panneau d'affectation, ouvert depuis un véhicule ou depuis un conducteur.
class AffectationSheet extends StatefulWidget {
  const AffectationSheet._({this.vehicule, this.conducteur});

  final Vehicule? vehicule;
  final Conducteur? conducteur;

  static Future<void> pourVehicule(BuildContext context, Vehicule vehicule) =>
      _ouvrir(context, AffectationSheet._(vehicule: vehicule));

  static Future<void> pourConducteur(BuildContext context, Conducteur conducteur) =>
      _ouvrir(context, AffectationSheet._(conducteur: conducteur));

  static Future<void> _ouvrir(BuildContext context, Widget panneau) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => panneau,
  );

  @override
  State<AffectationSheet> createState() => _AffectationSheetState();
}

class _AffectationSheetState extends State<AffectationSheet> {
  final _formulaire = GlobalKey<FormState>();
  late Vehicule? _vehicule = widget.vehicule;
  late Conducteur? _conducteur = widget.conducteur;
  DateTime _debut = DateTime.now();
  List<Vehicule> _vehicules = [];
  List<Conducteur> _conducteurs = [];
  bool _enCours = false;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    final services = Services.of(context);
    final vehicules = await services.vehicules.lister();
    final conducteurs = await services.conducteurs.lister(actifsSeulement: true);
    if (!mounted) return;
    setState(() {
      _vehicules = vehicules;
      _conducteurs = conducteurs;
    });
  }

  Future<void> _affecter() async {
    if (!_formulaire.currentState!.validate()) return;
    setState(() => _enCours = true);
    try {
      await Services.of(
        context,
      ).affectations.affecter(vehicule: _vehicule!, conducteur: _conducteur!, debut: _debut);
      if (!mounted) return;
      afficherSucces(context, '${_conducteur!.nomComplet} est affecté au ${_vehicule!.libelle}.');
      Navigator.pop(context);
    } on Object catch (e) {
      if (!mounted) return;
      setState(() => _enCours = false);
      Navigator.pop(context);
      afficherErreur(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Form(
          key: _formulaire,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Nouvelle affectation', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 18),
              if (widget.vehicule == null)
                ChampChoix<Vehicule>(
                  libelle: 'Véhicule',
                  valeur: _vehicule,
                  options: _vehicules,
                  afficher: (v) => v.libelle,
                  detail: (v) => v.immatriculation,
                  onChange: (v) => setState(() => _vehicule = v),
                ),
              if (widget.conducteur == null)
                ChampChoix<Conducteur>(
                  libelle: 'Conducteur',
                  valeur: _conducteur,
                  options: _conducteurs,
                  afficher: (c) => c.nomComplet,
                  detail: (c) => c.telephone,
                  onChange: (c) => setState(() => _conducteur = c),
                ),
              ChampDate(
                libelle: 'À partir du',
                valeur: _debut,
                onChange: (d) => setState(() => _debut = d),
              ),
              Text(
                'Si le véhicule a déjà un conducteur, son affectation prendra fin à cette date.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 18),
              BoutonPrincipal(texte: 'Affecter', enCours: _enCours, onPressed: _affecter),
            ],
          ),
        ),
      ),
    );
  }
}
