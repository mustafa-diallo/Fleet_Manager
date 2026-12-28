import 'dart:typed_data';

import 'package:sqflite/sqflite.dart';

import '../core/utils/erreurs.dart';
import '../core/utils/formats.dart';
import '../core/utils/identifiants.dart';
import '../core/utils/normalisation.dart';
import '../models/bon_carburant.dart';
import '../models/conducteur.dart';
import '../models/enums.dart';
import '../models/historique_validation.dart';
import '../models/suivi.dart';
import '../models/vehicule.dart';
import '../services/controles_bon.dart';
import '../services/droits.dart';
import '../services/stockage_images.dart';
import 'depot.dart';
import 'filtre_bons.dart';

/// Le bon enfreint une règle bloquante ; [anomalies] les détaille.
class BonRefuse extends ErreurMetier {
  BonRefuse(this.anomalies) : super(anomalies.first.message);

  final List<AnomalieBon> anomalies;
}

class BonRepository extends Depot {
  BonRepository(super.base, super.session, this.images);

  final StockageImages images;

  static const String _selection = '''
    SELECT b.*, v.immatriculation AS v_immatriculation, v.marque AS v_marque,
           v.modele AS v_modele, c.nom AS c_nom, c.prenom AS c_prenom,
           s.nom AS s_nom, s.ville AS s_ville
    FROM bons_carburant b
    JOIN vehicules v ON v.id = b.vehicule_id
    JOIN conducteurs c ON c.id = b.conducteur_id
    JOIN stations s ON s.id = b.station_id''';

  Future<List<BonDetaille>> lister([FiltreBons filtre = const FiltreBons()]) async {
    final conditions = ['b.supprime_le IS NULL'];
    final valeurs = <Object?>[];
    void ajouter(String condition, Object? valeur) {
      if (valeur == null) return;
      conditions.add(condition);
      valeurs.add(valeur);
    }

    // Un conducteur ne voit que ses propres bons, quel que soit le filtre.
    if (!session.peut(Permission.voirToutLaFlotte)) {
      ajouter('c.user_id = ?', session.moi.id);
    }
    ajouter('b.vehicule_id = ?', filtre.vehiculeId);
    ajouter('b.conducteur_id = ?', filtre.conducteurId);
    ajouter('b.station_id = ?', filtre.stationId);
    ajouter('b.statut = ?', filtre.statut?.code);
    ajouter('b.type_carburant = ?', filtre.carburant?.code);
    ajouter('b.date_heure >= ?', filtre.debut?.millisecondsSinceEpoch);
    if (filtre.fin case final fin?) {
      final lendemain = DateTime(fin.year, fin.month, fin.day + 1);
      ajouter('b.date_heure < ?', lendemain.millisecondsSinceEpoch);
    }

    final lignes = await db.rawQuery(
      '$_selection WHERE ${conditions.join(' AND ')} '
      'ORDER BY b.date_heure DESC, b.cree_le DESC'
      '${filtre.limite == null ? '' : ' LIMIT ${filtre.limite}'}',
      valeurs,
    );
    final bons = lignes.map(BonDetaille.depuisLigne);
    final cle = Normalisation.cle(filtre.recherche);
    if (cle.isEmpty) return bons.toList();
    final identifiant = Normalisation.identifiant(filtre.recherche);
    return bons.where((b) {
      return Normalisation.cle(b.conducteur).contains(cle) ||
          (identifiant.isNotEmpty &&
              (Normalisation.identifiant(b.bon.numeroBon).contains(identifiant) ||
                  Normalisation.identifiant(b.immatriculation).contains(identifiant)));
    }).toList();
  }

  Future<BonDetaille?> parId(String id) async {
    final lignes = await db.rawQuery('$_selection WHERE b.id = ? AND b.supprime_le IS NULL', [id]);
    if (lignes.isEmpty) return null;
    final detail = BonDetaille.depuisLigne(lignes.first);
    await _exigerAcces(detail.bon);
    return detail;
  }

