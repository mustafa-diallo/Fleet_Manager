import 'package:fleet_manager/core/utils/normalisation.dart';
import 'package:fleet_manager/models/enums.dart';
import 'package:fleet_manager/services/ocr/ticket_lu.dart';
import 'package:flutter_test/flutter_test.dart';

/// Valeurs données par le sujet. Elles ne servent qu'à juger les résultats :
/// aucun fichier de `lib/` ne les contient.
class TicketAttendu {
  const TicketAttendu(
    this.station,
    this.date,
    this.numero,
    this.vehicule,
    this.plaque,
    this.conducteur, //
    this.kilometrage,
    this.carburant,
    this.litres,
    this.prix,
    this.montant,
  );

  final String station;
  final String date;
  final String numero;
  final String vehicule;
  final String plaque;
  final String conducteur;
  final int kilometrage;
  final TypeCarburant carburant;
  final double litres;
  final int prix;
  final int montant;
}

const List<TicketAttendu> valeursAttendues = [
  TicketAttendu(
    'Station Oasis Thiès',
    '2026-12-14 08:42',
    'BC-2026-0142',
    'Camion Actros', //
    'DK-4521-AB',
    'Ibrahima Sow',
    184320,
    TypeCarburant.gasoil,
    85,
    755,
    64175,
  ),
  TicketAttendu(
    'Station Horizon Mbour',
    '2026-12-15 14:15',
    'BC-2026-0157',
    'Camion Renault', //
    'DK-7712-EF',
    'Moussa Fall',
    251604,
    TypeCarburant.gasoil,
    120,
    755,
    90600,
  ),
  TicketAttendu(
    'Station Teranga Rufisque',
    '2026-12-16 17:30',
    'BC-2026-0163',
    'Toyota Hilux', //
    'DK-8830-CD',
    'Awa Diallo',
    96750,
    TypeCarburant.superSansPlomb,
    42.3,
    990,
    41877,
  ),
];

/// Compare les onze champs, sans tenir compte des accents ni de la casse que
/// le ticket imprime en majuscules.
void verifierTicket(TicketLu lu, TicketAttendu attendu) {
  void texte(String champ, ChampLu<String> valeur, String reference) {
    expect(Normalisation.cle(valeur.valeur ?? ''), Normalisation.cle(reference), reason: champ);
  }

  texte('station', lu.station, attendu.station);
  expect(lu.dateHeure.valeur, DateTime.parse(attendu.date), reason: 'date');
  texte('numéro', lu.numeroBon, attendu.numero);
  texte('véhicule', lu.vehicule, attendu.vehicule);
  texte('plaque', lu.immatriculation, attendu.plaque);
  texte('conducteur', lu.conducteur, attendu.conducteur);
  expect(lu.kilometrage.valeur, attendu.kilometrage, reason: 'kilométrage');
  expect(lu.carburant.valeur, attendu.carburant, reason: 'carburant');
  expect(lu.litres.valeur, attendu.litres, reason: 'litres');
  expect(lu.prixUnitaire.valeur, attendu.prix, reason: 'prix');
  expect(lu.montant.valeur, attendu.montant, reason: 'montant');
}
