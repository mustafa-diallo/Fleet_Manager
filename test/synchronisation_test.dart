import 'package:fleet_manager/core/utils/erreurs.dart';
import 'package:fleet_manager/models/bon_carburant.dart';
import 'package:fleet_manager/models/enums.dart';
import 'package:fleet_manager/services/app_services.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fabrique.dart';
import 'support/fiches.dart';
import 'support/services_memoire.dart';

/// Deux téléphones, un serveur, et des coupures de réseau.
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

  test('le gestionnaire publie les stations, une seule fois', () {
    expect(serveur.collection('stations'), hasLength(5));
    expect(serveur.collection('stations').values.every((s) => s['version'] == 1), isTrue);
  });

  test('un bon créé hors ligne part au retour du réseau, avec sa photo', () async {
    chauffeur.reseau.basculer(connecte: false);
    final b = bon();
    await c.bons.enregistrer(b, soumettre: true, image: Uint8List.fromList([1, 2, 3]));
    await chauffeur.synchroniser();
    var local = (await c.bons.parId(b.id))!.bon;
    expect(local.suivi.statutSync, StatutSync.enAttente);
    expect(serveur.collection('bons_carburant'), isEmpty);
    expect(c.sync.etat.enAttente, greaterThan(0));

    chauffeur.reseau.basculer(connecte: true);
    await chauffeur.synchroniser();
    local = (await c.bons.parId(b.id))!.bon;
    expect(local.suivi.statutSync, StatutSync.synchronise);
    expect(c.sync.etat.enAttente, 0);

    await gestion.synchroniser();
    final recu = (await g.bons.parId(b.id))!.bon;
    expect(recu.numeroBon, 'BC-2026-0142');
    expect(await g.sync.image(recu.cheminImage!), [1, 2, 3]);
    expect(await g.bons.historique(b.id), hasLength(2));
  });

  test('une réponse perdue ne crée pas de doublon au nouvel essai', () async {
    chauffeur.distant.reponsesPerdues = 1;
    final b = bon();
    await c.bons.enregistrer(b, soumettre: true);
    await chauffeur.synchroniser();
    await chauffeur.synchroniser();
    expect(serveur.collection('bons_carburant'), hasLength(1));
    expect((await c.bons.parId(b.id))!.bon.suivi.statutSync, StatutSync.synchronise);
  });

  test('deux téléphones hors ligne : le second numéro identique est refusé', () async {
    final autre = Telephone(serveur, preparerFabrique());
    await autre.inscrire('Moussa', 'Fall');
    chauffeur.reseau.basculer(connecte: false);
    autre.reseau.basculer(connecte: false);
    await c.bons.enregistrer(bon(), soumettre: true);
    final double = creerBon(
      conducteurId: 'uid-moussa',
      auteurId: 'uid-moussa',
      kilometrage: 184500,
      date: DateTime(2026, 12, 15),
    );
    await autre.services.bons.enregistrer(double, soumettre: true);

    chauffeur.reseau.basculer(connecte: true);
    await chauffeur.synchroniser();
    autre.reseau.basculer(connecte: true);
    await autre.synchroniser();

    expect(serveur.collection('bons_carburant'), hasLength(1));
    final refuse = (await autre.services.bons.parId(double.id))!.bon;
    expect(refuse.suivi.statutSync, StatutSync.echec);
    final echecs = await autre.services.sync.echecs();
    expect(echecs.any((e) => '${e['derniere_erreur']}'.contains('déjà utilisé')), isTrue);

    // Corriger le numéro débloque l'envoi.
    final corrige = creerBon(
      id: double.id,
      numero: 'BC-2026-0143',
      conducteurId: 'uid-moussa',
      auteurId: 'uid-moussa',
      kilometrage: 184500,
      date: DateTime(2026, 12, 15),
    );
    await autre.services.bons.enregistrer(corrige, soumettre: true);
    await autre.synchroniser();
    expect(serveur.collection('bons_carburant'), hasLength(2));
    await autre.services.deconnecter();
  });

  test('la décision du gestionnaire l’emporte sur une modification hors ligne', () async {
    final b = bon();
    await c.bons.enregistrer(b, soumettre: true);
    await chauffeur.synchroniser();
    await gestion.synchroniser();

    chauffeur.reseau.basculer(connecte: false);
    await c.bons.enregistrer(bon(id: b.id, km: 184999), soumettre: true);
    await g.bons.valider(b.id);
    await gestion.synchroniser();
    chauffeur.reseau.basculer(connecte: true);
    await chauffeur.synchroniser();

    final local = (await c.bons.parId(b.id))!.bon;
    expect(local.statut, StatutBon.valide);
    expect(local.kilometrage, 184320);
    final conflit = (await c.bons.historique(
      b.id,
    )).firstWhere((h) => h.action == ActionHistorique.conflit);
    expect(conflit.changements.single.avant, '184999');
    expect(serveur.collection('bons_carburant')[b.id]!['kilometrage'], 184320);
  });

  test('deux gestionnaires hors ligne créent la même plaque', () async {
    final second = Telephone(serveur, preparerFabrique());
    await second.inscrire('Fatou', 'Ba', role: 'gestionnaire');
    gestion.reseau.basculer(connecte: false);
    second.reseau.basculer(connecte: false);
    await g.vehicules.enregistrer(creerVehicule(id: 'a', plaque: 'TH-1000-A'));
    await second.services.vehicules.enregistrer(creerVehicule(id: 'b', plaque: 'TH-1000-A'));
    gestion.reseau.basculer(connecte: true);
    await gestion.synchroniser();
    second.reseau.basculer(connecte: true);
    await second.synchroniser();

    // Les deux fiches cohabitent sur le second téléphone, la sienne en échec,
    // et le reste de la synchronisation n'est pas bloqué.
    final fiches = await second.services.vehicules.lister(recherche: 'TH-1000');
    expect(fiches, hasLength(2));
    expect(fiches.firstWhere((v) => v.id == 'b').suivi.statutSync, StatutSync.echec);
    expect(second.services.sync.etat.erreur, isNull);
    await second.services.deconnecter();
  });

  test('sans décision, la modification la plus récente gagne', () async {
    final second = Telephone(serveur, preparerFabrique());
    await second.inscrire('Fatou', 'Ba', role: 'gestionnaire');
    await second.synchroniser();

    second.reseau.basculer(connecte: false);
    final ancien = (await second.services.vehicules.parId('vehicule-1'))!;
    await second.services.vehicules.changerEtat(ancien, EtatVehicule.immobilise);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    final recent = (await g.vehicules.parId('vehicule-1'))!;
    await g.vehicules.changerEtat(recent, EtatVehicule.maintenance);
    await gestion.synchroniser();

    second.reseau.basculer(connecte: true);
    await second.synchroniser();
    final resultat = (await second.services.vehicules.parId('vehicule-1'))!;
    expect(resultat.etat, EtatVehicule.maintenance);
    await second.services.deconnecter();
  });

  test('un changement de rôle s’applique et efface ce qui n’est plus permis', () async {
    await c.bons.enregistrer(bon(), soumettre: true);
    await chauffeur.synchroniser();
    await gestion.synchroniser();
    expect(await g.bons.lister(), hasLength(1));

    serveur.definirRole(g.session.moi.id, 'conducteur');
    await gestion.synchroniser();
    expect(g.session.moi.role, RoleUtilisateur.conducteur);
    expect(await g.bons.lister(), isEmpty);
    final restants = await gestion.base.db.query('bons_carburant');
    expect(restants, isEmpty);
    await expectLater(g.vehicules.enregistrer(creerVehicule()), throwsA(isA<AccesRefuse>()));
  });

  group('Session', () {
    test('identifiants incorrects', () async {
      await c.deconnecter();
      await expectLater(
        c.connecter('ibrahima@flotte.sn', 'mauvais'),
        throwsA(isA<ErreurMetier>().having((e) => e.message, 'message', contains('incorrect'))),
      );
    });

    test('adresse déjà utilisée', () async {
      final autre = Telephone(serveur, preparerFabrique());
      await expectLater(autre.inscrire('Ibrahima', 'Sow'), throwsA(isA<ErreurMetier>()));
    });

    test('la session et les données survivent à un redémarrage hors ligne', () async {
      final dossier = 'test_${DateTime.now().microsecondsSinceEpoch}';
      final premier = Telephone(serveur, preparerFabrique(), dossier: dossier);
      await premier.inscrire('Awa', 'Diallo');
      final b = creerBon(conducteurId: 'uid-awa', auteurId: 'uid-awa', numero: 'BC-2026-0163');
      await premier.services.bons.enregistrer(b, soumettre: true);
      await premier.synchroniser();
      await premier.services.sync.arreter();
      await premier.base.fermer();

      premier.reseau.basculer(connecte: false);
      final relance = AppServices(
        auth: premier.services.auth,
        distant: premier.distant,
        reseau: premier.reseau,
        ocr: premier.ocr,
        selecteur: premier.selecteur,
        images: premier.images,
        base: premier.base,
      );
      await relance.restaurerSession();
      expect(relance.session.moi.prenom, 'Awa');
      expect(await relance.bons.lister(), hasLength(1));
      await relance.deconnecter();
      expect(relance.session.utilisateur, isNull);
    });
  });
}
