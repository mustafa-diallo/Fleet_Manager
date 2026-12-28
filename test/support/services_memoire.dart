import 'dart:async';
import 'dart:typed_data';

import 'package:fleet_manager/core/utils/erreurs.dart';
import 'package:fleet_manager/database/base_locale.dart';
import 'package:fleet_manager/services/app_services.dart';
import 'package:fleet_manager/services/auth_service.dart';
import 'package:fleet_manager/services/distant/source_distante.dart';
import 'package:fleet_manager/services/ocr/ocr_service.dart';
import 'package:fleet_manager/services/ocr/ticket_lu.dart';
import 'package:fleet_manager/services/reseau.dart';
import 'package:fleet_manager/services/selecteur_image.dart';
import 'package:fleet_manager/services/stockage_images.dart';
import 'package:sqflite/sqflite.dart';

/// Serveur en mémoire, partagé par plusieurs « téléphones » dans un même test.
/// Il reproduit les versions, la réservation des clés uniques et les coupures.
class ServeurMemoire {
  final Map<String, Map<String, Map<String, Object?>>> collections = {};
  final Map<String, String> cles = {};
  final Map<String, Uint8List> images = {};
  final Map<String, (String uid, String motDePasse)> comptes = {};
  int _horloge = DateTime(2026, 12, 20).millisecondsSinceEpoch;

  int instant() => _horloge += 1000;

  Map<String, Map<String, Object?>> collection(String nom) =>
      collections.putIfAbsent(nom, () => {});

  void definirRole(String uid, String role) {
    final profil = collection('users')[uid]!;
    profil['role'] = role;
    profil['version'] = (profil['version']! as int) + 1;
    profil[champDateServeur] = instant();
  }
}

class ReseauMemoire implements Reseau {
  final StreamController<bool> _flux = StreamController.broadcast();
  bool _connecte = true;

  bool get connecte => _connecte;

  void basculer({required bool connecte}) {
    _connecte = connecte;
    _flux.add(connecte);
  }

  @override
  Future<bool> estConnecte() async => _connecte;

  @override
  Stream<bool> get changements => _flux.stream;
}

class AuthMemoire implements ServiceAuth {
  AuthMemoire(this.serveur, this.reseau);

  final ServeurMemoire serveur;
  final ReseauMemoire reseau;
  String? _uid;

  void _exigerReseau() {
    if (!reseau.connecte) throw const ErreurReseau();
  }

  @override
  Future<String?> uidMemorise() async => _uid;

  @override
  Future<String> connecter(String email, String motDePasse) async {
    _exigerReseau();
    final compte = serveur.comptes[email.trim().toLowerCase()];
    if (compte == null || compte.$2 != motDePasse) {
      throw ErreurMetier(messageAuth('invalid-credential'));
    }
    return _uid = compte.$1;
  }

  @override
  Future<String> inscrire(DemandeInscription demande) async {
    _exigerReseau();
    final email = demande.email.trim().toLowerCase();
    if (serveur.comptes.containsKey(email)) {
      throw ErreurMetier(messageAuth('email-already-in-use'));
    }
    final uid = 'uid-${email.split('@').first}';
    serveur.comptes[email] = (uid, demande.motDePasse);
    lignesInscription(uid, demande).forEach((table, ligne) {
      serveur.collection(table)[uid] = {...ligne, champDateServeur: serveur.instant()};
    });
    return _uid = uid;
  }

  @override
  Future<void> reinitialiserMotDePasse(String email) async => _exigerReseau();

  @override
  Future<void> deconnecter() async => _uid = null;
}

class SourceMemoire implements SourceDistante {
  SourceMemoire(this.serveur, this.reseau);

  final ServeurMemoire serveur;
  final ReseauMemoire reseau;

  /// Nombre d'envois acceptés dont la réponse s'est perdue en route.
  int reponsesPerdues = 0;

  void _exigerReseau() {
    if (!reseau.connecte) throw const ErreurReseau();
  }

