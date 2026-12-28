/// Réglages métier et techniques, regroupés pour être faciles à ajuster.
abstract final class AppConstants {
  static const String nomApplication = 'Fleet Manager';

  /// Écart toléré entre le montant et litres × prix unitaire.
  static const double toleranceMontantRelative = 0.01;
  static const int toleranceMontantFcfa = 10;

  /// Tolérance sur la date d'un ticket (horloge du téléphone décalée).
  static const Duration toleranceDateFuture = Duration(minutes: 10);

  /// Une image est rangée dans un document Firestore, limité à 1 Mio.
  static const int tailleMaxImageOctets = 700 * 1024;
  static const double largeurMaxImage = 1600;
  static const int qualiteImage = 78;

  static const int longueurMinMotDePasse = 8;

  /// Délais entre deux essais d'envoi après un échec.
  static const List<Duration> delaisReessai = [
    Duration(seconds: 30),
    Duration(minutes: 2),
    Duration(minutes: 10),
    Duration(hours: 1),
  ];
}
