import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/utils/erreurs.dart';
import '../models/conducteur.dart';
import '../models/enums.dart';
import '../models/suivi.dart';
import '../models/utilisateur.dart';
import 'distant/source_distante.dart';

class DemandeInscription {
  const DemandeInscription({
    required this.nom,
    required this.prenom,
    required this.adresse,
    required this.telephone,
    required this.email,
    required this.motDePasse,
  });

  final String nom;
  final String prenom;
  final String adresse;
  final String telephone;
  final String email;
  final String motDePasse;
}

/// Comptes et session. Firebase conserve la session sur le téléphone et reste
/// seul à manipuler les mots de passe.
abstract interface class ServiceAuth {
  /// Compte connecté lors de la dernière utilisation, même hors ligne.
  Future<String?> uidMemorise();
  Future<String> connecter(String email, String motDePasse);
  Future<String> inscrire(DemandeInscription demande);
  Future<void> reinitialiserMotDePasse(String email);
  Future<void> deconnecter();
}

class ServiceAuthFirebase implements ServiceAuth {
  ServiceAuthFirebase(this._auth, this._firestore);

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  @override
  Future<String?> uidMemorise() async => (await _auth.authStateChanges().first)?.uid;

  @override
  Future<String> connecter(String email, String motDePasse) => _traduire(() async {
    final reponse = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: motDePasse,
    );
    return reponse.user!.uid;
  });

  /// Crée le compte, puis le profil et la fiche conducteur. Tout nouveau compte
  /// est conducteur : les règles Firestore refusent un autre rôle.
  @override
  Future<String> inscrire(DemandeInscription demande) => _traduire(() async {
    final reponse = await _auth.createUserWithEmailAndPassword(
      email: demande.email.trim(),
      password: demande.motDePasse,
    );
    final compte = reponse.user!;
    try {
      final lot = _firestore.batch();
      lignesInscription(compte.uid, demande).forEach((table, ligne) {
        lot.set(_firestore.collection(table).doc(compte.uid), {
          ...ligne,
          champDateServeur: FieldValue.serverTimestamp(),
        });
      });
      await lot.commit().timeout(const Duration(seconds: 30));
    } on Exception {
      // Sans profil, le compte serait inutilisable : on l'annule.
      await compte.delete();
      rethrow;
    }
    return compte.uid;
  });

  @override
  Future<void> reinitialiserMotDePasse(String email) => _traduire(() async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      // Ne pas révéler si une adresse possède un compte.
      if (e.code != 'user-not-found') rethrow;
    }
  });

  @override
  Future<void> deconnecter() => _auth.signOut();

  static Future<T> _traduire<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FirebaseAuthException catch (e) {
      throw ErreurMetier(messageAuth(e.code));
    } on ErreurMetier {
      rethrow;
    } on Exception {
      throw const ErreurReseau();
    }
  }
}

/// Lignes créées à l'inscription, dans `users` et `conducteurs`.
Map<String, Map<String, Object?>> lignesInscription(String uid, DemandeInscription d) {
  final maintenant = DateTime.now();
  final suivi = Suivi(
    creeLe: maintenant,
    modifieLe: maintenant,
    version: 1,
    versionDistante: 1,
    statutSync: StatutSync.synchronise,
  );
  final utilisateur = Utilisateur(
    id: uid,
    nom: d.nom.trim(),
    prenom: d.prenom.trim(),
    adresse: d.adresse.trim(),
    telephone: d.telephone.trim(),
    email: d.email.trim().toLowerCase(),
    role: RoleUtilisateur.conducteur,
    suivi: suivi,
  );
  final fiche = Conducteur(
    id: uid,
    userId: uid,
    nom: utilisateur.nom,
    prenom: utilisateur.prenom,
    telephone: utilisateur.telephone,
    email: utilisateur.email,
    suivi: suivi,
  );
  return {
    'users': utilisateur.versLigne(),
    'conducteurs': {...fiche.versLigne(), 'conducteur_uid': uid},
  };
}

String messageAuth(String code) => switch (code) {
  'invalid-credential' ||
  'wrong-password' ||
  'user-not-found' ||
  'invalid-email' => 'Email ou mot de passe incorrect.',
  'user-disabled' => 'Ce compte est désactivé. Contactez votre administrateur.',
  'email-already-in-use' => 'Un compte existe déjà avec cette adresse email.',
  'weak-password' => 'Ce mot de passe est trop simple.',
  'too-many-requests' => 'Trop de tentatives. Patientez quelques minutes.',
  'network-request-failed' => const ErreurReseau().message,
  'operation-not-allowed' => "La connexion par email n'est pas activée dans la console Firebase.",
  _ => 'La connexion a échoué. Réessayez.',
};
