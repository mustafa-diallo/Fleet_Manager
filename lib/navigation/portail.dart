import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_icons.dart';
import '../core/utils/erreurs.dart';
import '../models/utilisateur.dart';
import '../screens/auth/connexion_screen.dart';
import '../services/app_services.dart';
import '../widgets/etats.dart';
import '../widgets/logo.dart';
import 'navigation_principale.dart';

/// Porte d'entrée : aucun écran privé n'est construit sans session ouverte.
class Portail extends StatefulWidget {
  const Portail({super.key});

  @override
  State<Portail> createState() => _PortailState();
}

class _PortailState extends State<Portail> {
  late final AppServices _services;
  Utilisateur? _utilisateur;
  bool _demarrage = true;
  String? _erreur;

  @override
  void initState() {
    super.initState();
    _services = Services.of(context);
    _services.session.addListener(_surSession);
    _restaurer();
  }

  @override
  void dispose() {
    _services.session.removeListener(_surSession);
    super.dispose();
  }

  Future<void> _restaurer() async {
    setState(() {
      _demarrage = true;
      _erreur = null;
    });
    String? erreur;
    try {
      await _services.restaurerSession();
    } on Object catch (e) {
      erreur = messageErreur(e);
    }
    if (!mounted) return;
    setState(() {
      _demarrage = false;
      _erreur = erreur;
    });
  }

  void _surSession() {
    if (!mounted) return;
    final ancien = _utilisateur;
    final nouveau = _services.session.utilisateur;
    setState(() => _utilisateur = nouveau);
    // Déconnexion ou changement de rôle : on referme les écrans empilés.
    if (ancien != null && (ancien.id != nouveau?.id || ancien.role != nouveau?.role)) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final utilisateur = _utilisateur;
    final Widget ecran;
    if (_demarrage) {
      ecran = const _EcranDemarrage();
    } else if (_erreur case final erreur?) {
      ecran = Scaffold(
        body: EtatVide(
          icone: AppIcons.erreur,
          titre: 'Ouverture impossible',
          message: erreur,
          action: 'Réessayer',
          onAction: _restaurer,
        ),
      );
    } else if (utilisateur == null) {
      ecran = const ConnexionScreen();
    } else if (!utilisateur.actif) {
      ecran = Scaffold(
        body: EtatVide(
          icone: AppIcons.interdit,
          titre: 'Compte désactivé',
          message: 'Contactez votre administrateur pour retrouver votre accès.',
          action: 'Se déconnecter',
          onAction: _services.deconnecter,
        ),
      );
    } else {
      // La clé recrée la navigation si le compte ou le rôle change.
      ecran = NavigationPrincipale(key: ValueKey('${utilisateur.id}-${utilisateur.role.code}'));
    }
    return AnimatedSwitcher(duration: const Duration(milliseconds: 250), child: ecran);
  }
}

class _EcranDemarrage extends StatelessWidget {
  const _EcranDemarrage();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.marine,
      body: Center(child: Logo(clair: true)),
    );
  }
}
