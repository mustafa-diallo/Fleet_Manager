import '../models/enums.dart';
import '../models/station.dart';
import '../models/suivi.dart';

/// Les cinq stations du sujet, chargées au premier lancement.
///
/// Les identifiants sont fixes : deux téléphones qui les chargent hors ligne
/// ne créent pas de doublon dans Firestore.
List<Station> stationsInitiales() {
  final date = DateTime(2026);
  Station station(String cle, String nom, String ville, String adresse, [String tel = '']) {
    return Station(
      id: 'station-$cle',
      nom: nom,
      ville: ville,
      adresse: adresse,
      contact: tel,
      suivi: Suivi(creeLe: date, modifieLe: date, statutSync: StatutSync.synchronise),
    );
  }

  return [
    station('oasis-thies', 'Station Oasis Thiès', 'Thiès', 'Route de Dakar', '33 951 00 00'),
    station(
      'horizon-mbour',
      'Station Horizon Mbour',
      'Mbour',
      'Avenue Caroline Faye',
      '33 957 11 22',
    ),
    station(
      'teranga-rufisque',
      'Station Teranga Rufisque',
      'Rufisque',
      'Route de Bargny',
      '33 836 44 55',
    ),
    station('sahel-diamniadio', 'Station Sahel Diamniadio', 'Diamniadio', 'Sortie Pôle urbain'),
    station('baobab-kaolack', 'Station Baobab Kaolack', 'Kaolack', 'Route de Kaolack Centre'),
  ];
}
