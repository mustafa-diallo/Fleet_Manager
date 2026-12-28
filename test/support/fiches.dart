import 'package:fleet_manager/core/utils/identifiants.dart';
import 'package:fleet_manager/models/bon_carburant.dart';
import 'package:fleet_manager/models/enums.dart';
import 'package:fleet_manager/models/suivi.dart';
import 'package:fleet_manager/models/vehicule.dart';

Vehicule creerVehicule({
  String id = 'vehicule-1',
  String plaque = 'DK-4521-AB',
  String modele = 'Actros',
  int kilometrage = 184000,
  TypeVehicule type = TypeVehicule.camion,
}) => Vehicule(
  id: id,
  immatriculation: plaque,
  marque: 'Mercedes',
  modele: modele,
  type: type,
  carburant: TypeCarburant.gasoil,
  capaciteReservoir: 400,
  kilometrage: kilometrage,
  kilometrageLe: DateTime.fromMillisecondsSinceEpoch(0),
  suivi: Suivi.nouveau(),
);

BonCarburant creerBon({
  required String conducteurId,
  required String auteurId,
  String? id,
  String numero = 'BC-2026-0142',
  String vehiculeId = 'vehicule-1',
  int kilometrage = 184320,
  double litres = 85,
  DateTime? date,
}) => BonCarburant(
  id: id ?? nouvelIdentifiant(),
  numeroBon: numero,
  dateHeure: date ?? DateTime(2026, 12, 14, 8, 42),
  vehiculeId: vehiculeId,
  conducteurId: conducteurId,
  stationId: 'station-oasis-thies',
  typeCarburant: TypeCarburant.gasoil,
  litres: litres,
  prixUnitaire: 755,
  montant: (litres * 755).round(),
  kilometrage: kilometrage,
  auteurId: auteurId,
  suivi: Suivi.nouveau(),
);
