/// Nettoyage de texte, partagé par la base locale et par l'OCR.
abstract final class Normalisation {
  static const String _avec = 'ÀÁÂÃÄÅÇÈÉÊËÌÍÎÏÑÒÓÔÕÖÙÚÛÜÝàáâãäåçèéêëìíîïñòóôõöùúûüýÿ';
  static const String _sans = 'AAAAAACEEEEIIIINOOOOOUUUUYaaaaaaceeeeiiiinooooouuuuyy';

  static String sansAccents(String texte) {
    final tampon = StringBuffer();
    for (final rune in texte.runes) {
      final caractere = String.fromCharCode(rune);
      final position = _avec.indexOf(caractere);
      tampon.write(position < 0 ? caractere : _sans[position]);
    }
    return tampon.toString().replaceAll('œ', 'oe').replaceAll('Œ', 'OE');
  }

  /// Majuscules, sans accent, espaces réduits à un seul.
  static String cle(String texte) =>
      sansAccents(texte).toUpperCase().replaceAll(RegExp(r'\s+'), ' ').trim();

  /// Forme de comparaison d'un numéro de bon ou d'une plaque : seuls les
  /// lettres et les chiffres comptent. « dk 4521 ab » vaut « DK-4521-AB ».
  static String identifiant(String texte) => cle(texte).replaceAll(RegExp('[^A-Z0-9]'), '');

  /// Forme d'affichage d'une plaque : DK-4521-AB.
  static String plaque(String texte) {
    final brut = identifiant(texte);
    final forme = RegExp(r'^([A-Z]{2})(\d{3,4})([A-Z]{1,2})$').firstMatch(brut);
    if (forme == null) return cle(texte);
    return '${forme[1]}-${forme[2]}-${forme[3]}';
  }

  /// Similarité entre deux textes, de 0 (différents) à 1 (identiques).
  static double similarite(String a, String b) {
    final x = cle(a);
    final y = cle(b);
    if (x.isEmpty || y.isEmpty) return 0;
    if (x == y) return 1;
    final plusLong = x.length > y.length ? x.length : y.length;
    return 1 - _levenshtein(x, y) / plusLong;
  }

  static int _levenshtein(String a, String b) {
    var precedente = List<int>.generate(b.length + 1, (i) => i);
    for (var i = 1; i <= a.length; i++) {
      final courante = List<int>.filled(b.length + 1, i);
      for (var j = 1; j <= b.length; j++) {
        final cout = a[i - 1] == b[j - 1] ? 0 : 1;
        final remplacement = precedente[j - 1] + cout;
        final suppression = precedente[j] + 1;
        final insertion = courante[j - 1] + 1;
        var minimum = remplacement < suppression ? remplacement : suppression;
        if (insertion < minimum) minimum = insertion;
        courante[j] = minimum;
      }
      precedente = courante;
    }
    return precedente[b.length];
  }
}
