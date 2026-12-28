/// Schéma SQLite. Chaque entrée de [migrations] fait passer la base à la
/// version suivante : on ajoute une liste, on ne modifie jamais une ancienne.
library;

const String _colonnesSuivi = '''
  cree_le INTEGER NOT NULL,
  modifie_le INTEGER NOT NULL,
  version INTEGER NOT NULL DEFAULT 0,
  version_distante INTEGER NOT NULL DEFAULT 0,
  statut_sync TEXT NOT NULL DEFAULT 'en_attente'
    CHECK (statut_sync IN ('synchronise', 'en_attente', 'echec')),
  supprime_le INTEGER''';

const List<List<String>> migrations = [_version1];

const List<String> _version1 = [
  '''
CREATE TABLE users (
  id TEXT PRIMARY KEY,
  uid_distant TEXT NOT NULL UNIQUE,
  nom TEXT NOT NULL,
  prenom TEXT NOT NULL,
  adresse TEXT NOT NULL DEFAULT '',
  telephone TEXT NOT NULL DEFAULT '',
  email TEXT NOT NULL,
  role TEXT NOT NULL
    CHECK (role IN ('conducteur', 'gestionnaire', 'administrateur')),
  actif INTEGER NOT NULL DEFAULT 1 CHECK (actif IN (0, 1)),
$_colonnesSuivi
)''',
  '''
CREATE TABLE stations (
  id TEXT PRIMARY KEY,
  nom TEXT NOT NULL,
  ville TEXT NOT NULL,
  adresse TEXT NOT NULL,
  contact TEXT NOT NULL DEFAULT '',
  carburants TEXT NOT NULL,
  actif INTEGER NOT NULL DEFAULT 1 CHECK (actif IN (0, 1)),
$_colonnesSuivi
)''',
  '''
CREATE TABLE conducteurs (
  id TEXT PRIMARY KEY,
  user_id TEXT REFERENCES users (id),
  nom TEXT NOT NULL,
  prenom TEXT NOT NULL,
  telephone TEXT NOT NULL DEFAULT '',
  email TEXT NOT NULL DEFAULT '',
  numero_permis TEXT NOT NULL DEFAULT '',
  photo TEXT,
  actif INTEGER NOT NULL DEFAULT 1 CHECK (actif IN (0, 1)),
  demo INTEGER NOT NULL DEFAULT 0 CHECK (demo IN (0, 1)),
$_colonnesSuivi
)''',
  '''
CREATE TABLE vehicules (
  id TEXT PRIMARY KEY,
  immatriculation TEXT NOT NULL,
  immatriculation_norm TEXT NOT NULL,
  marque TEXT NOT NULL,
  modele TEXT NOT NULL,
  type TEXT NOT NULL CHECK (type IN ('voiture', 'camionnette', 'camion')),
  carburant TEXT NOT NULL CHECK (carburant IN ('gasoil', 'super')),
  capacite_reservoir REAL NOT NULL CHECK (capacite_reservoir > 0),
  kilometrage INTEGER NOT NULL CHECK (kilometrage >= 0),
  kilometrage_le INTEGER NOT NULL DEFAULT 0,
  etat TEXT NOT NULL CHECK (etat IN ('actif', 'immobilise', 'maintenance')),
  photo TEXT,
  archive INTEGER NOT NULL DEFAULT 0 CHECK (archive IN (0, 1)),
  demo INTEGER NOT NULL DEFAULT 0 CHECK (demo IN (0, 1)),
$_colonnesSuivi
)''',
  '''
CREATE TABLE affectations (
  id TEXT PRIMARY KEY,
  vehicule_id TEXT NOT NULL REFERENCES vehicules (id),
  conducteur_id TEXT NOT NULL REFERENCES conducteurs (id),
  date_debut INTEGER NOT NULL,
  date_fin INTEGER,
  demo INTEGER NOT NULL DEFAULT 0 CHECK (demo IN (0, 1)),
$_colonnesSuivi,
  CHECK (date_fin IS NULL OR date_fin >= date_debut)
)''',
  '''
CREATE TABLE bons_carburant (
  id TEXT PRIMARY KEY,
  numero_bon TEXT NOT NULL,
  numero_norm TEXT NOT NULL,
  date_heure INTEGER NOT NULL,
  vehicule_id TEXT NOT NULL REFERENCES vehicules (id),
  conducteur_id TEXT NOT NULL REFERENCES conducteurs (id),
  station_id TEXT NOT NULL REFERENCES stations (id),
  type_carburant TEXT NOT NULL CHECK (type_carburant IN ('gasoil', 'super')),
  litres REAL NOT NULL CHECK (litres > 0),
  prix_unitaire INTEGER NOT NULL CHECK (prix_unitaire > 0),
  montant INTEGER NOT NULL CHECK (montant > 0),
  kilometrage INTEGER NOT NULL CHECK (kilometrage >= 0),
  statut TEXT NOT NULL
    CHECK (statut IN ('cree', 'en_attente', 'valide', 'rejete')),
  source TEXT NOT NULL CHECK (source IN ('scan', 'manuel')),
  chemin_image TEXT,
  auteur_id TEXT NOT NULL,
  commentaire_decision TEXT,
  decide_par_nom TEXT,
  decide_le INTEGER,
  demo INTEGER NOT NULL DEFAULT 0 CHECK (demo IN (0, 1)),
$_colonnesSuivi
)''',
  '''
CREATE TABLE historique_validations (
  id TEXT PRIMARY KEY,
  bon_id TEXT NOT NULL REFERENCES bons_carburant (id),
  auteur_id TEXT NOT NULL REFERENCES users (id),
  auteur_nom TEXT NOT NULL,
  action TEXT NOT NULL,
  commentaire TEXT,
  changements TEXT NOT NULL DEFAULT '[]',
  date_action INTEGER NOT NULL,
$_colonnesSuivi
)''',
  // Envois en attente : une seule ligne par élément modifié.
  '''
CREATE TABLE file_sync (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  entite TEXT NOT NULL,
  entite_id TEXT NOT NULL,
  tentatives INTEGER NOT NULL DEFAULT 0,
  prochain_essai INTEGER NOT NULL DEFAULT 0,
  derniere_erreur TEXT,
  UNIQUE (entite, entite_id)
)''',
  // Repères de synchronisation (date du dernier élément reçu par table).
  'CREATE TABLE parametres (cle TEXT PRIMARY KEY, valeur TEXT NOT NULL)',

  // Unicité hors lignes supprimées. Une ligne refusée par le serveur parce
  // qu'un autre appareil a pris sa clé est aussi écartée : elle cohabite avec
  // celle du serveur jusqu'à ce que l'utilisateur la corrige.
  '''
CREATE UNIQUE INDEX uq_vehicules_immatriculation
  ON vehicules (immatriculation_norm)
  WHERE supprime_le IS NULL AND statut_sync <> 'echec'
''',
  '''
CREATE UNIQUE INDEX uq_bons_numero
  ON bons_carburant (numero_norm)
  WHERE supprime_le IS NULL AND statut_sync <> 'echec'
''',
  'CREATE INDEX ix_affectations_vehicule ON affectations (vehicule_id, date_debut)',
  'CREATE INDEX ix_bons_vehicule_date ON bons_carburant (vehicule_id, date_heure)',
  'CREATE INDEX ix_bons_conducteur ON bons_carburant (conducteur_id)',
  'CREATE INDEX ix_bons_statut ON bons_carburant (statut, date_heure)',
  'CREATE INDEX ix_historique_bon ON historique_validations (bon_id, date_action)',
];
