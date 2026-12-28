import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/theme/app_icons.dart';
import '../../core/utils/identifiants.dart';
import '../../core/utils/normalisation.dart';
import '../../core/utils/validateurs.dart';
import '../../models/enums.dart';
import '../../models/suivi.dart';
import '../../models/vehicule.dart';
import '../../services/app_services.dart';
import '../../services/stockage_images.dart';
import '../../widgets/boutons.dart';
import '../../widgets/champs.dart';
import '../../widgets/choix_photo.dart';
import '../../widgets/dialogues.dart';

class VehiculeFormScreen extends StatefulWidget {
  const VehiculeFormScreen({this.vehicule, super.key});

  /// Vide pour une création.
  final Vehicule? vehicule;

  static Future<void> ouvrir(BuildContext context, [Vehicule? vehicule]) => Navigator.push(
    context,
    MaterialPageRoute<void>(builder: (_) => VehiculeFormScreen(vehicule: vehicule)),
  );

  @override
  State<VehiculeFormScreen> createState() => _VehiculeFormScreenState();
}

class _VehiculeFormScreenState extends State<VehiculeFormScreen> {
  final _formulaire = GlobalKey<FormState>();
  late final _ancien = widget.vehicule;
  late final _plaque = TextEditingController(text: _ancien?.immatriculation);
  late final _marque = TextEditingController(text: _ancien?.marque);
  late final _modele = TextEditingController(text: _ancien?.modele);
  late final _capacite = TextEditingController(text: _nombre(_ancien?.capaciteReservoir));
  late final _kilometrage = TextEditingController(text: _nombre(_ancien?.kilometrage));
  late TypeVehicule _type = _ancien?.type ?? TypeVehicule.voiture;
  late TypeCarburant _carburant = _ancien?.carburant ?? TypeCarburant.gasoil;
  late EtatVehicule _etat = _ancien?.etat ?? EtatVehicule.actif;
  Uint8List? _photo;
  bool _enCours = false;

  static String _nombre(num? valeur) {
    if (valeur == null) return '';
    return valeur == valeur.roundToDouble() ? '${valeur.round()}' : '$valeur';
  }

  @override
  void dispose() {
    for (final c in [_plaque, _marque, _modele, _capacite, _kilometrage]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _enregistrer() async {
    if (!_formulaire.currentState!.validate()) return;
    setState(() => _enCours = true);
    final services = Services.of(context);
    final id = _ancien?.id ?? nouvelIdentifiant();
    final kilometrage = Validateurs.lireNombre(_kilometrage.text)!.round();
    final releveInchange = kilometrage == _ancien?.kilometrage;
    final vehicule = Vehicule(
      id: id,
      immatriculation: Normalisation.plaque(_plaque.text),
      marque: _marque.text.trim(),
      modele: _modele.text.trim(),
      type: _type,
      carburant: _carburant,
      capaciteReservoir: Validateurs.lireNombre(_capacite.text)!,
      kilometrage: kilometrage,
      // Un relevé saisi à la main sert de référence quelle que soit la date
      // du ticket ; celui d'un bon validé garde la date de ce bon.
      kilometrageLe: releveInchange
          ? _ancien!.kilometrageLe
          : DateTime.fromMillisecondsSinceEpoch(0),
      etat: _etat,
      photo: _photo == null ? _ancien?.photo : nouveauNomImage('vehicule', id),
      archive: _ancien?.archive ?? false,
      demo: _ancien?.demo ?? false,
      suivi: _ancien?.suivi ?? Suivi.nouveau(),
    );
    try {
      await services.vehicules.enregistrer(vehicule, photo: _photo);
      if (!mounted) return;
      afficherSucces(context, _ancien == null ? 'Véhicule ajouté.' : 'Véhicule modifié.');
      Navigator.pop(context);
    } on Object catch (e) {
      if (!mounted) return;
      afficherErreur(context, e);
      setState(() => _enCours = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_ancien == null ? 'Nouveau véhicule' : 'Modifier le véhicule')),
      body: Form(
        key: _formulaire,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            ChampPhoto(
              icone: AppIcons.vehicule,
              nouvelle: _photo,
              actuelle: _ancien?.photo,
              onChange: (p) => setState(() => _photo = p),
            ),
            ChampTexte(
              libelle: 'Immatriculation',
              controleur: _plaque,
              indice: 'DK-4521-AB',
              majuscules: TextCapitalization.characters,
              validateur: Validateurs.immatriculation,
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: ChampTexte(
                    libelle: 'Marque',
                    controleur: _marque,
                    majuscules: TextCapitalization.words,
                    validateur: (v) => Validateurs.obligatoire(v, 'La marque'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ChampTexte(
                    libelle: 'Modèle',
                    controleur: _modele,
                    majuscules: TextCapitalization.words,
                    validateur: (v) => Validateurs.obligatoire(v, 'Le modèle'),
                  ),
                ),
              ],
            ),
            CadreChamp(
              libelle: 'Type de véhicule',
              child: ChoixSegmente<TypeVehicule>(
                options: TypeVehicule.values,
                valeur: _type,
                afficher: (t) => t.libelle,
                onChange: (t) => setState(() => _type = t),
              ),
            ),
            CadreChamp(
              libelle: 'Carburant',
              child: ChoixSegmente<TypeCarburant>(
                options: TypeCarburant.values,
                valeur: _carburant,
                afficher: (c) => c.libelle,
                onChange: (c) => setState(() => _carburant = c),
              ),
            ),
            ChampTexte.nombre(
              libelle: 'Capacité du réservoir',
              controleur: _capacite,
              unite: 'litres',
              validateur: (v) => Validateurs.nombrePositif(v, 'La capacité'),
            ),
            ChampTexte.nombre(
              libelle: 'Kilométrage actuel',
              controleur: _kilometrage,
              unite: 'km',
              action: TextInputAction.done,
              validateur: (v) => Validateurs.entierPositifOuNul(v, 'Le kilométrage'),
            ),
            CadreChamp(
              libelle: 'État',
              child: ChoixSegmente<EtatVehicule>(
                options: EtatVehicule.values,
                valeur: _etat,
                afficher: (e) => e.libelle,
                onChange: (e) => setState(() => _etat = e),
              ),
            ),
            const SizedBox(height: 8),
            BoutonPrincipal(texte: 'Enregistrer', enCours: _enCours, onPressed: _enregistrer),
          ],
        ),
      ),
    );
  }
}
