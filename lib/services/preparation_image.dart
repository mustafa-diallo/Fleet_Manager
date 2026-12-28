import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

import '../core/constants/app_constants.dart';
import '../core/utils/erreurs.dart';

/// Redresse et allège une photo hors du fil d'affichage, pour que l'écran
/// reste fluide. Le résultat tient toujours dans un document Firestore.
Future<Uint8List> preparerImage(Uint8List originale) async {
  final image = await compute(allegerImage, originale);
  if (image == null) throw const ErreurMetier("Ce fichier n'est pas une image lisible.");
  return image;
}

Uint8List? allegerImage(Uint8List originale) {
  final decodee = img.decodeImage(originale);
  if (decodee == null) return null;
  // Applique l'orientation notée par l'appareil photo.
  var image = img.bakeOrientation(decodee);
  final maximum = AppConstants.largeurMaxImage.round();
  if (image.width > maximum) image = img.copyResize(image, width: maximum);

  var qualite = AppConstants.qualiteImage;
  var resultat = img.encodeJpg(image, quality: qualite);
  while (resultat.length > AppConstants.tailleMaxImageOctets) {
    if (qualite > 50) {
      qualite -= 10;
    } else {
      image = img.copyResize(image, width: (image.width * 0.8).round());
    }
    resultat = img.encodeJpg(image, quality: qualite);
  }
  return resultat;
}
