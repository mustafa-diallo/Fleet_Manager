import 'dart:io';
import 'dart:typed_data';

import 'package:sqflite/sqflite.dart';

/// Rangement des photos sur le téléphone. En base, on ne garde que leur nom.
abstract interface class StockageImages {
  Future<void> enregistrer(String nom, Uint8List image);
  Future<Uint8List?> lire(String nom);
}

/// Nom unique : une photo remplacée change de nom, si bien que les autres
/// appareils téléchargent la nouvelle au lieu de garder l'ancienne.
String nouveauNomImage(String type, String id) =>
    '${type}_${id}_${DateTime.now().millisecondsSinceEpoch}.jpg';

/// Photos dans le dossier privé de l'application, supprimé avec elle.
class StockageImagesFichiers implements StockageImages {
  Directory? _dossier;

  Future<Directory> _ouvrir() async {
    final existant = _dossier;
    if (existant != null) return existant;
    final dossier = Directory('${await getDatabasesPath()}/images');
    await dossier.create(recursive: true);
    return _dossier = dossier;
  }

  @override
  Future<void> enregistrer(String nom, Uint8List image) async {
    final dossier = await _ouvrir();
    await File('${dossier.path}/$nom').writeAsBytes(image, flush: true);
  }

  @override
  Future<Uint8List?> lire(String nom) async {
    final fichier = File('${(await _ouvrir()).path}/$nom');
    return fichier.existsSync() ? fichier.readAsBytes() : null;
  }
}
