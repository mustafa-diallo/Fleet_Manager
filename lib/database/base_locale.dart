import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import 'schema.dart';
import 'stations_initiales.dart';

/// Base SQLite de l'utilisateur connecté.
///
/// Chaque compte possède son propre fichier : sur un téléphone partagé, un
/// conducteur ne peut pas lire les bons d'un autre. Les écrans écoutent cet
/// objet et se rechargent quand [signaler] est appelé après une écriture.
class BaseLocale extends ChangeNotifier {
  BaseLocale({this._fabrique, this.dossier});

  final DatabaseFactory? _fabrique;

  /// Dossier des bases ; utilisé par les tests. Par défaut, celui d'Android.
  final String? dossier;

  Database? _db;

  DatabaseFactory get _usine => _fabrique ?? databaseFactory;

  bool get estOuverte => _db != null;

  Database get db {
    final base = _db;
    if (base == null) throw StateError('La base locale est fermée.');
    return base;
  }

  Future<void> ouvrir(String uid) async {
    await fermer();
    final racine = dossier ?? await _usine.getDatabasesPath();
    final chemin = dossier == inMemoryDatabasePath ? inMemoryDatabasePath : '$racine/fleet_$uid.db';
    _db = await _usine.openDatabase(
      chemin,
      options: OpenDatabaseOptions(
        version: migrations.length,
        singleInstance: chemin != inMemoryDatabasePath,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, version) => _migrer(db, 0, version),
        onUpgrade: _migrer,
      ),
    );
  }

  Future<void> fermer() async {
    final ancienne = _db;
    _db = null;
    await ancienne?.close();
  }

  /// Prévient les écrans qu'une donnée a changé.
  void signaler() => notifyListeners();

  /// Efface les données de flotte, par exemple quand un gestionnaire redevient
  /// conducteur et ne doit plus voir les bons des autres.
  Future<void> viderDonnees({required String saufUtilisateur}) async {
    await db.transaction((t) async {
      await t.execute('PRAGMA defer_foreign_keys = ON');
      for (final table in const [
        'historique_validations',
        'bons_carburant',
        'affectations',
        'vehicules',
        'conducteurs',
        'stations',
        'file_sync',
        'parametres',
      ]) {
        await t.delete(table);
      }
      await t.delete('users', where: 'id <> ?', whereArgs: [saufUtilisateur]);
      await _chargerStations(t);
    });
    signaler();
  }

  static Future<void> _migrer(Database db, int ancienne, int nouvelle) async {
    for (var version = ancienne; version < nouvelle; version++) {
      for (final instruction in migrations[version]) {
        await db.execute(instruction);
      }
    }
    if (ancienne == 0) await _chargerStations(db);
  }

  static Future<void> _chargerStations(DatabaseExecutor db) async {
    for (final station in stationsInitiales()) {
      await db.insert('stations', station.versLigne());
    }
  }
}
