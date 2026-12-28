import '../../core/utils/normalisation.dart';
import '../../models/conducteur.dart';
import '../../models/station.dart';
import '../../models/vehicule.dart';
import 'ticket_lu.dart';

/// Retrouve dans la base le véhicule, le conducteur et la station lus sur le
/// ticket. Une correspondance approchée est proposée comme « incertaine ».
abstract final class Rapprochement {
  static ChampLu<Vehicule> vehicule(TicketLu ticket, List<Vehicule> vehicules) {
    final plaque = ticket.immatriculation.valeur;
    if (plaque == null) return const ChampLu.absent();
    return _meilleur(
      vehicules,
      (v) => Normalisation.similarite(
        Normalisation.identifiant(plaque),
        Normalisation.identifiant(v.immatriculation),
      ),
      seuil: 0.85,
      confiance: ticket.immatriculation.confiance,
    );
  }

  static ChampLu<Conducteur> conducteur(TicketLu ticket, List<Conducteur> conducteurs) {
    final nom = ticket.conducteur.valeur;
    if (nom == null) return const ChampLu.absent();
    return _meilleur(
      conducteurs,
      (c) => _maximum(
        Normalisation.similarite(nom, '${c.prenom} ${c.nom}'),
        Normalisation.similarite(nom, '${c.nom} ${c.prenom}'),
      ),
      seuil: 0.8,
      confiance: ticket.conducteur.confiance,
    );
  }

  static ChampLu<Station> station(TicketLu ticket, List<Station> stations) {
    final nom = ticket.station.valeur;
    if (nom == null) return const ChampLu.absent();
    return _meilleur(
      stations,
      (s) => _maximum(
        Normalisation.similarite(nom, s.nom),
        Normalisation.similarite(nom, 'Station ${s.nom}'),
      ),
      seuil: 0.8,
      confiance: ticket.station.confiance,
    );
  }

  static double _maximum(double a, double b) => a > b ? a : b;

  static ChampLu<T> _meilleur<T extends Object>(
    List<T> elements,
    double Function(T) noter, {
    required double seuil,
    required Confiance confiance,
  }) {
    T? meilleur;
    var note = 0.0;
    for (final element in elements) {
      final score = noter(element);
      if (score > note) {
        meilleur = element;
        note = score;
      }
    }
    if (meilleur == null || note < seuil) return const ChampLu.absent();
    return ChampLu(meilleur, note == 1 ? confiance : Confiance.incertain);
  }
}
