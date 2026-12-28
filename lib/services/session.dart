import 'package:flutter/foundation.dart';

import '../core/utils/erreurs.dart';
import '../models/utilisateur.dart';
import 'droits.dart';

/// Utilisateur connecté. Les dépôts s'y réfèrent pour vérifier les droits.
class Session extends ChangeNotifier {
  Utilisateur? _utilisateur;

  Utilisateur? get utilisateur => _utilisateur;

  Utilisateur get moi {
    final courant = _utilisateur;
    if (courant == null) throw const AccesRefuse('Vous devez être connecté.');
    return courant;
  }

  bool peut(Permission permission) => Droits.peut(_utilisateur, permission);

  void exiger(Permission permission) => Droits.exiger(_utilisateur, permission);

  void ouvrir(Utilisateur utilisateur) {
    _utilisateur = utilisateur;
    notifyListeners();
  }

  void fermer() {
    _utilisateur = null;
    notifyListeners();
  }
}