  Future<List<HistoriqueValidation>> historique(String bonId) async {
    final bon = await parId(bonId);
    if (bon == null) return [];
    final lignes = await db.query(
      'historique_validations',
      where: 'bon_id = ?',
      whereArgs: [bonId],
      orderBy: 'date_action DESC',
    );
    return lignes.map(HistoriqueValidation.depuisLigne).toList();
  }

  /// Applique toutes les règles métier et renvoie les anomalies trouvées.
  Future<List<AnomalieBon>> controler(BonCarburant bon) async {
    return ControlesBon.verifier(bon, await _contexte(bon));
  }

  /// Crée ou modifie un bon. Sans [soumettre], il reste au statut « Créé »,
  /// même si une règle bloquante n'est pas respectée.
  Future<void> enregistrer(BonCarburant bon, {required bool soumettre, Uint8List? image}) async {
    session.exiger(Permission.saisirBon);
    final ancienne = await _ligne(bon.id);
    final ancien = ancienne == null ? null : BonCarburant.depuisLigne(ancienne);
    if (ancien != null) {
      await _exigerAcces(ancien);
      if (!ancien.modifiable) throw const ErreurMetier('Un bon validé est verrouillé.');
    }
    await _exigerAcces(bon);

    final contexte = await _contexte(bon);
    final bloquantes = ControlesBon.verifier(bon, contexte).where((a) => a.bloquante);
    if (contexte.memeNumero != null || (soumettre && bloquantes.isNotEmpty)) {
      throw BonRefuse(bloquantes.toList());
    }

    var aEcrire = bon.copie(
      statut: soumettre ? StatutBon.enAttente : StatutBon.cree,
      demo: contexte.vehicule?.demo ?? false,
    );
    if (image != null) {
      final nom = nouveauNomImage('ticket', bon.id);
      await images.enregistrer(nom, image);
      aEcrire = aEcrire.copie(cheminImage: nom);
    }

    // Comparaison faite avant la transaction : elle lit d'autres tables.
    final changements = ancien == null ? <Changement>[] : await _comparer(ancien, aEcrire);
    await transaction((t) async {
      await ecrire(t, 'bons_carburant', {
        ...aEcrire.versLigne(),
        // Une correction efface la décision précédente ; l'historique la garde.
        'commentaire_decision': null,
        'decide_par_nom': null,
        'decide_le': null,
      });
      if (image != null) await Depot.programmerEnvoi(t, 'images', aEcrire.cheminImage!);
      if (ancien == null) await _tracer(t, bon.id, ActionHistorique.creation);
      if (changements.isNotEmpty) {
        await _tracer(t, bon.id, ActionHistorique.modification, changements: changements);
      }
      if (soumettre && ancien?.statut != StatutBon.enAttente) {
        await _tracer(t, bon.id, ActionHistorique.soumission);
      }
    });
  }

  Future<void> supprimer(BonCarburant bon) async {
    await _exigerAcces(bon);
    final actuel = await _exiger(bon.id);
    if (!actuel.modifiable) {
      throw const ErreurMetier('Un bon validé ne peut pas être supprimé.');
    }
    await transaction((t) async {
      await _tracer(t, bon.id, ActionHistorique.suppression);
      await marquerSupprimee(t, 'bons_carburant', bon.id);
    });
  }

  /// Valide un bon et reporte son kilométrage sur le véhicule.
  Future<void> valider(String id, {String commentaire = ''}) async {
    final bon = await _exigerDecision(id);
    final bloquantes = (await controler(bon)).where((a) => a.bloquante).toList();
    if (bloquantes.isNotEmpty) throw BonRefuse(bloquantes);

    await transaction((t) async {
      await _decider(t, bon, StatutBon.valide, commentaire);
      await _tracer(t, id, ActionHistorique.validation, commentaire: commentaire);
      final vehicule = Vehicule.depuisLigne(
        (await t.query('vehicules', where: 'id = ?', whereArgs: [bon.vehiculeId])).first,
      );
      if (bon.kilometrage > vehicule.kilometrage) {
        final releve = vehicule.copie(kilometrage: bon.kilometrage, kilometrageLe: bon.dateHeure);
        await ecrire(t, 'vehicules', releve.versLigne());
      }
    });
  }

