import 'enums.dart';
import 'suivi.dart';

/// Compte de l'application. Le mot de passe n'y figure jamais : il est géré
/// uniquement par Firebase Authentication.
class Utilisateur {
  const Utilisateur({
    required this.id,
    required this.nom,
    required this.prenom,
    required this.email,
    required this.role,
    required this.suivi,
    this.adresse = '',
    this.telephone = '',
    this.actif = true,
  });

  factory Utilisateur.depuisLigne(Map<String, Object?> l) => Utilisateur(
    id: l['id']! as String,
    nom: l['nom']! as String,
    prenom: l['prenom']! as String,
    adresse: (l['adresse'] as String?) ?? '',
    telephone: (l['telephone'] as String?) ?? '',
    email: l['email']! as String,
    role: RoleUtilisateur.depuis(l['role']! as String),
    actif: booleen(l['actif']),
    suivi: Suivi.depuisLigne(l),
  );

  /// Identique à l'identifiant Firebase (`uid_distant`).
  final String id;
  final String nom;
  final String prenom;
  final String adresse;
  final String telephone;
  final String email;
  final RoleUtilisateur role;
  final bool actif;
  final Suivi suivi;

  String get nomComplet => '$prenom $nom'.trim();

  String get initiales {
    String premiere(String t) => t.isEmpty ? '' : t[0].toUpperCase();
    return '${premiere(prenom)}${premiere(nom)}';
  }

  bool get estConducteur => role == RoleUtilisateur.conducteur;
  bool get estAdministrateur => role == RoleUtilisateur.administrateur;

  Utilisateur copie({
    String? nom,
    String? prenom,
    String? adresse,
    String? telephone,
    RoleUtilisateur? role,
    bool? actif,
  }) => Utilisateur(
    id: id,
    nom: nom ?? this.nom,
    prenom: prenom ?? this.prenom,
    adresse: adresse ?? this.adresse,
    telephone: telephone ?? this.telephone,
    email: email,
    role: role ?? this.role,
    actif: actif ?? this.actif,
    suivi: suivi,
  );

  Map<String, Object?> versLigne() => {
    'id': id,
    'uid_distant': id,
    'nom': nom,
    'prenom': prenom,
    'adresse': adresse,
    'telephone': telephone,
    'email': email,
    'role': role.code,
    'actif': actif ? 1 : 0,
    ...suivi.versLigne(),
  };
}
