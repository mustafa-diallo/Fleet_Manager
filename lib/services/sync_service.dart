import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../core/constants/app_constants.dart';
import '../core/utils/erreurs.dart';
import '../core/utils/identifiants.dart';
import '../database/base_locale.dart';
import '../models/enums.dart';
import '../models/historique_validation.dart';
import '../models/suivi.dart';
import '../models/utilisateur.dart';
import '../repositories/depot.dart';
import 'distant/source_distante.dart';
import 'droits.dart';
import 'reseau.dart';
import 'session.dart';
import 'stockage_images.dart';

/// Résumé affiché à l'utilisateur.
class EtatSync {
  const EtatSync({
    this.enCours = false,
    this.enLigne = true,
    this.enAttente = 0,
    this.enEchec = 0,
    this.derniere,
    this.erreur,
  });

  final bool enCours;
  final bool enLigne;
  final int enAttente;
  final int enEchec;
  final DateTime? derniere;
  final String? erreur;
}

/// Fait circuler les données entre SQLite et le serveur.
///
/// SQLite fait foi pour l'affichage. Une synchronisation envoie d'abord les
/// lignes de `file_sync`, puis reçoit ce que les autres appareils ont changé.
class SyncService extends ChangeNotifier {
  SyncService({
    required this.base,
    required this.session,
    required this.distant,
    required this.reseau,
    required this.images,
  });

  final BaseLocale base;
  final Session session;
  final SourceDistante distant;
  final Reseau reseau;
  final StockageImages images;

  /// Ordre d'envoi et de réception : une table vient après celles dont elle
  /// dépend, sinon les clés étrangères seraient refusées.
  static const List<String> _tables = [
    'users',
    'stations',
    'vehicules',
    'conducteurs',
    'affectations',
    'bons_carburant',
    'historique_validations',
  ];

  /// Tables où un conducteur ne reçoit que ses propres lignes.
  static const Set<String> _tablesPersonnelles = {
    'conducteurs',
    'affectations',
    'bons_carburant',
    'historique_validations',
  };

  EtatSync _etat = const EtatSync();
  EtatSync get etat => _etat;

  StreamSubscription<bool>? _abonnement;
  Timer? _minuterie;
  Future<void>? _enCours;
  bool _relancer = false;
  bool _silence = false;

  Database get _db => base.db;

  /// À appeler après la connexion : écoute le réseau et les écritures locales.
  Future<void> demarrer() async {
    await arreter();
    _publier(enLigne: await reseau.estConnecte());
    _abonnement = reseau.changements.listen((enLigne) {
      final retour = enLigne && !_etat.enLigne;
      _publier(enLigne: enLigne);
      if (retour) unawaited(synchroniser(forcer: true));
    });
    base.addListener(_apresEcriture);
    _minuterie = Timer.periodic(const Duration(minutes: 5), (_) => unawaited(synchroniser()));
    await _compter();
  }

  Future<void> arreter() async {
    base.removeListener(_apresEcriture);
    _minuterie?.cancel();
    await _abonnement?.cancel();
    _abonnement = null;
    await _enCours;
    _etat = const EtatSync();
  }

  void _apresEcriture() {
    if (!_silence) unawaited(synchroniser());
  }

  /// Lance une synchronisation. Si une autre est en cours, une seconde suivra
  /// pour prendre en compte les changements arrivés entre-temps.
  Future<void> synchroniser({bool forcer = false}) {
    final courante = _enCours;
    if (courante != null) {
      _relancer = true;
      return courante;
    }
    return _enCours = _executer(forcer: forcer).whenComplete(() {
      _enCours = null;
      if (_relancer) {
        _relancer = false;
        unawaited(synchroniser());
      }
    });
  }

  Future<void> _executer({required bool forcer}) async {
    if (!base.estOuverte || session.utilisateur == null) return;
    await _compter();
    if (!_etat.enLigne) return;

    _publier(enCours: true);
    var recu = false;
    String? erreur;
    try {
      await _envoyer(forcer: forcer);
      recu = await _recevoir();
      if (await _proposerStations()) await _envoyer(forcer: true);
      _etat = EtatSync(enLigne: _etat.enLigne, derniere: DateTime.now());
    } on Object catch (e) {
      erreur = e is EnvoiRefuse
          ? 'Le serveur a refusé la lecture des données. Vérifiez les règles Firestore.'
          : messageErreur(e);
    }
    if (!base.estOuverte) return;
    await _compter();
    _publier(enCours: false, erreur: erreur);
    if (recu) {
      // Prévient les écrans sans relancer aussitôt une synchronisation.
      _silence = true;
      base.signaler();
      _silence = false;
    }
  }

