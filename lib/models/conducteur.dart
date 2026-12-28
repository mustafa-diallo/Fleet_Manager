import 'suivi.dart';

class Conducteur {
  const Conducteur({
    required this.id,
    required this.nom,
    required this.prenom,
    required this.suivi,
    this.userId,
    this.telephone = '',
    this.email = '',
    this.numeroPermis = '',
    this.photo,
    this.actif = true,
    this.demo = false,
  });

  factory Conducteur.depuisLigne(Map<String, Object?> l) => Conducteur(
    id: l['id']! as String,
    userId: l['user_id'] as String?,
    nom: l['nom']! as String,
    prenom: l['prenom']! as String,
    telephone: (l['telephone'] as String?) ?? '',
    email: (l['email'] as String?) ?? '',
    numeroPermis: (l['numero_permis'] as String?) ?? '',
    photo: l['photo'] as String?,
    actif: booleen(l['actif']),
    demo: booleen(l['demo']),
    suivi: Suivi.depuisLigne(l),
  );

  final String id;

  /// Compte de l'application, si le conducteur s'est inscrit.
  final String? userId;
  final String nom;
  final String prenom;
  final String telephone;
  final String email;
  final String numeroPermis;
  final String? photo;
  final bool actif;
  final bool demo;
  final Suivi suivi;

  String get nomComplet => '$prenom $nom'.trim();

  Map<String, Object?> versLigne() => {
    'id': id,
    'user_id': userId,
    'nom': nom,
    'prenom': prenom,
    'telephone': telephone,
    'email': email,
    'numero_permis': numeroPermis,
    'photo': photo,
    'actif': actif ? 1 : 0,
    'demo': demo ? 1 : 0,
    ...suivi.versLigne(),
  };
}
