import '../core/utils/erreurs.dart';
import '../models/enums.dart';
import '../models/utilisateur.dart';

/// Actions soumises à autorisation.
enum Permission { voirToutLaFlotte, gererFlotte, saisirBon, deciderBon, gererUtilisateurs }

/// Droits de chaque rôle. Les mêmes règles sont écrites dans
/// `firebase/firestore.rules` : le serveur les vérifie une seconde fois.
abstract final class Droits {
  static const Map<RoleUtilisateur, Set<Permission>> _parRole = {
    RoleUtilisateur.conducteur: {Permission.saisirBon},
    RoleUtilisateur.gestionnaire: {
      Permission.voirToutLaFlotte,
      Permission.gererFlotte,
      Permission.saisirBon,
      Permission.deciderBon,
    },
    RoleUtilisateur.administrateur: {
      Permission.voirToutLaFlotte,
      Permission.gererFlotte,
      Permission.saisirBon,
      Permission.deciderBon,
      Permission.gererUtilisateurs,
    },
  };

  static bool peut(Utilisateur? utilisateur, Permission permission) {
    if (utilisateur == null || !utilisateur.actif) return false;
    return _parRole[utilisateur.role]!.contains(permission);
  }

  static void exiger(Utilisateur? utilisateur, Permission permission) {
    if (!peut(utilisateur, permission)) throw const AccesRefuse();
  }
}
