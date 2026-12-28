import 'suivi.dart';

/// Période pendant laquelle un conducteur est responsable d'un véhicule.
class Affectation {
  const Affectation({
    required this.id,
    required this.vehiculeId,
    required this.conducteurId,
    required this.dateDebut,
    required this.suivi,
    this.dateFin,
    this.demo = false,
  });

  factory Affectation.depuisLigne(Map<String, Object?> l) => Affectation(
    id: l['id']! as String,
    vehiculeId: l['vehicule_id']! as String,
    conducteurId: l['conducteur_id']! as String,
    dateDebut: dateDepuis(l['date_debut']),
    dateFin: dateOuNull(l['date_fin']),
    demo: booleen(l['demo']),
    suivi: Suivi.depuisLigne(l),
  );

  final String id;
  final String vehiculeId;
  final String conducteurId;
  final DateTime dateDebut;

  /// Vide tant que l'affectation est en cours.
  final DateTime? dateFin;
  final bool demo;
  final Suivi suivi;

  bool get enCours => dateFin == null;

  Map<String, Object?> versLigne() => {
    'id': id,
    'vehicule_id': vehiculeId,
    'conducteur_id': conducteurId,
    'date_debut': dateDebut.millisecondsSinceEpoch,
    'date_fin': dateFin?.millisecondsSinceEpoch,
    'demo': demo ? 1 : 0,
    ...suivi.versLigne(),
  };
}

/// Affectation accompagnée des libellés utiles à l'affichage.
class AffectationDetaillee {
  const AffectationDetaillee({
    required this.affectation,
    required this.immatriculation,
    required this.vehicule,
    required this.conducteur,
  });

  final Affectation affectation;
  final String immatriculation;
  final String vehicule;
  final String conducteur;
}
