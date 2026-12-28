import '../core/utils/normalisation.dart';
import 'enums.dart';
import 'suivi.dart';

class BonCarburant {
  const BonCarburant({
    required this.id,
    required this.numeroBon,
    required this.dateHeure,
    required this.vehiculeId,
    required this.conducteurId,
    required this.stationId,
    required this.typeCarburant,
    required this.litres,
    required this.prixUnitaire,
    required this.montant,
    required this.kilometrage,
    required this.auteurId,
    required this.suivi,
    this.statut = StatutBon.cree,
    this.source = SourceBon.manuel,
    this.cheminImage,
    this.commentaireDecision,
    this.decideParNom,
    this.decideLe,
    this.demo = false,
  });

  factory BonCarburant.depuisLigne(Map<String, Object?> l) => BonCarburant(
    id: l['id']! as String,
    numeroBon: l['numero_bon']! as String,
    dateHeure: dateDepuis(l['date_heure']),
    vehiculeId: l['vehicule_id']! as String,
    conducteurId: l['conducteur_id']! as String,
    stationId: l['station_id']! as String,
    typeCarburant: TypeCarburant.depuis(l['type_carburant']! as String),
    litres: (l['litres']! as num).toDouble(),
    prixUnitaire: (l['prix_unitaire']! as num).toInt(),
    montant: (l['montant']! as num).toInt(),
    kilometrage: (l['kilometrage']! as num).toInt(),
    statut: StatutBon.depuis(l['statut']! as String),
    source: SourceBon.depuis(l['source']! as String),
    cheminImage: l['chemin_image'] as String?,
    auteurId: l['auteur_id']! as String,
    commentaireDecision: l['commentaire_decision'] as String?,
    decideParNom: l['decide_par_nom'] as String?,
    decideLe: dateOuNull(l['decide_le']),
    demo: booleen(l['demo']),
    suivi: Suivi.depuisLigne(l),
  );

  final String id;
  final String numeroBon;
  final DateTime dateHeure;
  final String vehiculeId;
  final String conducteurId;
  final String stationId;
  final TypeCarburant typeCarburant;
  final double litres;
  final int prixUnitaire;
  final int montant;
  final int kilometrage;
  final StatutBon statut;
  final SourceBon source;

  /// Nom du fichier image, identique sur le téléphone et dans Firestore.
  final String? cheminImage;
  final String auteurId;
  final String? commentaireDecision;
  final String? decideParNom;
  final DateTime? decideLe;
  final bool demo;
  final Suivi suivi;

  /// Un bon validé est verrouillé.
  bool get modifiable => statut != StatutBon.valide;

  BonCarburant copie({
    StatutBon? statut,
    String? cheminImage,
    String? commentaireDecision,
    String? decideParNom,
    DateTime? decideLe,
    bool? demo,
  }) => BonCarburant(
    id: id,
    numeroBon: numeroBon,
    dateHeure: dateHeure,
    vehiculeId: vehiculeId,
    conducteurId: conducteurId,
    stationId: stationId,
    typeCarburant: typeCarburant,
    litres: litres,
    prixUnitaire: prixUnitaire,
    montant: montant,
    kilometrage: kilometrage,
    statut: statut ?? this.statut,
    source: source,
    cheminImage: cheminImage ?? this.cheminImage,
    auteurId: auteurId,
    commentaireDecision: commentaireDecision ?? this.commentaireDecision,
    decideParNom: decideParNom ?? this.decideParNom,
    decideLe: decideLe ?? this.decideLe,
    demo: demo ?? this.demo,
    suivi: suivi,
  );

  Map<String, Object?> versLigne() => {
    'id': id,
    'numero_bon': numeroBon,
    'numero_norm': Normalisation.identifiant(numeroBon),
    'date_heure': dateHeure.millisecondsSinceEpoch,
    'vehicule_id': vehiculeId,
    'conducteur_id': conducteurId,
    'station_id': stationId,
    'type_carburant': typeCarburant.code,
    'litres': litres,
    'prix_unitaire': prixUnitaire,
    'montant': montant,
    'kilometrage': kilometrage,
    'statut': statut.code,
    'source': source.code,
    'chemin_image': cheminImage,
    'auteur_id': auteurId,
    'commentaire_decision': commentaireDecision,
    'decide_par_nom': decideParNom,
    'decide_le': decideLe?.millisecondsSinceEpoch,
    'demo': demo ? 1 : 0,
    ...suivi.versLigne(),
  };
}

/// Bon accompagné des libellés du véhicule, du conducteur et de la station.
class BonDetaille {
  const BonDetaille({
    required this.bon,
    required this.immatriculation,
    required this.vehicule,
    required this.conducteur,
    required this.station,
    required this.ville,
  });

  factory BonDetaille.depuisLigne(Map<String, Object?> l) => BonDetaille(
    bon: BonCarburant.depuisLigne(l),
    immatriculation: l['v_immatriculation']! as String,
    vehicule: '${l['v_marque']} ${l['v_modele']}',
    conducteur: '${l['c_prenom']} ${l['c_nom']}',
    station: l['s_nom']! as String,
    ville: l['s_ville']! as String,
  );

  final BonCarburant bon;
  final String immatriculation;
  final String vehicule;
  final String conducteur;
  final String station;
  final String ville;
}
