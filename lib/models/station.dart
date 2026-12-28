import 'enums.dart';
import 'suivi.dart';

class Station {
  const Station({
    required this.id,
    required this.nom,
    required this.ville,
    required this.adresse,
    required this.suivi,
    this.contact = '',
    this.carburants = const [TypeCarburant.gasoil, TypeCarburant.superSansPlomb],
    this.actif = true,
  });

  factory Station.depuisLigne(Map<String, Object?> l) => Station(
    id: l['id']! as String,
    nom: l['nom']! as String,
    ville: l['ville']! as String,
    adresse: l['adresse']! as String,
    contact: (l['contact'] as String?) ?? '',
    carburants: (l['carburants']! as String)
        .split(',')
        .where((c) => c.isNotEmpty)
        .map(TypeCarburant.depuis)
        .toList(),
    actif: booleen(l['actif']),
    suivi: Suivi.depuisLigne(l),
  );

  final String id;
  final String nom;
  final String ville;
  final String adresse;
  final String contact;
  final List<TypeCarburant> carburants;
  final bool actif;
  final Suivi suivi;

  Map<String, Object?> versLigne() => {
    'id': id,
    'nom': nom,
    'ville': ville,
    'adresse': adresse,
    'contact': contact,
    'carburants': carburants.map((c) => c.code).join(','),
    'actif': actif ? 1 : 0,
    ...suivi.versLigne(),
  };
}