  // --- Envoi ----------------------------------------------------------------

  Future<void> _envoyer({required bool forcer}) async {
    final maintenant = DateTime.now().millisecondsSinceEpoch;
    final lignes = await _db.query(
      'file_sync',
      where: forcer ? null : 'prochain_essai <= ?',
      whereArgs: forcer ? null : [maintenant],
      orderBy: 'id',
    );
    int rang(Map<String, Object?> l) {
      final position = _tables.indexOf(l['entite']! as String);
      return position < 0 ? _tables.length : position;
    }

    final triees = [...lignes]..sort((a, b) => rang(a).compareTo(rang(b)));
    for (final envoi in triees) {
      try {
        if (envoi['entite'] == 'images') {
          await _envoyerImage(envoi);
        } else {
          await _envoyerLigne(envoi);
        }
      } on ErreurReseau {
        rethrow; // Inutile d'essayer les suivants sans connexion.
      } on EnvoiRefuse {
        await _noterEchec(envoi, 'Le serveur a refusé cette modification.');
      } on ErreurMetier catch (e) {
        await _noterEchec(envoi, e.message);
      }
    }
  }

  Future<void> _envoyerImage(Map<String, Object?> envoi) async {
    final nom = envoi['entite_id']! as String;
    final image = await images.lire(nom);
    if (image != null) {
      final bons = await _db.rawQuery(
        '''
        SELECT c.user_id FROM bons_carburant b
        JOIN conducteurs c ON c.id = b.conducteur_id WHERE b.chemin_image = ?''',
        [nom],
      );
      final uid = bons.isEmpty ? null : bons.first['user_id'] as String?;
      await distant.envoyerImage(nom, image, uidConducteur: uid);
    }
    await _db.delete('file_sync', where: 'id = ?', whereArgs: [envoi['id']]);
  }

  Future<void> _envoyerLigne(Map<String, Object?> envoi) async {
    final table = envoi['entite']! as String;
    final id = envoi['entite_id']! as String;
    final lignes = await _db.query(table, where: 'id = ?', whereArgs: [id]);
    if (lignes.isEmpty) {
      await _db.delete('file_sync', where: 'id = ?', whereArgs: [envoi['id']]);
      return;
    }
    final locale = lignes.first;
    final aEnvoyer = {...locale, 'conducteur_uid': await _proprietaire(table, locale)}
      ..remove('statut_sync')
      ..remove('version_distante');

    var resultat = await distant.envoyer(
      table,
      aEnvoyer,
      versionConnue: locale['version_distante']! as int,
    );
    if (resultat is EnvoiEnConflit) {
      if (_distantPrioritaire(table, locale, resultat.distant)) {
        await _accepterDistant(table, locale, resultat.distant);
        return;
      }
      resultat = await distant.envoyer(
        table,
        aEnvoyer,
        versionConnue: (resultat.distant['version']! as num).toInt(),
      );
    }
    switch (resultat) {
      case EnvoiAccepte(:final version):
        await _noterReussite(table, id, envoi, locale, version);
      case CleDejaReservee():
        throw ErreurMetier(
          table == 'vehicules'
              ? 'La plaque ${locale['immatriculation']} est déjà utilisée par un autre véhicule.'
              : 'Le numéro ${locale['numero_bon']} est déjà utilisé par un autre bon.',
        );
      case EnvoiEnConflit():
        throw const ErreurMetier('Modifié ailleurs au même moment. Nouvel essai prévu.');
    }
  }

