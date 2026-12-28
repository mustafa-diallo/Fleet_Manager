import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/utils/erreurs.dart';
import 'source_distante.dart';

/// Échanges avec Cloud Firestore.
///
/// Chaque table a sa collection, chaque ligne son document, avec le même
/// identifiant : renvoyer une ligne met à jour le document, sans doublon.
class SourceFirestore implements SourceDistante {
  SourceFirestore(this._firestore);

  static const String _cles = 'cles_uniques';
  static const String _images = 'images';
  static const Duration _delaiMaximum = Duration(seconds: 30);

  final FirebaseFirestore _firestore;

  @override
  Future<ResultatEnvoi> envoyer(
    String table,
    Map<String, Object?> ligne, {
    required int versionConnue,
  }) {
    final document = _firestore.collection(table).doc(ligne['id']! as String);
    return _traduire(
      () => _firestore.runTransaction<ResultatEnvoi>((transaction) async {
        final distant = await transaction.get(document);
        final version = (distant.data()?['version'] as num?)?.toInt() ?? 0;
        if (distant.exists && version > versionConnue) {
          return EnvoiEnConflit(_versLigne(distant.data()!));
        }

        // Toutes les lectures d'une transaction précèdent ses écritures.
        final ancienneCle = cleUnique(table, distant.data());
        final cle = cleUnique(table, ligne);
        final cleNouvelle = cle != null && cle != ancienneCle;
        if (cleNouvelle) {
          final reservation = await transaction.get(_reservation(cle));
          if (reservation.exists && reservation.data()!['ligne_id'] != ligne['id']) {
            return const CleDejaReservee();
          }
        }

        final nouvelleVersion = version + 1;
        transaction.set(document, {
          ...ligne,
          'version': nouvelleVersion,
          champDateServeur: FieldValue.serverTimestamp(),
        });
        if (cleNouvelle) {
          transaction.set(_reservation(cle), {
            'ligne_id': ligne['id'],
            'conducteur_uid': ligne['conducteur_uid'],
          });
        }
        if (ancienneCle != null && ancienneCle != cle) {
          transaction.delete(_reservation(ancienneCle));
        }
        return EnvoiAccepte(nouvelleVersion);
      }, timeout: _delaiMaximum),
    );
  }

  @override
  Future<List<Map<String, Object?>>> recevoir(
    String table, {
    DateTime? depuis,
    String? uidConducteur,
  }) {
    Query<Map<String, Object?>> requete = _firestore.collection(table);
    if (uidConducteur != null) {
      requete = requete.where('conducteur_uid', isEqualTo: uidConducteur);
    }
    if (depuis != null) {
      requete = requete.where(champDateServeur, isGreaterThanOrEqualTo: Timestamp.fromDate(depuis));
    }
    return _traduire(() async {
      final reponse = await requete
          .orderBy(champDateServeur)
          .get(const GetOptions(source: Source.server));
      return [for (final d in reponse.docs) _versLigne(d.data())];
    });
  }

  @override
  Future<Map<String, Object?>?> lireUtilisateur(String uid) => _traduire(() async {
    final document = await _firestore
        .collection('users')
        .doc(uid)
        .get(const GetOptions(source: Source.server));
    final donnees = document.data();
    return donnees == null ? null : _versLigne(donnees);
  });

  @override
  Future<void> envoyerImage(String nom, Uint8List image, {required String? uidConducteur}) {
    return _traduire(
      () => _firestore.collection(_images).doc(nom).set({
        'donnees': Blob(image),
        'conducteur_uid': uidConducteur,
        champDateServeur: FieldValue.serverTimestamp(),
      }),
    );
  }

  @override
  Future<Uint8List?> recevoirImage(String nom) => _traduire(() async {
    final document = await _firestore
        .collection(_images)
        .doc(nom)
        .get(const GetOptions(source: Source.server));
    return (document.data()?['donnees'] as Blob?)?.bytes;
  });

  DocumentReference<Map<String, Object?>> _reservation(String cle) =>
      _firestore.collection(_cles).doc(cle);

  static Map<String, Object?> _versLigne(Map<String, Object?> document) => {
    ...document,
    champDateServeur: (document[champDateServeur] as Timestamp?)?.millisecondsSinceEpoch,
  };

  /// Convertit les erreurs Firebase en erreurs de l'application.
  static Future<T> _traduire<T>(Future<T> Function() action) async {
    try {
      return await action().timeout(_delaiMaximum);
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') throw const EnvoiRefuse();
      if (e.code == 'failed-precondition') {
        throw const ErreurMetier(
          'Un index Firestore manque : déployez firebase/firestore.indexes.json.',
        );
      }
      throw const ErreurReseau();
    } on Exception {
      throw const ErreurReseau();
    }
  }
}
