import 'package:fleet_manager/core/utils/erreurs.dart';
import 'package:fleet_manager/models/bon_carburant.dart';
import 'package:fleet_manager/models/enums.dart';
import 'package:fleet_manager/repositories/bon_repository.dart';
import 'package:fleet_manager/repositories/filtre_bons.dart';
import 'package:fleet_manager/services/app_services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fabrique.dart';
import 'support/fiches.dart';
import 'support/services_memoire.dart';

/// Dépôts, droits et règles métier sur une vraie base SQLite.
void main() {
  late ServeurMemoire serveur;
  late Telephone gestion;
  late Telephone chauffeur;
  late AppServices g;
  late AppServices c;

  setUp(() async {
    serveur = ServeurMemoire();
    gestion = Telephone(serveur, preparerFabrique());
    chauffeur = Telephone(serveur, preparerFabrique());
    g = gestion.services;
    c = chauffeur.services;
    await gestion.inscrire('Mariama', 'Ndiaye', role: 'gestionnaire');
    await g.vehicules.enregistrer(creerVehicule());
    await gestion.synchroniser();
    await chauffeur.inscrire('Ibrahima', 'Sow');
    await gestion.synchroniser();
  });

  tearDown(() async {
    await g.deconnecter();
    await c.deconnecter();
  });

  BonCarburant bon({String? id, String numero = 'BC-2026-0142', int km = 184320, DateTime? date}) =>
      creerBon(
        id: id,
        conducteurId: 'uid-ibrahima',
        auteurId: 'uid-ibrahima',
        numero: numero,
        kilometrage: km,
        date: date,
      );

  test('les cinq stations du sujet sont préchargées', () async {
    final stations = await c.stations.lister();
    expect(stations.map((s) => s.nom), [
      'Station Baobab Kaolack',
      'Station Horizon Mbour',
      'Station Oasis Thiès',
      'Station Sahel Diamniadio',
      'Station Teranga Rufisque',
    ]);
    expect(stations.every((s) => s.carburants.length == 2), isTrue);
  });

  group('Droits', () {
    test('un nouveau compte est toujours conducteur', () {
      expect(c.session.moi.role, RoleUtilisateur.conducteur);
    });

    test('un conducteur ne peut ni gérer la flotte ni décider', () async {
      final vehicule = (await c.vehicules.lister()).single;
      final station = (await c.stations.lister()).first;
      await expectLater(c.vehicules.enregistrer(vehicule), throwsA(isA<AccesRefuse>()));
      await expectLater(c.vehicules.archiver(vehicule, archive: true), throwsA(isA<AccesRefuse>()));
      await expectLater(
        c.stations.changerActif(station, actif: false),
        throwsA(isA<AccesRefuse>()),
      );
      await expectLater(c.bons.valider('x'), throwsA(isA<AccesRefuse>()));
      await expectLater(c.utilisateurs.lister(), throwsA(isA<AccesRefuse>()));
      await expectLater(c.demo.charger(), throwsA(isA<AccesRefuse>()));
    });

    test('un gestionnaire ne gère pas les rôles', () async {
      await expectLater(g.utilisateurs.lister(), throwsA(isA<AccesRefuse>()));
    });

    test("un conducteur ne peut pas saisir au nom d'un autre", () async {
      final faux = creerBon(conducteurId: 'autre', auteurId: 'uid-ibrahima');
      await expectLater(c.bons.enregistrer(faux, soumettre: false), throwsA(isA<AccesRefuse>()));
    });

    test('un conducteur ne voit que ses bons', () async {
      final autre = Telephone(serveur, preparerFabrique());
      await autre.inscrire('Moussa', 'Fall');
      await c.bons.enregistrer(bon(), soumettre: true);
      await chauffeur.synchroniser();
      await autre.synchroniser();
      await gestion.synchroniser();
      expect(await autre.services.bons.lister(), isEmpty);
      expect(await g.bons.lister(), hasLength(1));
      await autre.services.deconnecter();
    });

    test("personne ne valide un bon qu'il a saisi", () async {
      final sien = creerBon(conducteurId: 'uid-ibrahima', auteurId: g.session.moi.id);
      await g.bons.enregistrer(sien, soumettre: true);
      await expectLater(g.bons.valider(sien.id), throwsA(isA<AccesRefuse>()));
    });
  });

  group('Véhicules et affectations', () {
    test('immatriculation unique, quelle que soit la saisie', () async {
      final copie = creerVehicule(id: 'vehicule-2', plaque: 'dk 4521 ab');
      await expectLater(g.vehicules.enregistrer(copie), throwsA(isA<ErreurMetier>()));
    });

    test('recherche et filtres', () async {
      await g.vehicules.enregistrer(
        creerVehicule(
          id: 'vehicule-2',
          plaque: 'DK-8830-CD',
          modele: 'Vito',
          type: TypeVehicule.camionnette,
        ),
      );
      expect(await g.vehicules.lister(recherche: '8830'), hasLength(1));
      expect(await g.vehicules.lister(recherche: 'mercédès'), hasLength(2));
      expect(await g.vehicules.lister(type: TypeVehicule.camion), hasLength(1));
      expect(await g.vehicules.lister(etat: EtatVehicule.maintenance), isEmpty);
    });

    test("changer de conducteur conserve l'historique daté", () async {
      final vehicule = (await g.vehicules.parId('vehicule-1'))!;
      final ibrahima = (await g.conducteurs.parId('uid-ibrahima'))!;
      final autre = Telephone(serveur, preparerFabrique());
      await autre.inscrire('Moussa', 'Fall');
      await gestion.synchroniser();
      final moussa = (await g.conducteurs.parId('uid-moussa'))!;

      await g.affectations.affecter(
        vehicule: vehicule,
        conducteur: ibrahima,
        debut: DateTime(2026, 11),
      );
      await g.affectations.affecter(
        vehicule: vehicule,
        conducteur: moussa,
        debut: DateTime(2026, 12),
      );
      final historique = await g.affectations.lister(vehiculeId: vehicule.id);
      expect(historique, hasLength(2));
      expect(historique.first.conducteur, 'Moussa Fall');
      expect(historique.first.affectation.enCours, isTrue);
      expect(historique.last.affectation.dateFin, DateTime(2026, 12));
      expect(await g.vehicules.affectesA(moussa.id), hasLength(1));
      expect(await g.vehicules.affectesA(ibrahima.id), isEmpty);
      await autre.services.deconnecter();
    });

    test("archiver retire le véhicule des listes et clôt l'affectation", () async {
      final vehicule = (await g.vehicules.parId('vehicule-1'))!;
      await g.affectations.affecter(
        vehicule: vehicule,
        conducteur: (await g.conducteurs.parId('uid-ibrahima'))!,
        debut: DateTime(2026, 11),
      );
      await g.vehicules.archiver(vehicule, archive: true);
      expect(await g.vehicules.lister(), isEmpty);
      expect(await g.vehicules.lister(archives: true), hasLength(1));
      final affectations = await g.affectations.lister(vehiculeId: vehicule.id);
      expect(affectations.single.affectation.enCours, isFalse);
    });
  });

  group('Cycle de vie des bons', () {
    test('soumettre, valider, puis verrouiller', () async {
      final b = bon();
      await c.bons.enregistrer(b, soumettre: true);
      await chauffeur.synchroniser();
      await gestion.synchroniser();
      await g.bons.valider(b.id, commentaire: 'Conforme');

      final valide = (await g.bons.parId(b.id))!.bon;
      expect(valide.statut, StatutBon.valide);
      expect(valide.decideParNom, 'Mariama Ndiaye');
      expect((await g.vehicules.parId('vehicule-1'))!.kilometrage, 184320);
      await expectLater(g.bons.supprimer(valide), throwsA(isA<ErreurMetier>()));
      await expectLater(g.bons.enregistrer(valide, soumettre: true), throwsA(isA<ErreurMetier>()));
      final actions = (await g.bons.historique(b.id)).map((h) => h.action);
      expect(
        actions,
        containsAll([
          ActionHistorique.creation,
          ActionHistorique.soumission,
          ActionHistorique.validation,
        ]),
      );
    });

    test('rejeter exige un motif, puis le conducteur corrige', () async {
      final b = bon();
      await c.bons.enregistrer(b, soumettre: true);
      await chauffeur.synchroniser();
      await gestion.synchroniser();
      await expectLater(g.bons.rejeter(b.id, commentaire: ' '), throwsA(isA<ErreurMetier>()));
      await g.bons.rejeter(b.id, commentaire: 'Kilométrage illisible');
      await gestion.synchroniser();
      await chauffeur.synchroniser();

      final rejete = (await c.bons.parId(b.id))!.bon;
      expect(rejete.statut, StatutBon.rejete);
      expect(rejete.commentaireDecision, 'Kilométrage illisible');

      await c.bons.enregistrer(bon(id: b.id, km: 184350), soumettre: true);
      final corrige = (await c.bons.parId(b.id))!.bon;
      expect(corrige.statut, StatutBon.enAttente);
      expect(corrige.commentaireDecision, isNull);
      final modification = (await c.bons.historique(
        b.id,
      )).firstWhere((h) => h.action == ActionHistorique.modification);
      expect(modification.changements.single.champ, 'Kilométrage');
    });

    test('un même ticket ne peut pas être enregistré deux fois', () async {
      await c.bons.enregistrer(bon(), soumettre: true);
      // Même numéro, écrit autrement, même en brouillon.
      await expectLater(
        c.bons.enregistrer(bon(numero: 'bc 2026 0142'), soumettre: false),
        throwsA(isA<BonRefuse>()),
      );
      // Autre numéro, mais mêmes données.
      await expectLater(
        c.bons.enregistrer(bon(numero: 'BC-2026-9999'), soumettre: true),
        throwsA(isA<BonRefuse>()),
      );
      expect(await c.bons.lister(), hasLength(1));
    });

    test('un bon non conforme reste possible en brouillon', () async {
      final b = bon(km: 100);
      await expectLater(c.bons.enregistrer(b, soumettre: true), throwsA(isA<BonRefuse>()));
      await c.bons.enregistrer(b, soumettre: false);
      expect((await c.bons.parId(b.id))!.bon.statut, StatutBon.cree);
    });

    test('supprimer un bon libère son numéro', () async {
      final b = bon();
      await c.bons.enregistrer(b, soumettre: true);
      await c.bons.supprimer(b);
      expect(await c.bons.lister(), isEmpty);
      await c.bons.enregistrer(bon(), soumettre: true);
      expect(await c.bons.lister(), hasLength(1));
    });

    test('recherche et filtres', () async {
      await c.bons.enregistrer(bon(), soumettre: true);
      await c.bons.enregistrer(
        bon(numero: 'BC-2026-0200', km: 184900, date: DateTime(2026, 12, 18, 9)),
        soumettre: false,
      );
      Future<int> compter(FiltreBons f) async => (await c.bons.lister(f)).length;
      expect(await compter(const FiltreBons(recherche: '0142')), 1);
      expect(await compter(const FiltreBons(recherche: 'dk4521')), 2);
      expect(await compter(const FiltreBons(recherche: 'ibrahima')), 2);
      expect(await compter(const FiltreBons(statut: StatutBon.cree)), 1);
      expect(await compter(FiltreBons(debut: DateTime(2026, 12, 15))), 1);
      expect(await compter(FiltreBons(fin: DateTime(2026, 12, 14))), 1);
      expect(await compter(const FiltreBons(stationId: 'station-horizon-mbour')), 0);
      expect(await compter(const FiltreBons(carburant: TypeCarburant.superSansPlomb)), 0);
    });
  });

  group('Statistiques', () {
    test('seuls les bons validés comptent', () async {
      final premier = bon();
      final second = bon(numero: 'BC-2026-0200', km: 184820, date: DateTime(2026, 12, 18, 9));
      await c.bons.enregistrer(premier, soumettre: true);
      await c.bons.enregistrer(second, soumettre: true);
      await chauffeur.synchroniser();
      await gestion.synchroniser();
      final jour = DateTime(2026, 12, 20);

      var t = await g.statistiques.tableauDeBord(maintenant: jour);
      expect(t.depensesMois, 0);
      expect(t.nombre(StatutBon.enAttente), 2);

      await g.bons.valider(premier.id);
      await g.bons.valider(second.id);
      t = await g.statistiques.tableauDeBord(maintenant: jour);
      expect(t.depensesMois, 2 * 64175);
      expect(t.litres, 170);
      expect(t.vehicules, 1);
      expect(t.conducteurs, 1, reason: 'la fiche du gestionnaire ne compte pas');
      expect(t.parStation.single.valeur, 2 * 64175);
      expect(t.consommations.single.moyenne, 17, reason: '85 L pour 500 km');
      expect(t.depensesParMois, hasLength(6));
    });

    test('la démonstration est toujours comptée à part', () async {
      await g.demo.charger();
      final jour = DateTime(2026, 12, 20);
      expect((await g.statistiques.tableauDeBord(maintenant: jour)).totalBons, 0);
      final demo = await g.statistiques.tableauDeBord(demo: true, maintenant: jour);
      // La plaque DK-4521-AB est déjà prise par un vrai véhicule : la démonstration
      // se limite aux deux autres, à raison de six pleins chacun.
      expect(demo.nombre(StatutBon.valide), 12);

      // Contrôle indépendant : la même somme, sans passer par le dépôt.
      final somme = await gestion.base.db.rawQuery(
        "SELECT SUM(montant) AS t FROM bons_carburant WHERE statut = 'valide' AND demo = 1",
      );
      final mois = demo.depensesParMois.fold(0, (t, m) => t + m.montant);
      expect(mois, somme.first['t']);

      await g.demo.retirer();
      expect(await g.statistiques.demoPresente(), isFalse);
      expect(await g.vehicules.lister(), hasLength(1));
      await g.demo.charger();
      expect(await g.vehicules.lister(), hasLength(3), reason: 'rechargeable');
    });
  });
}
