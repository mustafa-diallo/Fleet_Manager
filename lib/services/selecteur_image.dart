import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../core/utils/erreurs.dart';
import 'preparation_image.dart';

enum OrigineImage { camera, galerie }

abstract interface class SelecteurImage {
  /// Renvoie `null` si l'utilisateur annule.
  Future<Uint8List?> choisir(OrigineImage origine);

  /// Photo prise juste avant qu'Android ne ferme l'application faute de mémoire.
  Future<Uint8List?> recuperer();
}

class SelecteurImageAndroid implements SelecteurImage {
  final ImagePicker _picker = ImagePicker();

  @override
  Future<Uint8List?> choisir(OrigineImage origine) async {
    try {
      final fichier = await _picker.pickImage(
        source: origine == OrigineImage.camera ? ImageSource.camera : ImageSource.gallery,
      );
      return fichier == null ? null : await preparerImage(await fichier.readAsBytes());
    } on PlatformException catch (e) {
      if (e.code.contains('access_denied')) {
        throw const ErreurMetier(
          "L'accès à la caméra est refusé. Autorisez-le dans les paramètres "
          "d'Android, ou choisissez une image dans la galerie.",
        );
      }
      throw const ErreurMetier("L'appareil photo ou la galerie n'a pas pu s'ouvrir.");
    }
  }

  @override
  Future<Uint8List?> recuperer() async {
    final perdue = await _picker.retrieveLostData();
    final fichier = perdue.file;
    return fichier == null ? null : preparerImage(await fichier.readAsBytes());
  }
}
