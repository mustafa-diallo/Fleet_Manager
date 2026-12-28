import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/constants/app_constants.dart';
import 'core/theme/app_icons.dart';
import 'core/theme/app_theme.dart';
import 'navigation/portail.dart';
import 'services/app_services.dart';
import 'widgets/etats.dart';

class FleetManagerApp extends StatelessWidget {
  const FleetManagerApp({required this.services, super.key});

  final AppServices services;

  @override
  Widget build(BuildContext context) {
    return Services(
      services: services,
      child: const _Coquille(accueil: Portail()),
    );
  }
}

/// Affichée si l'application a été compilée sans les paramètres Firebase.
class ApplicationNonConfiguree extends StatelessWidget {
  const ApplicationNonConfiguree({super.key});

  @override
  Widget build(BuildContext context) {
    return const _Coquille(
      accueil: Scaffold(
        body: EtatVide(
          icone: AppIcons.nuageHors,
          titre: 'Firebase n’est pas configuré',
          message:
              'Créez config/firebase.json, puis recompilez avec '
              '--dart-define-from-file=config/firebase.json. '
              'Le fichier README détaille les étapes.',
        ),
      ),
    );
  }
}

class _Coquille extends StatelessWidget {
  const _Coquille({required this.accueil});

  final Widget accueil;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.nomApplication,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.clair(),
      locale: const Locale('fr'),
      supportedLocales: const [Locale('fr')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      home: AnnotatedRegion<SystemUiOverlayStyle>(value: SystemUiOverlayStyle.dark, child: accueil),
    );
  }
}
