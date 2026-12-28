import 'package:intl/intl.dart';

/// Mise en forme française des nombres et des dates.
abstract final class Formats {
  /// Espace insécable : un montant ne se coupe jamais en fin de ligne.
  static const String _espace = '\u00A0';

  static String entier(num valeur) {
    final chiffres = valeur.round().abs().toString();
    final tampon = StringBuffer(valeur < 0 ? '-' : '');
    for (var i = 0; i < chiffres.length; i++) {
      if (i > 0 && (chiffres.length - i) % 3 == 0) tampon.write(_espace);
      tampon.write(chiffres[i]);
    }
    return tampon.toString();
  }

  static String fcfa(num valeur) => '${entier(valeur)}${_espace}FCFA';

  /// Forme courte pour les axes de graphiques : 1,2 M ou 64 k.
  static String fcfaCourt(num valeur) {
    if (valeur >= 1000000) return '${decimal(valeur / 1000000, 1)}${_espace}M';
    if (valeur >= 1000) return '${entier(valeur / 1000)}${_espace}k';
    return entier(valeur);
  }

  static String decimal(num valeur, [int decimales = 2]) {
    final texte = valeur.abs().toStringAsFixed(decimales);
    final morceaux = texte.split('.');
    final signe = valeur < 0 ? '-' : '';
    final entiers = entier(int.parse(morceaux.first));
    if (morceaux.length == 1) return '$signe$entiers';
    return '$signe$entiers,${morceaux.last}';
  }

  static String litres(num valeur) => '${decimal(valeur)}${_espace}L';

  /// Capacité d'un réservoir : 400 L, ou 42,5 L si besoin.
  static String capacite(double valeur) {
    final decimales = valeur == valeur.roundToDouble() ? 0 : 1;
    return '${decimal(valeur, decimales)}${_espace}L';
  }

  static String kilometres(num valeur) => '${entier(valeur)}${_espace}km';

  static String consommation(double? valeur) {
    if (valeur == null) return 'Non calculable';
    return '${decimal(valeur, 1)}${_espace}L/100${_espace}km';
  }

  static String date(DateTime d) => DateFormat('dd/MM/yyyy').format(d);

  static String heure(DateTime d) => DateFormat('HH:mm').format(d);

  static String dateHeure(DateTime d) => '${date(d)} à ${heure(d)}';

  static const List<String> _mois = [
    'janvier', 'février', 'mars', 'avril', 'mai', 'juin', //
    'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre',
  ];

  static const List<String> _moisCourts = [
    'janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin', //
    'juil.', 'août', 'sept.', 'oct.', 'nov.', 'déc.',
  ];

  static String moisAnnee(DateTime d) => '${_mois[d.month - 1]} ${d.year}';

  static String moisCourt(DateTime d) => _moisCourts[d.month - 1];

  /// « à l'instant », « il y a 5 min », « hier », puis la date.
  static String relatif(DateTime d, {DateTime? maintenant}) {
    final reference = maintenant ?? DateTime.now();
    final ecart = reference.difference(d);
    if (ecart.isNegative || ecart.inDays > 1) return date(d);
    if (ecart.inMinutes < 1) return "à l'instant";
    if (ecart.inMinutes < 60) return 'il y a ${ecart.inMinutes} min';
    if (reference.day == d.day) return 'il y a ${ecart.inHours} h';
    return 'hier à ${heure(d)}';
  }
}
