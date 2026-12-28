import '../models/affectation.dart';
import '../models/bon_carburant.dart';
import '../models/conducteur.dart';
import '../models/enums.dart';
import '../models/suivi.dart';
import '../models/vehicule.dart';
import '../repositories/depot.dart';
import '../services/droits.dart';

/// Données fictives, chargées et retirées à la demande depuis le profil.
///
/// Elles portent toutes `demo = 1` : un badge les signale à l'écran et les
/// statistiques réelles les excluent. Elles contiennent les véhicules et les
/// conducteurs des trois tickets du sujet, mais jamais ces tickets eux-mêmes.
class DonneesDemo extends Depot {
  DonneesDemo(super.base, super.session);

  Future<void> charger() async {
    session.exiger(Permission.gererFlotte);
    await transaction((t) async {
      for (final (i, c) in _conducteurs.indexed) {
        final conducteur = Conducteur(
          id: 'demo-conducteur-${i + 1}',
          prenom: c.$1,
          nom: c.$2,
          telephone: c.$3,
          demo: true,
          suivi: Suivi.nouveau(),
        );
        await ecrire(t, 'conducteurs', conducteur.versLigne());
      }
      // Une vraie fiche porte peut-être déjà l'une de ces plaques : on la garde.
      final reelles = await t.query(
        'vehicules',
        columns: ['immatriculation'],
        where: 'demo = 0 AND supprime_le IS NULL',
      );
      final plaques = reelles.map((l) => l['immatriculation']).toSet();
      final charges = <String>{};
      for (final (i, v) in _vehicules.indexed) {
        if (plaques.contains(v.immatriculation)) continue;
        charges.add(v.id);
        await ecrire(t, 'vehicules', v.versLigne());
        final affectation = Affectation(
          id: 'demo-affectation-${i + 1}',
          vehiculeId: v.id,
          conducteurId: 'demo-conducteur-${i + 1}',
          dateDebut: DateTime(2026, 6),
          demo: true,
          suivi: Suivi.nouveau(),
        );
        await ecrire(t, 'affectations', affectation.versLigne());
      }
      for (final (i, bon) in _bons().indexed) {
        if (!charges.contains(bon.vehiculeId)) continue;
        await ecrire(t, 'bons_carburant', {...bon.versLigne(), 'id': 'demo-bon-${i + 1}'});
      }
    });
  }

  Future<void> retirer() async {
    session.exiger(Permission.gererFlotte);
    await transaction((t) async {
      for (final table in const ['bons_carburant', 'affectations', 'vehicules', 'conducteurs']) {
        final lignes = await t.query(
          table,
          columns: ['id'],
          where: 'demo = 1 AND supprime_le IS NULL',
        );
        for (final ligne in lignes) {
          await marquerSupprimee(t, table, ligne['id']! as String);
        }
      }
    });
  }

  static const List<(String, String, String)> _conducteurs = [
    ('Ibrahima', 'Sow', '77 000 00 01'),
    ('Moussa', 'Fall', '77 000 00 02'),
    ('Awa', 'Diallo', '77 000 00 03'),
  ];

  static final List<Vehicule> _vehicules = [
    _vehicule(
      1,
      'DK-4521-AB',
      'Camion',
      'Actros',
      TypeVehicule.camion,
      TypeCarburant.gasoil,
      400,
      183600,
    ),
    _vehicule(
      2,
      'DK-7712-EF',
      'Camion',
      'Renault',
      TypeVehicule.camion,
      TypeCarburant.gasoil,
      350,
      251000,
    ),
    _vehicule(
      3,
      'DK-8830-CD',
      'Toyota',
      'Hilux',
      TypeVehicule.camionnette,
      TypeCarburant.superSansPlomb,
      80,
      96300,
    ),
  ];

  static Vehicule _vehicule(
    int numero,
    String plaque,
    String marque,
    String modele,
    TypeVehicule type,
    TypeCarburant carburant,
    double capacite,
    int kilometrage,
  ) => Vehicule(
    id: 'demo-vehicule-$numero',
    immatriculation: plaque,
    marque: marque,
    modele: modele,
    type: type,
    carburant: carburant,
    capaciteReservoir: capacite,
    kilometrage: kilometrage,
    kilometrageLe: DateTime(2026, 12, 2),
    demo: true,
    suivi: Suivi.nouveau(),
  );

  /// Un plein validé par véhicule et par mois, de juillet au 2 décembre 2026.
  /// Les distances varient d'un mois à l'autre, comme dans une vraie flotte.
  static Iterable<BonCarburant> _bons() sync* {
    const parcours = [
      [720, 1050, 880, 1180, 940, 610],
      [860, 640, 1020, 790, 1120, 570],
      [480, 610, 350, 660, 520, 390],
    ];
    const consommations = [32.0, 29.5, 10.8];
    const stations = [
      [
        'oasis-thies',
        'oasis-thies',
        'teranga-rufisque',
        'oasis-thies',
        'sahel-diamniadio',
        'oasis-thies',
      ],
      [
        'horizon-mbour',
        'baobab-kaolack',
        'horizon-mbour',
        'horizon-mbour',
        'oasis-thies',
        'horizon-mbour',
      ],
      [
        'teranga-rufisque',
        'teranga-rufisque',
        'sahel-diamniadio',
        'teranga-rufisque',
        'oasis-thies',
        'teranga-rufisque',
      ],
    ];
    var numero = 0;
    for (final (i, vehicule) in _vehicules.indexed) {
      final prix = vehicule.carburant == TypeCarburant.gasoil ? 755 : 990;
      var kilometrage = vehicule.kilometrage - parcours[i].reduce((a, b) => a + b);
      for (var mois = 0; mois < 6; mois++) {
        kilometrage += parcours[i][mois];
        numero++;
        final litres = (parcours[i][mois] * consommations[i] / 100).roundToDouble();
        final date = DateTime(2026, 7 + mois, mois == 5 ? 2 : 6 + 7 * i, 8 + 2 * i, 15);
        yield BonCarburant(
          id: '',
          numeroBon: 'DEMO-2026-${numero.toString().padLeft(4, '0')}',
          dateHeure: date,
          vehiculeId: vehicule.id,
          conducteurId: 'demo-conducteur-${i + 1}',
          stationId: 'station-${stations[i][mois]}',
          typeCarburant: vehicule.carburant,
          litres: litres,
          prixUnitaire: prix,
          montant: (litres * prix).round(),
          kilometrage: kilometrage,
          statut: StatutBon.valide,
          auteurId: 'demo',
          decideParNom: 'Données de démonstration',
          decideLe: date,
          demo: true,
          suivi: Suivi.nouveau(),
        );
      }
    }
  }
}
