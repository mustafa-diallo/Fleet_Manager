import '../core/utils/normalisation.dart';
import 'enums.dart';
import 'suivi.dart';

class Vehicule {
  const Vehicule({
    required this.id,
    required this.immatriculation,
    required this.marque,
    required this.modele,
    required this.type,
    required this.carburant,
    required this.capaciteReservoir,
    required this.kilometrage,
    required this.kilometrageLe,
    required this.suivi,
    this.etat = EtatVehicule.actif,
    this.photo,
    this.archive = false,
    this.demo = false,
  });

  factory Vehicule.depuisLigne(Map<String, Object?> l) => Vehicule(
    id: l['id']! as String,
    immatriculation: l['immatriculation']! as String,
    marque: l['marque']! as String,
    modele: l['modele']! as String,
    type: TypeVehicule.depuis(l['type']! as String),
    carburant: TypeCarburant.depuis(l['carburant']! as String),
    capaciteReservoir: (l['capacite_reservoir']! as num).toDouble(),
    kilometrage: (l['kilometrage']! as num).toInt(),
    kilometrageLe: dateDepuis(l['kilometrage_le']),
    etat: EtatVehicule.depuis(l['etat']! as String),
    photo: l['photo'] as String?,
    archive: booleen(l['archive']),
    demo: booleen(l['demo']),
    suivi: Suivi.depuisLigne(l),
  );

  final String id;
  final String immatriculation;
  final String marque;
  final String modele;
  final TypeVehicule type;
  final TypeCarburant carburant;
  final double capaciteReservoir;
  final int kilometrage;

  /// Date du relevé, nécessaire pour juger un ticket saisi en retard.
  final DateTime kilometrageLe;
  final EtatVehicule etat;
  final String? photo;
  final bool archive;
  final bool demo;
  final Suivi suivi;

  String get libelle => '$marque $modele'.trim();

  Vehicule copie({
    EtatVehicule? etat,
    bool? archive,
    int? kilometrage,
    DateTime? kilometrageLe,
    String? photo,
  }) => Vehicule(
    id: id,
    immatriculation: immatriculation,
    marque: marque,
    modele: modele,
    type: type,
    carburant: carburant,
    capaciteReservoir: capaciteReservoir,
    kilometrage: kilometrage ?? this.kilometrage,
    kilometrageLe: kilometrageLe ?? this.kilometrageLe,
    etat: etat ?? this.etat,
    photo: photo ?? this.photo,
    archive: archive ?? this.archive,
    demo: demo,
    suivi: suivi,
  );

  Map<String, Object?> versLigne() => {
    'id': id,
    'immatriculation': immatriculation,
    'immatriculation_norm': Normalisation.identifiant(immatriculation),
    'marque': marque,
    'modele': modele,
    'type': type.code,
    'carburant': carburant.code,
    'capacite_reservoir': capaciteReservoir,
    'kilometrage': kilometrage,
    'kilometrage_le': kilometrageLe.millisecondsSinceEpoch,
    'etat': etat.code,
    'photo': photo,
    'archive': archive ? 1 : 0,
    'demo': demo ? 1 : 0,
    ...suivi.versLigne(),
  };
}
