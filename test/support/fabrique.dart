import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Vrai moteur SQLite, exécuté sur l'ordinateur pendant les tests.
DatabaseFactory preparerFabrique() {
  sqfliteFfiInit();
  return databaseFactoryFfi;
}
