import '../core/utils/erreurs.dart';
import '../core/utils/identifiants.dart';
import '../models/affectation.dart';
import '../models/conducteur.dart';
import '../models/suivi.dart';
import '../models/vehicule.dart';
import '../services/droits.dart';
import 'depot.dart';

/// Affectations des conducteurs aux véhicules. Rien n'est jamais effacé :
/// changer de conducteur clôt l'ancienne période et en ouvre une nouvelle.
class AffectationRepository extends Depot {
  AffectationRepository(super.base, super.session);

  Future<List<AffectationDetaillee>> lister({String? vehiculeId, String? conducteurId}) async {
    final conditions = ['a.supprime_le IS NULL'];
    final valeurs = <Object?>[];
    if (vehiculeId != null) {
      conditions.add('a.vehicule_id = ?');
      valeurs.add(vehiculeId);
    }
    if (conducteurId != null) {
      conditions.add('a.conducteur_id = ?');
      valeurs.add(conducteurId);
    }
    if (!session.peut(Permission.voirToutLaFlotte)) {
      conditions.add('c.user_id = ?');
      valeurs.add(session.moi.id);
    }
    final lignes = await db.rawQuery('''
      SELECT a.*, v.immatriculation AS v_immatriculation, v.marque AS v_marque,
             v.modele AS v_modele, c.nom AS c_nom, c.prenom AS c_prenom
      FROM affectations a
      JOIN vehicules v ON v.id = a.vehicule_id
      JOIN conducteurs c ON c.id = a.conducteur_id
      WHERE ${conditions.join(' AND ')}
      ORDER BY a.date_fin IS NOT NULL, a.date_debut DESC''', valeurs);
    return [
      for (final l in lignes)
        AffectationDetaillee(
          affectation: Affectation.depuisLigne(l),
          immatriculation: l['v_immatriculation']! as String,
          vehicule: '${l['v_marque']} ${l['v_modele']}',
          conducteur: '${l['c_prenom']} ${l['c_nom']}',
        ),
    ];
  }

  Future<void> affecter({
    required Vehicule vehicule,
    required Conducteur conducteur,
    required DateTime debut,
  }) async {
    session.exiger(Permission.gererFlotte);
    if (vehicule.archive) throw const ErreurMetier('Ce véhicule est archivé.');
    if (!conducteur.actif) throw const ErreurMetier('Ce conducteur est inactif.');

    await transaction((t) async {
      final ouvertes = await t.query(
        'affectations',
        where: 'vehicule_id = ? AND date_fin IS NULL AND supprime_le IS NULL',
        whereArgs: [vehicule.id],
      );
      for (final ligne in ouvertes) {
        final ancienne = Affectation.depuisLigne(ligne);
        if (ancienne.conducteurId == conducteur.id) {
          throw ErreurMetier('${conducteur.nomComplet} est déjà affecté à ce véhicule.');
        }
        if (debut.isBefore(ancienne.dateDebut)) {
          throw const ErreurMetier("La date de début précède celle de l'affectation en cours.");
        }
        await ecrire(t, 'affectations', {...ligne, 'date_fin': debut.millisecondsSinceEpoch});
      }
      final nouvelle = Affectation(
        id: nouvelIdentifiant(),
        vehiculeId: vehicule.id,
        conducteurId: conducteur.id,
        dateDebut: debut,
        demo: vehicule.demo,
        suivi: Suivi.nouveau(),
      );
      await ecrire(t, 'affectations', nouvelle.versLigne());
    });
  }

  Future<void> terminer(Affectation affectation) async {
    session.exiger(Permission.gererFlotte);
    await transaction(
      (t) => ecrire(t, 'affectations', {
        ...affectation.versLigne(),
        'date_fin': DateTime.now().millisecondsSinceEpoch,
      }),
    );
  }
}