  @override
  Future<ResultatEnvoi> envoyer(
    String table,
    Map<String, Object?> ligne, {
    required int versionConnue,
  }) async {
    _exigerReseau();
    final documents = serveur.collection(table);
    final id = ligne['id']! as String;
    final distant = documents[id];
    final version = (distant?['version'] as int?) ?? 0;
    if (distant != null && version > versionConnue) return EnvoiEnConflit({...distant});

    final ancienne = cleUnique(table, distant);
    final cle = cleUnique(table, ligne);
    if (cle != null && (serveur.cles[cle] ?? id) != id) return const CleDejaReservee();
    if (ancienne != null && ancienne != cle) serveur.cles.remove(ancienne);
    if (cle != null) serveur.cles[cle] = id;
    documents[id] = {...ligne, 'version': version + 1, champDateServeur: serveur.instant()};
    if (reponsesPerdues > 0) {
      reponsesPerdues--;
      throw const ErreurReseau();
    }
    return EnvoiAccepte(version + 1);
  }

  @override
  Future<List<Map<String, Object?>>> recevoir(
    String table, {
    DateTime? depuis,
    String? uidConducteur,
  }) async {
    _exigerReseau();
    final minimum = depuis?.millisecondsSinceEpoch ?? 0;
    return [
      for (final d in serveur.collection(table).values)
        if ((d[champDateServeur]! as int) >= minimum &&
            (uidConducteur == null || d['conducteur_uid'] == uidConducteur))
          {...d},
    ]..sort((a, b) => (a[champDateServeur]! as int).compareTo(b[champDateServeur]! as int));
  }

  @override
  Future<Map<String, Object?>?> lireUtilisateur(String uid) async {
    _exigerReseau();
    final profil = serveur.collection('users')[uid];
    return profil == null ? null : {...profil};
  }

  @override
  Future<void> envoyerImage(String nom, Uint8List image, {required String? uidConducteur}) async {
    _exigerReseau();
    serveur.images[nom] = image;
  }

  @override
  Future<Uint8List?> recevoirImage(String nom) async {
    _exigerReseau();
    return serveur.images[nom];
  }
}

class ImagesMemoire implements StockageImages {
  final Map<String, Uint8List> fichiers = {};

  @override
  Future<void> enregistrer(String nom, Uint8List image) async => fichiers[nom] = image;

  @override
  Future<Uint8List?> lire(String nom) async => fichiers[nom];
}

class SelecteurMemoire implements SelecteurImage {
  Uint8List? prochaine;

  @override
  Future<Uint8List?> choisir(OrigineImage origine) async => prochaine;

  @override
  Future<Uint8List?> recuperer() async => null;
}

class OcrMemoire implements ServiceOcr {
  TicketLu? prochain;

  @override
  Future<TicketLu> lire(Uint8List image) async => prochain!;
}

/// Un téléphone complet : sa base SQLite, sa session et sa connexion.
class Telephone {
  Telephone(this.serveur, DatabaseFactory fabrique, {String? dossier})
    : reseau = ReseauMemoire(),
      base = BaseLocale(fabrique: fabrique, dossier: dossier ?? inMemoryDatabasePath) {
    distant = SourceMemoire(serveur, reseau);
    services = AppServices(
      auth: AuthMemoire(serveur, reseau),
      distant: distant,
      reseau: reseau,
      ocr: ocr,
      selecteur: selecteur,
      images: images,
      base: base,
    );
  }

  final ServeurMemoire serveur;
  final ReseauMemoire reseau;
  final BaseLocale base;
  final ImagesMemoire images = ImagesMemoire();
  final OcrMemoire ocr = OcrMemoire();
  final SelecteurMemoire selecteur = SelecteurMemoire();
  late final SourceMemoire distant;
  late final AppServices services;

  /// Crée un compte, lui donne un rôle, puis attend la première synchronisation.
  Future<void> inscrire(String prenom, String nom, {String role = 'conducteur'}) async {
    final email = '${prenom.toLowerCase()}@flotte.sn';
    await services.inscrire(
      DemandeInscription(
        nom: nom,
        prenom: prenom,
        adresse: 'Thiès',
        telephone: '77 123 45 67',
        email: email,
        motDePasse: 'motdepasse1',
      ),
    );
    if (role != 'conducteur') serveur.definirRole(services.session.moi.id, role);
    await synchroniser();
  }

  Future<void> synchroniser() async {
    // Deux passages : le premier peut avoir démarré avant la dernière écriture.
    await services.sync.synchroniser(forcer: true);
    await services.sync.synchroniser(forcer: true);
  }
}
