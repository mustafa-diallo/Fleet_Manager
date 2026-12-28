import 'dart:typed_data';

import '../core/utils/erreurs.dart';
import '../core/utils/normalisation.dart';
import '../models/conducteur.dart';
import '../services/droits.dart';
import '../services/stockage_images.dart';
import 'depot.dart';

class ConducteurRepository extends Depot {
  ConducteurRepository(super.base, super.session, this.images);

  final StockageImages images;

  /// Écarte la fiche créée à l'inscription d'un compte devenu gestionnaire.
  static const String horsGestion =
      "(user_id IS NULL OR user_id IN (SELECT id FROM users WHERE role = 'conducteur'))";

  Future<List<Conducteur>> lister({String recherche = '', bool actifsSeulement = false}) async {
    // Un conducteur ne consulte que sa propre fiche.
    if (!session.peut(Permission.voirToutLaFlotte)) {
      final fiche = await maFiche();
      return [?fiche];
    }
    final lignes = await db.query(
      'conducteurs',
      where:
          'supprime_le IS NULL AND $horsGestion '
          '${actifsSeulement ? 'AND actif = 1' : ''}',
      orderBy: 'actif DESC, nom COLLATE NOCASE, prenom COLLATE NOCASE',
    );
    final cle = Normalisation.cle(recherche);
    return lignes
        .map(Conducteur.depuisLigne)
        .where(
          (c) =>
              Normalisation.cle('${c.nomComplet} ${c.nom} ${c.telephone} ${c.email}').contains(cle),
        )
        .toList();
  }

  Future<Conducteur?> parId(String id) async {
    final lignes = await db.query('conducteurs', where: 'id = ?', whereArgs: [id]);
    if (lignes.isEmpty) return null;
    final conducteur = Conducteur.depuisLigne(lignes.first);
    if (conducteur.userId != session.moi.id) session.exiger(Permission.voirToutLaFlotte);
    return conducteur;
  }

  /// Fiche liée au compte connecté.
  Future<Conducteur?> maFiche() async {
    final lignes = await db.query(
      'conducteurs',
      where: 'user_id = ? AND supprime_le IS NULL',
      whereArgs: [session.moi.id],
    );
    return lignes.isEmpty ? null : Conducteur.depuisLigne(lignes.first);
  }

  Future<void> enregistrer(Conducteur conducteur, {Uint8List? photo}) async {
    session.exiger(Permission.gererFlotte);
    if (conducteur.email.isNotEmpty) {
      final doublons = await db.query(
        'conducteurs',
        columns: ['id'],
        where: 'lower(email) = ? AND id <> ? AND supprime_le IS NULL',
        whereArgs: [conducteur.email.toLowerCase(), conducteur.id],
      );
      if (doublons.isNotEmpty) {
        throw const ErreurMetier('Un conducteur utilise déjà cette adresse email.');
      }
    }
    if (photo != null) await images.enregistrer(conducteur.photo!, photo);
    await transaction((t) async {
      await ecrire(t, 'conducteurs', conducteur.versLigne());
      if (photo != null) await Depot.programmerEnvoi(t, 'images', conducteur.photo!);
    });
  }

  /// Désactiver un conducteur clôt ses affectations en cours.
  Future<void> changerActif(Conducteur conducteur, {required bool actif}) async {
    session.exiger(Permission.gererFlotte);
    await transaction((t) async {
      await ecrire(t, 'conducteurs', {...conducteur.versLigne(), 'actif': actif ? 1 : 0});
      if (actif) return;
      final ouvertes = await t.query(
        'affectations',
        where: 'conducteur_id = ? AND date_fin IS NULL AND supprime_le IS NULL',
        whereArgs: [conducteur.id],
      );
      for (final affectation in ouvertes) {
        await ecrire(t, 'affectations', {
          ...affectation,
          'date_fin': DateTime.now().millisecondsSinceEpoch,
        });
      }
    });
  }
}