  /// Compte du conducteur concerné, recopié dans le document : les règles
  /// Firestore s'en servent pour limiter la lecture.
  Future<String?> _proprietaire(String table, Map<String, Object?> ligne) async {
    String? conducteurId;
    switch (table) {
      case 'conducteurs':
        return ligne['user_id'] as String?;
      case 'affectations' || 'bons_carburant':
        conducteurId = ligne['conducteur_id'] as String?;
      case 'historique_validations':
        final bons = await _db.query(
          'bons_carburant',
          columns: ['conducteur_id'],
          where: 'id = ?',
          whereArgs: [ligne['bon_id']],
        );
        conducteurId = bons.isEmpty ? null : bons.first['conducteur_id'] as String?;
      default:
        return null;
    }
    final conducteurs = await _db.query(
      'conducteurs',
      columns: ['user_id'],
      where: 'id = ?',
      whereArgs: [conducteurId],
    );
    return conducteurs.isEmpty ? null : conducteurs.first['user_id'] as String?;
  }

  /// Une décision déjà prise l'emporte toujours. Sinon, la modification la
  /// plus récente gagne.
  static bool _distantPrioritaire(
    String table,
    Map<String, Object?> locale,
    Map<String, Object?> distante,
  ) {
    if (table == 'bons_carburant') {
      if (distante['statut'] == StatutBon.valide.code) return true;
      final rejet = distante['statut'] == StatutBon.rejete.code;
      if (rejet && locale['statut'] != StatutBon.valide.code) return true;
    }
    return (distante['modifie_le']! as num) >= (locale['modifie_le']! as num);
  }

  Future<void> _accepterDistant(
    String table,
    Map<String, Object?> locale,
    Map<String, Object?> distante,
  ) async {
    await _db.transaction((t) async {
      await t.delete(
        'file_sync',
        where: 'entite = ? AND entite_id = ?',
        whereArgs: [table, locale['id']],
      );
      await _ecrireRecue(t, table, distante);
      if (table != 'bons_carburant') return;
      // La saisie écartée reste visible dans l'historique du bon.
      final pertes = [
        for (final (champ, colonne) in const [
          ('N° du bon', 'numero_bon'),
          ('Quantité', 'litres'),
          ('Prix unitaire', 'prix_unitaire'),
          ('Montant', 'montant'),
          ('Kilométrage', 'kilometrage'),
        ])
          if (locale[colonne] != distante[colonne])
            Changement(champ, '${locale[colonne]}', '${distante[colonne]}'),
      ];
      final moi = session.moi;
      final trace = HistoriqueValidation(
        id: nouvelIdentifiant(),
        bonId: locale['id']! as String,
        auteurId: moi.id,
        auteurNom: moi.nomComplet,
        action: ActionHistorique.conflit,
        changements: pertes,
        dateAction: DateTime.now(),
        suivi: Suivi.nouveau(),
      );
      await t.insert('historique_validations', {...trace.versLigne(), 'version': 1});
      await Depot.programmerEnvoi(t, 'historique_validations', trace.id);
    });
  }

  Future<void> _noterReussite(
    String table,
    String id,
    Map<String, Object?> envoi,
    Map<String, Object?> envoyee,
    int version,
  ) async {
    await _db.transaction((t) async {
      final actuelles = await t.query(table, where: 'id = ?', whereArgs: [id]);
      final inchangee = actuelles.first['version'] == envoyee['version'];
      await t.update(
        table,
        {
          'version_distante': version,
          if (inchangee) 'version': version,
          if (inchangee) 'statut_sync': StatutSync.synchronise.code,
        },
        where: 'id = ?',
        whereArgs: [id],
      );
      // Modifiée pendant l'envoi : elle garde sa place dans la file.
      if (inchangee) {
        await t.delete('file_sync', where: 'id = ?', whereArgs: [envoi['id']]);
      }
    });
  }

