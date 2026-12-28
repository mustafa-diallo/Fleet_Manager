import '../core/utils/erreurs.dart';
import '../models/enums.dart';
import '../models/utilisateur.dart';
import '../services/droits.dart';
import 'depot.dart';

class UtilisateurRepository extends Depot {
  UtilisateurRepository(super.base, super.session);

  Future<Utilisateur?> parId(String id) async {
    final lignes = await db.query('users', where: 'id = ?', whereArgs: [id]);
    return lignes.isEmpty ? null : Utilisateur.depuisLigne(lignes.first);
  }

  Future<List<Utilisateur>> lister({String recherche = ''}) async {
    session.exiger(Permission.gererUtilisateurs);
    final lignes = await db.query(
      'users',
      where: "supprime_le IS NULL AND (nom || ' ' || prenom || ' ' || email) LIKE ?",
      whereArgs: ['%${recherche.trim()}%'],
      orderBy: 'nom COLLATE NOCASE, prenom COLLATE NOCASE',
    );
    return lignes.map(Utilisateur.depuisLigne).toList();
  }

  /// Chacun peut modifier ses coordonnées, jamais son rôle.
  Future<void> modifierMonProfil({
    required String nom,
    required String prenom,
    required String adresse,
    required String telephone,
  }) async {
    final modifie = session.moi.copie(
      nom: nom.trim(),
      prenom: prenom.trim(),
      adresse: adresse.trim(),
      telephone: telephone.trim(),
    );
    await transaction((t) => ecrire(t, 'users', modifie.versLigne()));
    session.ouvrir((await parId(modifie.id))!);
  }

  Future<void> changerRole(Utilisateur cible, RoleUtilisateur role) async {
    session.exiger(Permission.gererUtilisateurs);
    _refuserSurSoi(cible);
    await transaction((t) => ecrire(t, 'users', cible.copie(role: role).versLigne()));
  }

  Future<void> changerActif(Utilisateur cible, {required bool actif}) async {
    session.exiger(Permission.gererUtilisateurs);
    _refuserSurSoi(cible);
    await transaction((t) => ecrire(t, 'users', cible.copie(actif: actif).versLigne()));
  }

  /// Évite qu'un administrateur se retire lui-même ses droits par erreur.
  void _refuserSurSoi(Utilisateur cible) {
    if (cible.id == session.moi.id) {
      throw const ErreurMetier('Vous ne pouvez pas modifier votre propre rôle.');
    }
  }
}
