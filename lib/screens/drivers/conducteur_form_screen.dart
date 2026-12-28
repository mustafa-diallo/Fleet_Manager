import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/theme/app_icons.dart';
import '../../core/utils/identifiants.dart';
import '../../core/utils/validateurs.dart';
import '../../models/conducteur.dart';
import '../../models/suivi.dart';
import '../../services/app_services.dart';
import '../../services/stockage_images.dart';
import '../../widgets/boutons.dart';
import '../../widgets/champs.dart';
import '../../widgets/choix_photo.dart';
import '../../widgets/dialogues.dart';

class ConducteurFormScreen extends StatefulWidget {
  const ConducteurFormScreen({this.conducteur, super.key});

  final Conducteur? conducteur;

  static Future<void> ouvrir(BuildContext context, [Conducteur? conducteur]) => Navigator.push(
    context,
    MaterialPageRoute<void>(builder: (_) => ConducteurFormScreen(conducteur: conducteur)),
  );

  @override
  State<ConducteurFormScreen> createState() => _ConducteurFormScreenState();
}

class _ConducteurFormScreenState extends State<ConducteurFormScreen> {
  final _formulaire = GlobalKey<FormState>();
  late final _ancien = widget.conducteur;
  late final _prenom = TextEditingController(text: _ancien?.prenom);
  late final _nom = TextEditingController(text: _ancien?.nom);
  late final _telephone = TextEditingController(text: _ancien?.telephone);
  late final _email = TextEditingController(text: _ancien?.email);
  late final _permis = TextEditingController(text: _ancien?.numeroPermis);
  Uint8List? _photo;
  bool _enCours = false;

  @override
  void dispose() {
    for (final c in [_prenom, _nom, _telephone, _email, _permis]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _enregistrer() async {
    if (!_formulaire.currentState!.validate()) return;
    setState(() => _enCours = true);
    final id = _ancien?.id ?? nouvelIdentifiant();
    final conducteur = Conducteur(
      id: id,
      userId: _ancien?.userId,
      prenom: _prenom.text.trim(),
      nom: _nom.text.trim(),
      telephone: _telephone.text.trim(),
      email: _email.text.trim().toLowerCase(),
      numeroPermis: _permis.text.trim(),
      photo: _photo == null ? _ancien?.photo : nouveauNomImage('conducteur', id),
      actif: _ancien?.actif ?? true,
      demo: _ancien?.demo ?? false,
      suivi: _ancien?.suivi ?? Suivi.nouveau(),
    );
    try {
      await Services.of(context).conducteurs.enregistrer(conducteur, photo: _photo);
      if (!mounted) return;
      afficherSucces(context, _ancien == null ? 'Conducteur ajouté.' : 'Conducteur modifié.');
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
      appBar: AppBar(
        title: Text(_ancien == null ? 'Nouveau conducteur' : 'Modifier le conducteur'),
      ),
      body: Form(
        key: _formulaire,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            ChampPhoto(
              icone: AppIcons.conducteur,
              nouvelle: _photo,
              actuelle: _ancien?.photo,
              onChange: (p) => setState(() => _photo = p),
            ),
            ChampTexte(
              libelle: 'Prénom',
              controleur: _prenom,
              majuscules: TextCapitalization.words,
              validateur: (v) => Validateurs.obligatoire(v, 'Le prénom'),
            ),
            ChampTexte(
              libelle: 'Nom',
              controleur: _nom,
              majuscules: TextCapitalization.words,
              validateur: (v) => Validateurs.obligatoire(v, 'Le nom'),
            ),
            ChampTexte(
              libelle: 'Téléphone',
              controleur: _telephone,
              indice: '77 123 45 67',
              clavier: TextInputType.phone,
              validateur: Validateurs.telephone,
            ),
            ChampTexte(
              libelle: 'Adresse email',
              controleur: _email,
              facultatif: true,
              clavier: TextInputType.emailAddress,
              validateur: Validateurs.emailFacultatif,
            ),
            ChampTexte(
              libelle: 'Numéro de permis',
              controleur: _permis,
              facultatif: true,
              majuscules: TextCapitalization.characters,
              action: TextInputAction.done,
            ),
            const SizedBox(height: 8),
            BoutonPrincipal(texte: 'Enregistrer', enCours: _enCours, onPressed: _enregistrer),
          ],
        ),
      ),
    );
  }
}
