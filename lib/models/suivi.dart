import 'enums.dart';

DateTime? dateOuNull(Object? millisecondes) => millisecondes == null
    ? null
    : DateTime.fromMillisecondsSinceEpoch((millisecondes as num).toInt());

DateTime dateDepuis(Object? millisecondes) => dateOuNull(millisecondes)!;

bool booleen(Object? valeur) => valeur == 1 || valeur == true;

/// Colonnes techniques communes à toutes les tables synchronisées.
class Suivi {
  const Suivi({
    required this.creeLe,
    required this.modifieLe,
    this.version = 0,
    this.versionDistante = 0,
    this.statutSync = StatutSync.enAttente,
    this.supprimeLe,
  });

  factory Suivi.nouveau() {
    final maintenant = DateTime.now();
    return Suivi(creeLe: maintenant, modifieLe: maintenant);
  }

  factory Suivi.depuisLigne(Map<String, Object?> ligne) => Suivi(
    creeLe: dateDepuis(ligne['cree_le']),
    modifieLe: dateDepuis(ligne['modifie_le']),
    version: (ligne['version'] as num).toInt(),
    versionDistante: ((ligne['version_distante'] as num?) ?? 0).toInt(),
    statutSync: StatutSync.depuis(ligne['statut_sync']! as String),
    supprimeLe: dateOuNull(ligne['supprime_le']),
  );

  final DateTime creeLe;
  final DateTime modifieLe;

  /// Numéro de version local, augmenté à chaque écriture.
  final int version;

  /// Dernière version connue de Firestore ; sert à détecter les conflits.
  final int versionDistante;
  final StatutSync statutSync;
  final DateTime? supprimeLe;

  Map<String, Object?> versLigne() => {
    'cree_le': creeLe.millisecondsSinceEpoch,
    'modifie_le': modifieLe.millisecondsSinceEpoch,
    'version': version,
    'version_distante': versionDistante,
    'statut_sync': statutSync.code,
    'supprime_le': supprimeLe?.millisecondsSinceEpoch,
  };
}
