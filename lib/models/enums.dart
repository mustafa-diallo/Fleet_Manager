/// Énumérations du domaine. `code` est la valeur rangée en base, `libelle` le
/// texte affiché. Un code inconnu lève une erreur plutôt que d'être deviné.
library;

T _parCode<T extends Enum>(List<T> valeurs, String Function(T) lire, String code) {
  return valeurs.firstWhere(
    (v) => lire(v) == code,
    orElse: () => throw FormatException('Valeur inconnue : $code'),
  );
}

enum RoleUtilisateur {
  conducteur('conducteur', 'Conducteur'),
  gestionnaire('gestionnaire', 'Gestionnaire'),
  administrateur('administrateur', 'Administrateur');

  const RoleUtilisateur(this.code, this.libelle);
  final String code;
  final String libelle;

  static RoleUtilisateur depuis(String code) => _parCode(values, (v) => v.code, code);
}

enum TypeVehicule {
  voiture('voiture', 'Voiture'),
  camionnette('camionnette', 'Camionnette'),
  camion('camion', 'Camion');

  const TypeVehicule(this.code, this.libelle);
  final String code;
  final String libelle;

  static TypeVehicule depuis(String code) => _parCode(values, (v) => v.code, code);
}

enum EtatVehicule {
  actif('actif', 'Actif'),
  immobilise('immobilise', 'Immobilisé'),
  maintenance('maintenance', 'En maintenance');

  const EtatVehicule(this.code, this.libelle);
  final String code;
  final String libelle;

  static EtatVehicule depuis(String code) => _parCode(values, (v) => v.code, code);
}

enum TypeCarburant {
  gasoil('gasoil', 'Gasoil'),
  superSansPlomb('super', 'Super sans plomb');

  const TypeCarburant(this.code, this.libelle);
  final String code;
  final String libelle;

  static TypeCarburant depuis(String code) => _parCode(values, (v) => v.code, code);
}

enum StatutBon {
  cree('cree', 'Créé'),
  enAttente('en_attente', 'En attente'),
  valide('valide', 'Validé'),
  rejete('rejete', 'Rejeté');

  const StatutBon(this.code, this.libelle);
  final String code;
  final String libelle;

  static StatutBon depuis(String code) => _parCode(values, (v) => v.code, code);
}

enum SourceBon {
  scan('scan', 'Ticket scanné'),
  manuel('manuel', 'Saisie manuelle');

  const SourceBon(this.code, this.libelle);
  final String code;
  final String libelle;

  static SourceBon depuis(String code) => _parCode(values, (v) => v.code, code);
}

enum StatutSync {
  synchronise('synchronise', 'Synchronisé'),
  enAttente('en_attente', 'En attente de synchronisation'),
  echec('echec', 'Échec de synchronisation');

  const StatutSync(this.code, this.libelle);
  final String code;
  final String libelle;

  static StatutSync depuis(String code) => _parCode(values, (v) => v.code, code);
}

enum ActionHistorique {
  creation('creation', 'Bon créé'),
  soumission('soumission', 'Bon soumis'),
  modification('modification', 'Bon modifié'),
  validation('validation', 'Bon validé'),
  rejet('rejet', 'Bon rejeté'),
  suppression('suppression', 'Bon supprimé'),
  conflit('conflit', 'Modification écartée après conflit');

  const ActionHistorique(this.code, this.libelle);
  final String code;
  final String libelle;

  static ActionHistorique depuis(String code) => _parCode(values, (v) => v.code, code);
}
