import 'dart:async';
import 'dart:io';

import 'package:fleet_manager/app.dart';
import 'package:fleet_manager/core/theme/app_theme.dart';
import 'package:fleet_manager/models/enums.dart';
import 'package:fleet_manager/widgets/badges.dart';
import 'package:fleet_manager/widgets/boutons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fabrique.dart';
import 'support/services_memoire.dart';

void main() {
  Future<void> ouvrir(WidgetTester tester, {ServeurMemoire? serveur}) async {
    final telephone = Telephone(serveur ?? ServeurMemoire(), preparerFabrique());
    await tester.pumpWidget(FleetManagerApp(services: telephone.services));
    await tester.pumpAndSettle();
  }

  testWidgets('sans session, seul l’écran de connexion est accessible', (tester) async {
    await ouvrir(tester);
    expect(find.text('Connexion'), findsOneWidget);
    expect(find.text('Flotte'), findsNothing);
  });

  testWidgets('les champs obligatoires sont signalés', (tester) async {
    await ouvrir(tester);
    await tester.tap(find.text('Se connecter'));
    await tester.pumpAndSettle();
    expect(find.text("L'adresse email est obligatoire."), findsOneWidget);
    expect(find.text('Le mot de passe est obligatoire.'), findsOneWidget);
  });

  testWidgets('des identifiants incorrects affichent un message clair', (tester) async {
    await ouvrir(tester);
    await tester.enterText(find.byType(TextFormField).first, 'inconnu@flotte.sn');
    await tester.enterText(find.byType(TextFormField).last, 'motdepasse1');
    await tester.tap(find.text('Se connecter'));
    await tester.pumpAndSettle();
    expect(find.text('Email ou mot de passe incorrect.'), findsOneWidget);
  });

  testWidgets('l’inscription refuse deux mots de passe différents', (tester) async {
    tester.view
      ..physicalSize = const Size(1080, 2600)
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await ouvrir(tester);
    await tester.tap(find.text('Créer un compte'));
    await tester.pumpAndSettle();
    final champs = find.byType(TextFormField);
    await tester.enterText(champs.at(5), 'motdepasse1');
    await tester.enterText(champs.at(6), 'motdepasse2');
    await tester.tap(find.text('Créer mon compte'));
    await tester.pumpAndSettle();
    expect(find.text('Les deux mots de passe diffèrent.'), findsOneWidget);
  });

  testWidgets('un bouton en cours ne peut pas être pressé deux fois', (tester) async {
    var appuis = 0;
    Widget bouton({required bool enCours}) => MaterialApp(
      theme: AppTheme.clair(),
      home: Scaffold(
        body: BoutonPrincipal(texte: 'Envoyer', enCours: enCours, onPressed: () => appuis++),
      ),
    );
    await tester.pumpWidget(bouton(enCours: true));
    await tester.tap(find.byType(FilledButton));
    expect(appuis, 0);
    await tester.pumpWidget(bouton(enCours: false));
    await tester.tap(find.byType(FilledButton));
    expect(appuis, 1);
  });

  testWidgets('chaque statut affiche un texte, pas seulement une couleur', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: Column(children: [for (final s in StatutBon.values) Pastille.bon(s)])),
    );
    for (final statut in StatutBon.values) {
      expect(find.text(statut.libelle), findsOneWidget);
    }
  });

  testWidgets('sur l’accueil, le contenu défile sous un bandeau fixe, pas sous l’heure', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(720, 1600)
      ..devicePixelRatio = 1.75
      ..padding = const FakeViewPadding(top: 56, bottom: 84);
    addTearDown(tester.view.reset);
    final dossier = Directory.systemTemp.createTempSync('fleet_manager');
    addTearDown(() => dossier.deleteSync(recursive: true));
    final telephone = Telephone(ServeurMemoire(), preparerFabrique(), dossier: dossier.path);
    Future<void> attendre() async {
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
        await tester.pump(const Duration(milliseconds: 60));
      }
    }

    await tester.runAsync(() async {
      await telephone.inscrire('Mariama', 'Ndiaye', role: 'administrateur');
      await telephone.services.demo.charger();
    });
    await tester.pumpWidget(FleetManagerApp(services: telephone.services));
    await attendre();
    final bandeau = find.byKey(const Key('fond_barre_etat'));
    expect(tester.getRect(bandeau), const Rect.fromLTWH(0, 0, 720 / 1.75, 32));

    await tester.tap(find.text('Démonstration'));
    await attendre();
    await tester.drag(find.byType(ListView).first, const Offset(0, -600));
    await attendre();
    expect(find.text('Bonjour Mariama').hitTestable(), findsNothing);
    expect(tester.getRect(bandeau).top, 0);
    expect(tester.getRect(find.byType(ListView).first).top, 32);
    await tester.pumpWidget(const SizedBox());
    unawaited(telephone.services.sync.arreter());
    await attendre();
  });
}
