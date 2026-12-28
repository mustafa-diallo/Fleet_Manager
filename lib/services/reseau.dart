import 'package:connectivity_plus/connectivity_plus.dart';

/// État de la connexion du téléphone.
abstract interface class Reseau {
  Future<bool> estConnecte();
  Stream<bool> get changements;
}

class ReseauAndroid implements Reseau {
  final Connectivity _connectivite = Connectivity();

  static bool _connecte(List<ConnectivityResult> resultats) =>
      resultats.any((r) => r != ConnectivityResult.none);

  @override
  Future<bool> estConnecte() async => _connecte(await _connectivite.checkConnectivity());

  @override
  Stream<bool> get changements => _connectivite.onConnectivityChanged.map(_connecte);
}