  Future<void> rejeter(String id, {required String commentaire}) async {
    if (commentaire.trim().isEmpty) {
      throw const ErreurMetier('Expliquez la raison du rejet au conducteur.');
    }
    final bon = await _exigerDecision(id);
    await transaction((t) async {
      await _decider(t, bon, StatutBon.rejete, commentaire);
      await _tracer(t, id, ActionHistorique.rejet, commentaire: commentaire);
    });
  }

  // --- Détails internes -----------------------------------------------------

  Future<void> _decider(Transaction t, BonCarburant bon, StatutBon statut, String commentaire) {
    return ecrire(t, 'bons_carburant', {
      ...bon.versLigne(),
      'statut': statut.code,
      'commentaire_decision': commentaire.trim().isEmpty ? null : commentaire.trim(),
      'decide_par_nom': session.moi.nomComplet,
      'decide_le': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<BonCarburant> _exigerDecision(String id) async {
    session.exiger(Permission.deciderBon);
    final bon = await _exiger(id);
    if (bon.statut != StatutBon.enAttente) {
      throw ErreurMetier('Ce bon est déjà au statut « ${bon.statut.libelle} ».');
    }
    // Séparation des tâches : personne ne valide ses propres dépenses.
    if (bon.auteurId == session.moi.id) {
      throw const AccesRefuse('Vous avez saisi ce bon : un autre gestionnaire doit le valider.');
    }
    return bon;
  }

  Future<Map<String, Object?>?> _ligne(String id) async {
    final lignes = await db.query('bons_carburant', where: 'id = ?', whereArgs: [id]);
    return lignes.isEmpty ? null : lignes.first;
  }

  Future<BonCarburant> _exiger(String id) async {
    final ligne = await _ligne(id);
    if (ligne == null || ligne['supprime_le'] != null) {
      throw const ErreurMetier("Ce bon n'existe plus.");
    }
    return BonCarburant.depuisLigne(ligne);
  }

  /// Un conducteur n'agit que sur les bons rattachés à sa propre fiche.
  Future<void> _exigerAcces(BonCarburant bon) async {
    if (session.peut(Permission.voirToutLaFlotte)) return;
    final conducteur = await _conducteur(bon.conducteurId);
    if (conducteur?.userId != session.moi.id) throw const AccesRefuse();
  }

  Future<Conducteur?> _conducteur(String id) async {
    final lignes = await db.query('conducteurs', where: 'id = ?', whereArgs: [id]);
    return lignes.isEmpty ? null : Conducteur.depuisLigne(lignes.first);
  }

  Future<ContexteControle> _contexte(BonCarburant bon) async {
    final date = bon.dateHeure.millisecondsSinceEpoch;
    final jour = DateTime(bon.dateHeure.year, bon.dateHeure.month, bon.dateHeure.day);
    final lendemain = DateTime(jour.year, jour.month, jour.day + 1);

    Future<BonCarburant?> premier(String condition, List<Object?> valeurs, [String? ordre]) async {
      final lignes = await db.query(
        'bons_carburant',
        where: 'supprime_le IS NULL AND id <> ? AND $condition',
        whereArgs: [bon.id, ...valeurs],
        orderBy: ordre,
        limit: 1,
      );
      return lignes.isEmpty ? null : BonCarburant.depuisLigne(lignes.first);
    }

    const comptabilise = "statut IN ('en_attente', 'valide')";
    final vehicules = await db.query('vehicules', where: 'id = ?', whereArgs: [bon.vehiculeId]);
    final affectations = await db.query(
      'affectations',
      columns: ['id'],
      where:
          'vehicule_id = ? AND conducteur_id = ? AND supprime_le IS NULL '
          'AND date_debut <= ? AND (date_fin IS NULL OR date_fin >= ?)',
      whereArgs: [bon.vehiculeId, bon.conducteurId, date, date],
    );

    return ContexteControle(
      vehicule: vehicules.isEmpty ? null : Vehicule.depuisLigne(vehicules.first),
      conducteur: await _conducteur(bon.conducteurId),
      maintenant: DateTime.now(),
      conducteurAffecte: affectations.isNotEmpty,
      precedent: await premier('$comptabilise AND vehicule_id = ? AND date_heure < ?', [
        bon.vehiculeId,
        date,
      ], 'date_heure DESC'),
      suivant: await premier('$comptabilise AND vehicule_id = ? AND date_heure > ?', [
        bon.vehiculeId,
        date,
      ], 'date_heure ASC'),
      memeNumero: await premier('numero_norm = ?', [Normalisation.identifiant(bon.numeroBon)]),
      memesDonnees: await premier(
        'vehicule_id = ? AND date_heure = ? AND montant = ? AND abs(litres - ?) < 0.005',
        [bon.vehiculeId, date, bon.montant, bon.litres],
      ),
      doublonProbable: await premier(
        'vehicule_id = ? AND montant = ? AND date_heure >= ? AND date_heure < ?',
        [
          bon.vehiculeId,
          bon.montant,
          jour.millisecondsSinceEpoch,
          lendemain.millisecondsSinceEpoch,
        ],
      ),
    );
  }

  Future<void> _tracer(
    Transaction t,
    String bonId,
    ActionHistorique action, {
    String? commentaire,
    List<Changement> changements = const [],
  }) {
    final trace = HistoriqueValidation(
      id: nouvelIdentifiant(),
      bonId: bonId,
      auteurId: session.moi.id,
      auteurNom: session.moi.nomComplet,
      action: action,
      commentaire: (commentaire ?? '').trim().isEmpty ? null : commentaire!.trim(),
      changements: changements,
      dateAction: DateTime.now(),
      suivi: Suivi.nouveau(),
    );
    return ecrire(t, 'historique_validations', trace.versLigne());
  }

  Future<List<Changement>> _comparer(BonCarburant a, BonCarburant b) async {
    Future<String> nom(String table, String colonnes, String id) async {
      final lignes = await db.rawQuery('SELECT $colonnes AS nom FROM $table WHERE id = ?', [id]);
      return lignes.isEmpty ? id : lignes.first['nom']! as String;
    }

    final changements = <Changement>[];
    void comparer(String champ, String avant, String apres) {
      if (avant != apres) changements.add(Changement(champ, avant, apres));
    }

    comparer('N° du bon', a.numeroBon, b.numeroBon);
    comparer('Date', Formats.dateHeure(a.dateHeure), Formats.dateHeure(b.dateHeure));
    comparer('Carburant', a.typeCarburant.libelle, b.typeCarburant.libelle);
    comparer('Quantité', Formats.litres(a.litres), Formats.litres(b.litres));
    comparer('Prix unitaire', Formats.fcfa(a.prixUnitaire), Formats.fcfa(b.prixUnitaire));
    comparer('Montant', Formats.fcfa(a.montant), Formats.fcfa(b.montant));
    comparer('Kilométrage', Formats.kilometres(a.kilometrage), Formats.kilometres(b.kilometrage));
    if (a.vehiculeId != b.vehiculeId) {
      comparer(
        'Véhicule',
        await nom('vehicules', 'immatriculation', a.vehiculeId),
        await nom('vehicules', 'immatriculation', b.vehiculeId),
      );
    }
    if (a.conducteurId != b.conducteurId) {
      comparer(
        'Conducteur',
        await nom('conducteurs', "prenom || ' ' || nom", a.conducteurId),
        await nom('conducteurs', "prenom || ' ' || nom", b.conducteurId),
      );
    }
    if (a.stationId != b.stationId) {
      comparer(
        'Station',
        await nom('stations', 'nom', a.stationId),
        await nom('stations', 'nom', b.stationId),
      );
    }
    return changements;
  }
}
