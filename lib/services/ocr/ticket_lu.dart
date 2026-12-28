import '../../models/enums.dart';

/// Degré de confiance accordé à une valeur lue. L'utilisateur vérifie
/// toujours : ce niveau sert seulement à attirer son attention.
enum Confiance { reconnu, incertain, absent }

class ChampLu<T extends Object> {
  const ChampLu(T this.valeur, this.confiance);
  const ChampLu.absent() : valeur = null, confiance = Confiance.absent;

  final T? valeur;
  final Confiance confiance;

  bool get aVerifier => confiance != Confiance.reconnu;

  ChampLu<T> douteux() {
    final v = valeur;
    return v == null ? this : ChampLu(v, Confiance.incertain);
  }

  @override
  String toString() => '$valeur (${confiance.name})';
}

/// Résultat de l'analyse d'un ticket.
class TicketLu {
  const TicketLu({
    required this.lignes,
    this.station = const ChampLu.absent(),
    this.dateHeure = const ChampLu.absent(),
    this.numeroBon = const ChampLu.absent(),
    this.vehicule = const ChampLu.absent(),
    this.immatriculation = const ChampLu.absent(),
    this.conducteur = const ChampLu.absent(),
    this.kilometrage = const ChampLu.absent(),
    this.carburant = const ChampLu.absent(),
    this.litres = const ChampLu.absent(),
    this.prixUnitaire = const ChampLu.absent(),
    this.montant = const ChampLu.absent(),
  });

  /// Texte brut, ligne par ligne.
  final List<String> lignes;
  final ChampLu<String> station;
  final ChampLu<DateTime> dateHeure;
  final ChampLu<String> numeroBon;
  final ChampLu<String> vehicule;
  final ChampLu<String> immatriculation;
  final ChampLu<String> conducteur;
  final ChampLu<int> kilometrage;
  final ChampLu<TypeCarburant> carburant;
  final ChampLu<double> litres;
  final ChampLu<int> prixUnitaire;
  final ChampLu<int> montant;

  List<ChampLu<Object>> get champs => [
    station,
    dateHeure,
    numeroBon,
    vehicule,
    immatriculation,
    conducteur,
    kilometrage,
    carburant,
    litres,
    prixUnitaire,
    montant,
  ];

  int get nombreReconnus => champs.where((c) => !c.aVerifier).length;

  /// Rien d'exploitable : mieux vaut proposer la saisie manuelle.
  bool get illisible => champs.where((c) => c.valeur != null).length < 3;
}