  Future<void> _noterEchec(Map<String, Object?> envoi, String message) async {
    final tentatives = (envoi['tentatives']! as int) + 1;
    const delais = AppConstants.delaisReessai;
    final delai = delais[tentatives > delais.length ? delais.length - 1 : tentatives - 1];
    await _db.update(
      'file_sync',
      {
        'tentatives': tentatives,
        'derniere_erreur': message,
        'prochain_essai': DateTime.now().add(delai).millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [envoi['id']],
    );
    if (envoi['entite'] == 'images') return;
    await _db.update(
      envoi['entite']! as String,
      {'statut_sync': StatutSync.echec.code},
      where: 'id = ?',
      whereArgs: [envoi['entite_id']],
    );
  }

  // --- Réception ------------------------------------------------------------

  /// Renvoie vrai si une ligne locale a changé.
  Future<bool> _recevoir() async {
    var recu = await _recevoirMonProfil();
    final toutVoir = session.peut(Permission.voirToutLaFlotte);
    for (final table in _tables) {
      if (table == 'users' && !toutVoir) continue;
      final uid = !toutVoir && _tablesPersonnelles.contains(table) ? session.moi.id : null;
      recu = await _recevoirTable(table, uid) || recu;
    }
    return recu;
  }

  /// Le rôle peut avoir changé à distance : on l'applique avant tout le reste.
  Future<bool> _recevoirMonProfil() async {
    final moi = session.moi;
    final profil = await distant.lireUtilisateur(moi.id);
    if (profil == null) return false;
    final change = profil['role'] != moi.role.code || booleen(profil['actif']) != moi.actif;
    if (!change) return false;

    final eleve = Droits.peut(moi, Permission.voirToutLaFlotte);
    await _db.transaction((t) => _ecrireRecue(t, 'users', profil));
    final lignes = await _db.query('users', where: 'id = ?', whereArgs: [moi.id]);
    await _db.delete('parametres');
    session.ouvrir(Utilisateur.depuisLigne(lignes.first));
    if (eleve && !session.peut(Permission.voirToutLaFlotte)) {
      await base.viderDonnees(saufUtilisateur: moi.id);
    }
    return true;
  }

  Future<bool> _recevoirTable(String table, String? uid) async {
    final cle = 'repere_$table';
    final reperes = await _db.query('parametres', where: 'cle = ?', whereArgs: [cle]);
    final repere = reperes.isEmpty ? null : int.parse(reperes.first['valeur']! as String);
    final documents = await distant.recevoir(
      table,
      // Léger recouvrement, pour ne pas manquer une écriture simultanée.
      depuis: repere == null ? null : DateTime.fromMillisecondsSinceEpoch(repere - 5000),
      uidConducteur: uid,
    );
    if (documents.isEmpty) return false;

    return _db.transaction((t) async {
      var recu = false;
      var suivant = repere ?? 0;
      for (final document in documents) {
        final etat = await _appliquer(t, table, document);
        // Une ligne dont le véhicule ou la station manque encore sera
        // redemandée la prochaine fois : le repère n'avance plus.
        if (etat == _Reception.reportee) break;
        recu = recu || etat == _Reception.appliquee;
        final date = (document[champDateServeur] as num?)?.toInt() ?? 0;
        if (date > suivant) suivant = date;
      }
      await t.insert('parametres', {
        'cle': cle,
        'valeur': '$suivant',
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      return recu;
    });
  }

  Future<_Reception> _appliquer(Transaction t, String table, Map<String, Object?> document) async {
    final id = document['id']! as String;
    // Une modification locale en attente sera arbitrée lors de son envoi.
    final enAttente = await t.query(
      'file_sync',
      columns: ['id'],
      where: 'entite = ? AND entite_id = ?',
      whereArgs: [table, id],
    );
    if (enAttente.isNotEmpty) return _Reception.ignoree;

    final locales = await t.query(
      table,
      columns: ['version_distante'],
      where: 'id = ?',
      whereArgs: [id],
    );
    final version = (document['version']! as num).toInt();
    if (locales.isNotEmpty && (locales.first['version_distante']! as int) >= version) {
      return _Reception.ignoree;
    }
    if (table == 'historique_validations') await _completerAuteur(t, document);
    if (!await _referencesPresentes(t, table, document)) return _Reception.reportee;
    await _ecrireRecue(t, table, document);
    return _Reception.appliquee;
  }

  static const Map<String, List<(String, String)>> _references = {
    'conducteurs': [('user_id', 'users')],
    'affectations': [('vehicule_id', 'vehicules'), ('conducteur_id', 'conducteurs')],
    'bons_carburant': [
      ('vehicule_id', 'vehicules'),
      ('conducteur_id', 'conducteurs'),
      ('station_id', 'stations'),
    ],
    'historique_validations': [('bon_id', 'bons_carburant')],
  };

  static Future<bool> _referencesPresentes(
    Transaction t,
    String table,
    Map<String, Object?> document,
  ) async {
    for (final (colonne, cible) in _references[table] ?? const <(String, String)>[]) {
      final id = document[colonne];
      if (id == null) continue;
      final lignes = await t.query(cible, columns: ['id'], where: 'id = ?', whereArgs: [id]);
      if (lignes.isEmpty) return false;
    }
    return true;
  }

  /// Un conducteur ne reçoit pas le profil du gestionnaire qui a décidé : on
  /// n'enregistre que son nom, pour respecter la clé étrangère.
  static Future<void> _completerAuteur(Transaction t, Map<String, Object?> trace) async {
    final date = trace['date_action'];
    await t.insert('users', {
      'id': trace['auteur_id'],
      'uid_distant': trace['auteur_id'],
      'nom': trace['auteur_nom'],
      'prenom': '',
      'email': '',
      'role': RoleUtilisateur.conducteur.code,
      'cree_le': date,
      'modifie_le': date,
      'statut_sync': StatutSync.synchronise.code,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  /// Colonnes de chaque table, pour ignorer les champs propres au serveur.
  static final Map<String, List<String>> _colonnes = {};

  static Future<void> _ecrireRecue(
    Transaction t,
    String table,
    Map<String, Object?> document,
  ) async {
    final colonnes = _colonnes[table] ??= [
      for (final c in await t.rawQuery('PRAGMA table_info($table)')) c['name']! as String,
    ];
    final version = (document['version']! as num).toInt();
    final ligne = {
      for (final colonne in colonnes)
        if (document.containsKey(colonne)) colonne: document[colonne],
      'version': version,
      'version_distante': version,
      'statut_sync': StatutSync.synchronise.code,
    };
    final modifiees = await t.update(table, ligne, where: 'id = ?', whereArgs: [document['id']]);
    if (modifiees == 0) await t.insert(table, ligne);
  }

  /// Au tout premier démarrage du projet, un gestionnaire publie les stations
  /// préchargées pour que tous les appareils les partagent.
  Future<bool> _proposerStations() async {
    if (!session.peut(Permission.gererFlotte)) return false;
    final locales = await _db.query('stations', columns: ['id'], where: 'version_distante = 0');
    for (final station in locales) {
      await Depot.programmerEnvoi(_db, 'stations', station['id']! as String);
    }
    return locales.isNotEmpty;
  }

  // --- Images et état -------------------------------------------------------

  /// Photo locale, ou téléchargée puis conservée si elle vient d'ailleurs.
  Future<Uint8List?> image(String nom) async {
    final locale = await images.lire(nom);
    if (locale != null) return locale;
    if (!_etat.enLigne) return null;
    try {
      final distante = await distant.recevoirImage(nom);
      if (distante != null) {
        await images.enregistrer(nom, distante);
      }
      return distante;
    } on Exception {
      return null;
    }
  }

  /// Envois qui n'ont pas abouti, avec leur cause.
  Future<List<Map<String, Object?>>> echecs() =>
      _db.query('file_sync', where: 'tentatives > 0', orderBy: 'id');

  Future<void> _compter() async {
    final lignes = await _db.rawQuery(
      'SELECT COUNT(*) AS total, COALESCE(SUM(tentatives > 0), 0) AS echecs FROM file_sync',
    );
    final echecs = (lignes.first['echecs']! as num).toInt();
    _publier(
      enAttente: (lignes.first['total']! as num).toInt() - echecs,
      enEchec: echecs,
      erreur: _etat.erreur,
    );
  }

  void _publier({bool? enCours, bool? enLigne, int? enAttente, int? enEchec, String? erreur}) {
    _etat = EtatSync(
      enCours: enCours ?? _etat.enCours,
      enLigne: enLigne ?? _etat.enLigne,
      enAttente: enAttente ?? _etat.enAttente,
      enEchec: enEchec ?? _etat.enEchec,
      derniere: _etat.derniere,
      erreur: erreur,
    );
    notifyListeners();
  }
}

enum _Reception { appliquee, ignoree, reportee }
