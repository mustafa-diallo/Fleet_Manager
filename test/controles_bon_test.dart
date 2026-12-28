import 'package:fleet_manager/models/bon_carburant.dart';
import 'package:fleet_manager/models/conducteur.dart';
import 'package:fleet_manager/models/enums.dart';
import 'package:fleet_manager/models/suivi.dart';
import 'package:fleet_manager/models/vehicule.dart';
import 'package:fleet_manager/repositories/statistiques_repository.dart';
import 'package:fleet_manager/services/controles_bon.dart';
import 'package:flutter_test/flutter_test.dart';

final _maintenant = DateTime(2026, 12, 20);

Vehicule _vehicule({EtatVehicule etat = EtatVehicule.actif, bool archive = false}) => Vehicule(
  id: 'v',
  immatriculation: 'DK-4521-AB',
  marque: 'Camion',
  modele: 'Actros',
  type: TypeVehicule.camion,
  carburant: TypeCarburant.gasoil,
  capaciteReservoir: 100,
  kilometrage: 184000,
  kilometrageLe: DateTime(2026, 12),
  etat: etat,
  archive: archive,
  suivi: Suivi.nouveau(),
);

BonCarburant _bon({
  double litres = 85,
  int prix = 755,
  int montant = 64175,
  int kilometrage = 184320,
  TypeCarburant carburant = TypeCarburant.gasoil,
  DateTime? date,
}) => BonCarburant(
  id: 'b',
  numeroBon: 'BC-1',
  dateHeure: date ?? DateTime(2026, 12, 14, 8, 42),
  vehiculeId: 'v',
  conducteurId: 'c',
  stationId: 's',
  typeCarburant: carburant,
  litres: litres,
  prixUnitaire: prix,
  montant: montant,
  kilometrage: kilometrage,
  auteurId: 'u',
  suivi: Suivi.nouveau(),
);

void main() {
  List<AnomalieBon> verifier(
    BonCarburant bon, {
    Vehicule? vehicule,
    bool conducteurActif = true,
    BonCarburant? precedent,
    BonCarburant? suivant,
    BonCarburant? memeNumero,
    BonCarburant? memesDonnees,
    BonCarburant? doublonProbable,
    bool affecte = true,
  }) => ControlesBon.verifier(
    bon,
    ContexteControle(
      vehicule: vehicule ?? _vehicule(),
      conducteur: Conducteur(
        id: 'c',
        nom: 'Sow',
        prenom: 'Ibrahima',
        actif: conducteurActif,
        suivi: Suivi.nouveau(),
      ),
      maintenant: _maintenant,
      precedent: precedent,
      suivant: suivant,
      memeNumero: memeNumero,
      memesDonnees: memesDonnees,
      doublonProbable: doublonProbable,
      conducteurAffecte: affecte,
    ),
  );

  void attendre(List<AnomalieBon> anomalies, ChampBon champ, {bool bloquante = true}) {
    expect(anomalies, hasLength(1));
    expect(anomalies.single.champ, champ);
    expect(anomalies.single.bloquante, bloquante);
  }

  test('un bon correct ne déclenche rien', () => expect(verifier(_bon()), isEmpty));

  group('Montant', () {
    test('un arrondi est accepté', () => expect(verifier(_bon(montant: 64180)), isEmpty));
    test('un écart est refusé', () {
      attendre(verifier(_bon(montant: 84175)), ChampBon.montant);
    });
  });

  test('quantité supérieure au réservoir', () {
    attendre(verifier(_bon(litres: 120, montant: 90600)), ChampBon.litres);
    expect(verifier(_bon(litres: 100, montant: 75500)), isEmpty);
  });

  group('Kilométrage', () {
    test('égal ou inférieur au relevé du véhicule', () {
      attendre(verifier(_bon(kilometrage: 184000)), ChampBon.kilometrage);
    });
    test('un ticket saisi en retard est comparé aux pleins voisins', () {
      final ancien = _bon(kilometrage: 183500, date: DateTime(2026, 11, 20));
      final avant = _bon(kilometrage: 183000, date: DateTime(2026, 11));
      expect(verifier(ancien, precedent: avant), isEmpty);
      final apres = _bon(kilometrage: 183400, date: DateTime(2026, 11, 25));
      attendre(verifier(ancien, precedent: avant, suivant: apres), ChampBon.kilometrage);
    });
  });

  test('carburant incompatible', () {
    attendre(verifier(_bon(carburant: TypeCarburant.superSansPlomb)), ChampBon.carburant);
  });

  test('date future', () {
    attendre(verifier(_bon(date: DateTime(2026, 12, 21))), ChampBon.date);
  });

  test('véhicule et conducteur', () {
    attendre(verifier(_bon(), vehicule: _vehicule(archive: true)), ChampBon.vehicule);
    attendre(
      verifier(_bon(), vehicule: _vehicule(etat: EtatVehicule.immobilise)),
      ChampBon.vehicule,
    );
    attendre(
      verifier(_bon(), vehicule: _vehicule(etat: EtatVehicule.maintenance)),
      ChampBon.vehicule,
      bloquante: false,
    );
    attendre(verifier(_bon(), conducteurActif: false), ChampBon.conducteur);
    attendre(verifier(_bon(), affecte: false), ChampBon.conducteur, bloquante: false);
  });

  test('doublons', () {
    attendre(verifier(_bon(), memeNumero: _bon()), ChampBon.numero);
    attendre(verifier(_bon(), memesDonnees: _bon()), ChampBon.numero);
    attendre(verifier(_bon(), doublonProbable: _bon()), ChampBon.numero, bloquante: false);
  });

  group('Consommation moyenne', () {
    test('le premier plein ne compte pas', () {
      final moyenne = consommationMoyenne(const [
        PleinReleve(1000, 50),
        PleinReleve(1500, 40),
        PleinReleve(2000, 60),
      ]);
      expect(moyenne, 10);
    });
    test('non calculable avec un seul plein ou sans distance', () {
      expect(consommationMoyenne(const [PleinReleve(1000, 50)]), isNull);
      expect(consommationMoyenne(const [PleinReleve(1000, 50), PleinReleve(1000, 20)]), isNull);
    });
  });
}
