import 'package:sqflite/sqflite.dart';

import '../database/base_locale.dart';
import '../models/enums.dart';
import '../services/session.dart';

/// Base commune des dépôts : accès à SQLite et écriture synchronisable.
abstract class Depot {
  Depot(this.base, this.session);

  final BaseLocale base;
  final Session session;

  Database get db => base.db;

  /// Exécute [action] dans une transaction, puis prévient les écrans.
  Future<T> transaction<T>(Future<T> Function(Transaction t) action) async {
    final resultat = await db.transaction(action);
    base.signaler();
    return resultat;
  }

  /// Écrit une ligne et programme son envoi, dans la même transaction : une
  /// donnée enregistrée ne peut donc jamais être oubliée par la synchronisation.
  Future<void> ecrire(DatabaseExecutor t, String table, Map<String, Object?> ligne) async {
    final id = ligne['id']! as String;
    final existantes = await t.query(
      table,
      columns: ['version', 'version_distante', 'cree_le'],
      where: 'id = ?',
      whereArgs: [id],
    );
    final maintenant = DateTime.now().millisecondsSinceEpoch;
    final valeurs = {...ligne, 'modifie_le': maintenant, 'statut_sync': StatutSync.enAttente.code};
    if (existantes.isEmpty) {
      valeurs['version'] = 1;
      await t.insert(table, valeurs);
    } else {
      final ancienne = existantes.first;
      valeurs['version'] = (ancienne['version']! as int) + 1;
      valeurs['version_distante'] = ancienne['version_distante'];
      valeurs['cree_le'] = ancienne['cree_le'];
      await t.update(table, valeurs, where: 'id = ?', whereArgs: [id]);
    }
    await programmerEnvoi(t, table, id);
  }

  /// Suppression logique, propagée aux autres appareils.
  Future<void> marquerSupprimee(DatabaseExecutor t, String table, String id) async {
    final lignes = await t.query(table, where: 'id = ?', whereArgs: [id]);
    if (lignes.isEmpty) return;
    await ecrire(t, table, {...lignes.first, 'supprime_le': DateTime.now().millisecondsSinceEpoch});
  }

  static Future<void> programmerEnvoi(DatabaseExecutor t, String entite, String id) async {
    await t.insert('file_sync', {
      'entite': entite,
      'entite_id': id,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}
