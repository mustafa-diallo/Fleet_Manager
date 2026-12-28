import 'package:flutter/material.dart';

import '../../core/theme/app_icons.dart';
import '../../core/utils/erreurs.dart';
import '../../core/utils/validateurs.dart';
import '../../services/app_services.dart';
import '../../widgets/boutons.dart';
import '../../widgets/champs.dart';
import '../../widgets/logo.dart';
import 'cadre_auth.dart';
import 'inscription_screen.dart';
import 'mot_de_passe_screen.dart';

class ConnexionScreen extends StatefulWidget {
  const ConnexionScreen({super.key});

  @override
  State<ConnexionScreen> createState() => _ConnexionScreenState();
}

class _ConnexionScreenState extends State<ConnexionScreen> {
  final _formulaire = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _motDePasse = TextEditingController();
  bool _enCours = false;
  String? _erreur;

  @override
  void dispose() {
    _email.dispose();
    _motDePasse.dispose();
    super.dispose();
  }

  Future<void> _connecter() async {
    FocusScope.of(context).unfocus();
    if (!_formulaire.currentState!.validate()) return;
    setState(() {
      _enCours = true;
      _erreur = null;
    });
    String? erreur;
    try {
      await Services.of(context).connecter(_email.text, _motDePasse.text);
    } on Object catch (e) {
      erreur = messageErreur(e);
    }
    if (!mounted) return;
    setState(() {
      _enCours = false;
      _erreur = erreur;
    });
  }

  @override
  Widget build(BuildContext context) {
    return CadreAuth(
      entete: const Logo(),
      titre: 'Connexion',
      introduction: 'Accédez à vos véhicules et à vos bons de carburant.',
      children: [
        if (_erreur != null) EncartErreur(_erreur!),
        Form(
          key: _formulaire,
          child: Column(
            children: [
              ChampTexte(
                libelle: 'Adresse email',
                controleur: _email,
                icone: AppIcons.email,
                clavier: TextInputType.emailAddress,
                remplissage: const [AutofillHints.email],
                validateur: Validateurs.email,
              ),
              ChampMotDePasse(
                libelle: 'Mot de passe',
                controleur: _motDePasse,
                validateur: (v) => Validateurs.obligatoire(v, 'Le mot de passe'),
                onValide: _connecter,
              ),
            ],
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => MotDePasseScreen(email: _email.text)),
            ),
            child: const Text('Mot de passe oublié ?'),
          ),
        ),
        const SizedBox(height: 12),
        BoutonPrincipal(texte: 'Se connecter', enCours: _enCours, onPressed: _connecter),
        const SizedBox(height: 12),
        BoutonSecondaire(
          texte: 'Créer un compte',
          onPressed: _enCours
              ? null
              : () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(builder: (_) => const InscriptionScreen()),
                ),
        ),
      ],
    );
  }
}
