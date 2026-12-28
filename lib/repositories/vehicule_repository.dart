import 'dart:typed_data';

import '../core/utils/erreurs.dart';
import '../core/utils/normalisation.dart';
import '../models/enums.dart';
import '../models/vehicule.dart';
import '../services/droits.dart';
import '../services/stockage_images.dart';
import 'depot.dart';

class VehiculeRepository extends Depot {
  VehiculeRepository(super.base, super.session, this.images);

  final StockageImages images;

  Future<List<Vehicule>> lister({
    String recherche = '',
    TypeVehicule? type,
    EtatVehicule? etat,
    bool archives = false,
  }) async {
    final conditions = ['supprime_le IS NULL', 'archive = ?'];
    final valeurs = <Object?>[archives ? 1 : 0];
    if (type != null) {
      conditions.add('type = ?');
      valeurs.add(type.code);
    }
    if (etat != null) {
      conditions.add('etat = ?');
      valeurs.add(etat.code);
    }
    final lignes = await db.query(
      'vehicules',
      where: conditions.join(' AND '),
      whereArgs: valeurs,
      orderBy: 'marque COLLATE NOCASE, modele COLLATE NOCASE',
    );
    final cle = Normalisation.cle(recherche);
    final identifiant = Normalisation.identifiant(recherche);
    return lignes.map(Vehicule.depuisLigne).where((v) {
      if (cle.isEmpty) return true;
      return Normalisation.cle(v.libelle).contains(cle) ||
          (identifiant.isNotEmpty &&
              Normalisation.identifiant(v.immatriculation).contains(identifiant));
    }).toList();
  }

  Future<Vehicule?> parId(String id) async {
    final lignes = await db.query('vehicules', where: 'id = ?', whereArgs: [id]);
    return lignes.isEmpty ? null : Vehicule.depuisLigne(lignes.first);
  }

  /// Véhicules actuellement confiés à un conducteur.
  Future<List<Vehicule>> affectesA(String conducteurId) async {
    final lignes = await db.rawQuery(
      '''
      SELECT v.* FROM vehicules v
      JOIN affectations a ON a.vehicule_id = v.id
      WHERE a.conducteur_id = ? AND a.date_fin IS NULL
        AND a.supprime_le IS NULL AND v.supprime_le IS NULL AND v.archive = 0
      ORDER BY v.marque COLLATE NOCASE''',
      [conducteurId],
    );
    return lignes.map(Vehicule.depuisLigne).toList();
  }

  Future<void> enregistrer(Vehicule vehicule, {Uint8List? photo}) async {
    session.exiger(Permission.gererFlotte);
    final doublons = await db.query(
      'vehicules',
      columns: ['id'],
      where: 'immatriculation_norm = ? AND id <> ? AND supprime_le IS NULL',
      whereArgs: [Normalisation.identifiant(vehicule.immatriculation), vehicule.id],
    );
    if (doublons.isNotEmpty) {
      throw ErreurMetier(
        "L'immatriculation ${vehicule.immatriculation} existe déjà dans la flotte.",
      );
    }
    if (photo != null) await images.enregistrer(vehicule.photo!, photo);
    await transaction((t) async {
      await ecrire(t, 'vehicules', vehicule.versLigne());
      if (photo != null) await Depot.programmerEnvoi(t, 'images', vehicule.photo!);
    });
  }

  Future<void> changerEtat(Vehicule vehicule, EtatVehicule etat) async {
    session.exiger(Permission.gererFlotte);
    await transaction((t) => ecrire(t, 'vehicules', vehicule.copie(etat: etat).versLigne()));
  }

  /// Archiver retire le véhicule des listes et clôt son affectation, mais
  /// conserve ses bons et ses statistiques.
  Future<void> archiver(Vehicule vehicule, {required bool archive}) async {
    session.exiger(Permission.gererFlotte);
    await transaction((t) async {
      await ecrire(t, 'vehicules', vehicule.copie(archive: archive).versLigne());
      if (!archive) return;
      final ouvertes = await t.query(
        'affectations',
        where: 'vehicule_id = ? AND date_fin IS NULL AND supprime_le IS NULL',
        whereArgs: [vehicule.id],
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
