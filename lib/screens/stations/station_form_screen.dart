import 'package:flutter/material.dart';

import '../../core/theme/app_icons.dart';
import '../../core/utils/identifiants.dart';
import '../../core/utils/validateurs.dart';
import '../../models/enums.dart';
import '../../models/station.dart';
import '../../services/app_services.dart';
import '../../widgets/boutons.dart';
import '../../widgets/champs.dart';
import '../../widgets/dialogues.dart';

class StationFormScreen extends StatefulWidget {
  const StationFormScreen({this.station, super.key});

  final Station? station;

  static Future<void> ouvrir(BuildContext context, [Station? station]) => Navigator.push(
    context,
    MaterialPageRoute<void>(builder: (_) => StationFormScreen(station: station)),
  );

  @override
  State<StationFormScreen> createState() => _StationFormScreenState();
}

class _StationFormScreenState extends State<StationFormScreen> {
  final _formulaire = GlobalKey<FormState>();
  late final _ancienne = widget.station;
  late final _nom = TextEditingController(text: _ancienne?.nom);
  late final _ville = TextEditingController(text: _ancienne?.ville);
  late final _adresse = TextEditingController(text: _ancienne?.adresse);
  late final _contact = TextEditingController(text: _ancienne?.contact);
  late final Set<TypeCarburant> _carburants = {...?_ancienne?.carburants};
  bool _enCours = false;

  @override
  void dispose() {
    for (final c in [_nom, _ville, _adresse, _contact]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _enregistrer() async {
    if (!_formulaire.currentState!.validate()) return;
    setState(() => _enCours = true);
    try {
      await Services.of(context).stations.enregistrer(
        id: _ancienne?.id ?? nouvelIdentifiant(),
        nom: _nom.text,
        ville: _ville.text,
        adresse: _adresse.text,
        contact: _contact.text,
        carburants: _carburants.toList(),
        actif: _ancienne?.actif ?? true,
      );
      if (!mounted) return;
      afficherSucces(context, _ancienne == null ? 'Station ajoutée.' : 'Station modifiée.');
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
      appBar: AppBar(title: Text(_ancienne == null ? 'Nouvelle station' : 'Modifier la station')),
      body: Form(
        key: _formulaire,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            ChampTexte(
              libelle: 'Nom',
              controleur: _nom,
              icone: AppIcons.carburant,
              majuscules: TextCapitalization.words,
              validateur: (v) => Validateurs.obligatoire(v, 'Le nom'),
            ),
            ChampTexte(
              libelle: 'Ville',
              controleur: _ville,
              icone: AppIcons.batiment,
              majuscules: TextCapitalization.words,
              validateur: (v) => Validateurs.obligatoire(v, 'La ville'),
            ),
            ChampTexte(
              libelle: 'Adresse ou localisation',
              controleur: _adresse,
              icone: AppIcons.station,
              majuscules: TextCapitalization.sentences,
              validateur: (v) => Validateurs.obligatoire(v, "L'adresse"),
            ),
            ChampTexte(
              libelle: 'Contact',
              controleur: _contact,
              facultatif: true,
              icone: AppIcons.telephone,
              indice: '33 951 00 00',
              clavier: TextInputType.phone,
              action: TextInputAction.done,
              validateur: Validateurs.telephoneFacultatif,
            ),
            CadreChamp(
              libelle: 'Carburants disponibles',
              child: Column(
                children: [
                  for (final carburant in TypeCarburant.values)
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: Text(carburant.libelle),
                      value: _carburants.contains(carburant),
                      onChanged: (coche) => setState(() {
                        coche! ? _carburants.add(carburant) : _carburants.remove(carburant);
                      }),
                    ),
                ],
              ),
            ),
            BoutonPrincipal(texte: 'Enregistrer', enCours: _enCours, onPressed: _enregistrer),
          ],
        ),
      ),
    );
  }
}
