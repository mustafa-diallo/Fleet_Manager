import 'package:flutter/material.dart';

import '../../core/utils/validateurs.dart';
import '../../services/app_services.dart';
import '../../widgets/boutons.dart';
import '../../widgets/champs.dart';
import '../../widgets/dialogues.dart';

class ModifierProfilScreen extends StatefulWidget {
  const ModifierProfilScreen({super.key});

  @override
  State<ModifierProfilScreen> createState() => _ModifierProfilScreenState();
}

class _ModifierProfilScreenState extends State<ModifierProfilScreen> {
  final _formulaire = GlobalKey<FormState>();
  late final _moi = Services.of(context).session.moi;
  late final _prenom = TextEditingController(text: _moi.prenom);
  late final _nom = TextEditingController(text: _moi.nom);
  late final _adresse = TextEditingController(text: _moi.adresse);
  late final _telephone = TextEditingController(text: _moi.telephone);
  bool _enCours = false;

  @override
  void dispose() {
    for (final c in [_prenom, _nom, _adresse, _telephone]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _enregistrer() async {
    if (!_formulaire.currentState!.validate()) return;
    setState(() => _enCours = true);
    try {
      await Services.of(context).utilisateurs.modifierMonProfil(
        nom: _nom.text,
        prenom: _prenom.text,
        adresse: _adresse.text,
        telephone: _telephone.text,
      );
      if (!mounted) return;
      afficherSucces(context, 'Profil mis à jour.');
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
      appBar: AppBar(title: const Text('Modifier mon profil')),
      body: Form(
        key: _formulaire,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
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
              libelle: 'Adresse',
              controleur: _adresse,
              majuscules: TextCapitalization.sentences,
              validateur: (v) => Validateurs.obligatoire(v, "L'adresse"),
            ),
            ChampTexte(
              libelle: 'Téléphone',
              controleur: _telephone,
              clavier: TextInputType.phone,
              action: TextInputAction.done,
              validateur: Validateurs.telephone,
            ),
            const SizedBox(height: 8),
            BoutonPrincipal(texte: 'Enregistrer', enCours: _enCours, onPressed: _enregistrer),
          ],
        ),
      ),
    );
  }
}
