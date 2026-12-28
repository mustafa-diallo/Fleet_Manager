import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../../core/utils/erreurs.dart';
import 'analyseur_ticket.dart';
import 'element_texte.dart';
import 'ticket_lu.dart';

/// Lit un ticket photographié. L'interface permet aux tests de fournir leur
/// propre lecteur de texte.
abstract interface class ServiceOcr {
  Future<TicketLu> lire(Uint8List image);
}

/// Lecture avec ML Kit, sur le téléphone et sans connexion Internet.
class ServiceOcrMlKit implements ServiceOcr {
  @override
  Future<TicketLu> lire(Uint8List image) async {
    final fichier = File(
      '${Directory.systemTemp.path}/ticket_${DateTime.now().microsecondsSinceEpoch}.jpg',
    );
    final lecteur = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      await fichier.writeAsBytes(image, flush: true);
      final resultat = await lecteur.processImage(InputImage.fromFilePath(fichier.path));
      return AnalyseurTicket.depuisElements(versElements(resultat)).analyser();
    } on Exception {
      throw const ErreurMetier(
        'La lecture du ticket a échoué. Reprenez la photo ou saisissez le bon à la main.',
      );
    } finally {
      await lecteur.close();
      if (fichier.existsSync()) await fichier.delete();
    }
  }

  static List<ElementTexte> versElements(RecognizedText resultat) => [
    for (final bloc in resultat.blocks)
      for (final ligne in bloc.lines)
        ElementTexte(
          texte: ligne.text,
          centreX: ligne.boundingBox.center.dx,
          centreY: ligne.boundingBox.center.dy,
          hauteur: _hauteur(ligne),
          angle: ligne.angle ?? 0,
        ),
  ];

  /// Hauteur réelle du texte, même incliné : distance entre deux coins.
  static double _hauteur(TextLine ligne) {
    if (ligne.cornerPoints.length < 4) return ligne.boundingBox.height;
    final haut = ligne.cornerPoints.first;
    final bas = ligne.cornerPoints.last;
    return sqrt(pow(haut.x - bas.x, 2) + pow(haut.y - bas.y, 2));
  }
}
