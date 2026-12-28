import '../models/enums.dart';

/// Critères de la liste des bons. Un critère vide n'est pas appliqué.
class FiltreBons {
  const FiltreBons({
    this.recherche = '',
    this.debut,
    this.fin,
    this.vehiculeId,
    this.conducteurId,
    this.stationId,
    this.statut,
    this.carburant,
    this.limite,
  });

  /// Numéro de bon, immatriculation ou nom du conducteur.
  final String recherche;
  final DateTime? debut;
  final DateTime? fin;
  final String? vehiculeId;
  final String? conducteurId;
  final String? stationId;
  final StatutBon? statut;
  final TypeCarburant? carburant;
  final int? limite;

  /// Nombre de critères actifs dans le panneau de filtres.
  int get nombreCriteres =>
      [debut ?? fin, vehiculeId, conducteurId, stationId, carburant].nonNulls.length;

  FiltreBons avec({String? recherche, StatutBon? Function()? statut}) => FiltreBons(
    recherche: recherche ?? this.recherche,
    debut: debut,
    fin: fin,
    vehiculeId: vehiculeId,
    conducteurId: conducteurId,
    stationId: stationId,
    statut: statut == null ? this.statut : statut(),
    carburant: carburant,
    limite: limite,
  );
}
