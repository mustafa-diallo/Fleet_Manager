import 'package:flutter/material.dart';

import '../../core/theme/app_icons.dart';
import '../../core/utils/erreurs.dart';
import '../../core/utils/validateurs.dart';
import '../../services/app_services.dart';
import '../../widgets/boutons.dart';
import '../../widgets/champs.dart';
import '../../widgets/etats.dart';
import 'cadre_auth.dart';

/// Envoie un lien de réinitialisation à l'adresse saisie.
class MotDePasseScreen extends StatefulWidget {
  const MotDePasseScreen({this.email = '', super.key});

  final String email;

  @override
  State<MotDePasseScreen> createState() => _MotDePasseScreenState();
}

class _MotDePasseScreenState extends State<MotDePasseScreen> {
  final _formulaire = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.email);
  bool _enCours = false;
  bool _envoye = false;
  String? _erreur;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _envoyer() async {
    if (!_formulaire.currentState!.validate()) return;
    setState(() {
      _enCours = true;
      _erreur = null;
    });
    String? erreur;
    try {
      await Services.of(context).auth.reinitialiserMotDePasse(_email.text);
    } on Object catch (e) {
      erreur = messageErreur(e);
    }
    if (!mounted) return;
    setState(() {
      _enCours = false;
      _erreur = erreur;
      _envoye = erreur == null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_envoye) {
      return Scaffold(
        appBar: AppBar(),
        body: EtatVide(
          icone: AppIcons.email,
          titre: 'Consultez votre messagerie',
          message:
              'Si un compte existe pour ${_email.text.trim()}, un lien vient d’y être '
              'envoyé. Pensez à vérifier les courriers indésirables.',
          action: 'Revenir à la connexion',
          onAction: () => Navigator.pop(context),
        ),
      );
    }
    return CadreAuth(
      titre: 'Mot de passe oublié',
      introduction: 'Saisissez votre adresse : vous recevrez un lien pour en choisir un nouveau.',
      children: [
        if (_erreur != null) EncartErreur(_erreur!),
        Form(
          key: _formulaire,
          child: ChampTexte(
            libelle: 'Adresse email',
            controleur: _email,
            icone: AppIcons.email,
            clavier: TextInputType.emailAddress,
            action: TextInputAction.done,
            validateur: Validateurs.email,
            onValide: _envoyer,
          ),
        ),
        BoutonPrincipal(texte: 'Envoyer le lien', enCours: _enCours, onPressed: _envoyer),
      ],
    );
  }
}
