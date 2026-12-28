import 'package:flutter/material.dart';

import '../../core/theme/app_icons.dart';
import '../../core/utils/erreurs.dart';
import '../../core/utils/validateurs.dart';
import '../../services/app_services.dart';
import '../../services/auth_service.dart';
import '../../widgets/boutons.dart';
import '../../widgets/champs.dart';
import 'cadre_auth.dart';

class InscriptionScreen extends StatefulWidget {
  const InscriptionScreen({super.key});

  @override
  State<InscriptionScreen> createState() => _InscriptionScreenState();
}

class _InscriptionScreenState extends State<InscriptionScreen> {
  final _formulaire = GlobalKey<FormState>();
  final _prenom = TextEditingController();
  final _nom = TextEditingController();
  final _adresse = TextEditingController();
  final _telephone = TextEditingController();
  final _email = TextEditingController();
  final _motDePasse = TextEditingController();
  final _confirmation = TextEditingController();
  bool _enCours = false;
  String? _erreur;

  @override
  void dispose() {
    for (final c in [
      _prenom, _nom, _adresse, _telephone, _email, _motDePasse, _confirmation, //
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _inscrire() async {
    FocusScope.of(context).unfocus();
    if (!_formulaire.currentState!.validate()) return;
    setState(() {
      _enCours = true;
      _erreur = null;
    });
    final navigation = Navigator.of(context);
    String? erreur;
    try {
      await Services.of(context).inscrire(
        DemandeInscription(
          nom: _nom.text,
          prenom: _prenom.text,
          adresse: _adresse.text,
          telephone: _telephone.text,
          email: _email.text,
          motDePasse: _motDePasse.text,
        ),
      );
      // La session est ouverte : on revient à la racine, qui affiche l'accueil.
      navigation.popUntil((route) => route.isFirst);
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
      titre: 'Créer un compte',
      introduction:
          'Votre compte est créé avec le rôle Conducteur. Un administrateur peut '
          'ensuite le modifier.',
      children: [
        Form(
          key: _formulaire,
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: ChampTexte(
                      libelle: 'Prénom',
                      controleur: _prenom,
                      majuscules: TextCapitalization.words,
                      remplissage: const [AutofillHints.givenName],
                      validateur: (v) => Validateurs.obligatoire(v, 'Le prénom'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ChampTexte(
                      libelle: 'Nom',
                      controleur: _nom,
                      majuscules: TextCapitalization.words,
                      remplissage: const [AutofillHints.familyName],
                      validateur: (v) => Validateurs.obligatoire(v, 'Le nom'),
                    ),
                  ),
                ],
              ),
              ChampTexte(
                libelle: 'Adresse',
                controleur: _adresse,
                icone: AppIcons.station,
                majuscules: TextCapitalization.sentences,
                remplissage: const [AutofillHints.fullStreetAddress],
                validateur: (v) => Validateurs.obligatoire(v, "L'adresse"),
              ),
              ChampTexte(
                libelle: 'Téléphone',
                controleur: _telephone,
                icone: AppIcons.telephone,
                indice: '77 123 45 67',
                clavier: TextInputType.phone,
                remplissage: const [AutofillHints.telephoneNumber],
                validateur: Validateurs.telephone,
              ),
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
                nouveau: true,
                validateur: Validateurs.motDePasse,
              ),
              ChampMotDePasse(
                libelle: 'Confirmer le mot de passe',
                controleur: _confirmation,
                nouveau: true,
                validateur: (v) =>
                    v == _motDePasse.text ? null : 'Les deux mots de passe diffèrent.',
                onValide: _inscrire,
              ),
            ],
          ),
        ),
        if (_erreur != null) EncartErreur(_erreur!),
        const SizedBox(height: 4),
        BoutonPrincipal(texte: 'Créer mon compte', enCours: _enCours, onPressed: _inscrire),
      ],
    );
  }
}
