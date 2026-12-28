import 'dart:typed_data';

/// Réponse du serveur à l'envoi d'une ligne.
sealed class ResultatEnvoi {
  const ResultatEnvoi();
}

class EnvoiAccepte extends ResultatEnvoi {
  const EnvoiAccepte(this.version);
  final int version;
}

/// Le document distant a changé depuis la dernière synchronisation.
class EnvoiEnConflit extends ResultatEnvoi {
  const EnvoiEnConflit(this.distant);
  final Map<String, Object?> distant;
}

/// Une autre ligne a déjà pris cette plaque ou ce numéro de bon.
class CleDejaReservee extends ResultatEnvoi {
  const CleDejaReservee();
}

/// Valeur qui doit rester unique entre tous les appareils, ou `null` si la
/// table n'en a pas ou si la ligne est supprimée.
String? cleUnique(String table, Map<String, Object?>? ligne) {
  if (ligne == null || ligne['supprime_le'] != null) return null;
  return switch (table) {
    'bons_carburant' => 'bon_${ligne['numero_norm']}',
    'vehicules' => 'vehicule_${ligne['immatriculation_norm']}',
    _ => null,
  };
}

/// Droit refusé par le serveur : réessayer ne servirait à rien.
class EnvoiRefuse implements Exception {
  const EnvoiRefuse();
}

/// Données partagées à distance. L'application utilise Firestore ; les tests,
/// une version en mémoire qui applique les mêmes règles.
abstract interface class SourceDistante {
  /// Envoie une ligne si le document distant est encore à [versionConnue].
  Future<ResultatEnvoi> envoyer(
    String table,
    Map<String, Object?> ligne, {
    required int versionConnue,
  });

  /// Documents modifiés depuis [depuis]. Avec [uidConducteur], uniquement ceux
  /// de ce conducteur.
  Future<List<Map<String, Object?>>> recevoir(
    String table, {
    DateTime? depuis,
    String? uidConducteur,
  });

  Future<Map<String, Object?>?> lireUtilisateur(String uid);

  Future<void> envoyerImage(String nom, Uint8List image, {required String? uidConducteur});
  Future<Uint8List?> recevoirImage(String nom);
}

/// Champ ajouté par le serveur : date de la dernière écriture, en
/// millisecondes. Il sert de repère aux réceptions suivantes.
const String champDateServeur = 'maj_serveur';
