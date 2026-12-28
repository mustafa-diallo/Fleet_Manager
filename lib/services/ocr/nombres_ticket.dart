/// Lecture des nombres d'un ticket : « 64 175 FCFA », « 85.00 L », « 42,30 ».
library;

final RegExp _unite = RegExp(
  r'\s*(F\s?CFA|CFA|XOF|KMS?|LITRES?|LTS?|L|F)(\s*/.*)?\s*$',
  caseSensitive: false,
);

/// Remplace les lettres que l'OCR confond avec des chiffres.
String corrigerChiffres(String texte) => texte
    .replaceAll(RegExp('[OoQD]'), '0')
    .replaceAll(RegExp('[Il|]'), '1')
    .replaceAll('S', '5')
    .replaceAll('B', '8')
    .replaceAll('Z', '2');

String? _chiffres(String texte) {
  final sansUnite = texte.replaceFirst(_unite, '');
  if (!RegExp('[0-9]').hasMatch(sansUnite)) return null;
  final trouve = RegExp(r'[0-9OoQDIl|SBZ][0-9OoQDIl|SBZ .,\u00A0]*').firstMatch(sansUnite);
  if (trouve == null) return null;
  final propre = corrigerChiffres(
    trouve[0]!,
  ).replaceAll(RegExp(r'[\s\u00A0]'), '').replaceFirst(RegExp(r'[.,]+$'), '');
  return RegExp('[0-9]').hasMatch(propre) ? propre : null;
}

/// Nombre entier. Un point ou une virgule suivi de trois chiffres sépare les
/// milliers (64.175) ; sinon il introduit des décimales, arrondies (755,00).
int? lireEntier(String texte) {
  final brut = _chiffres(texte);
  if (brut == null) return null;
  final decimales = RegExp(r'[.,](\d{1,2})$').firstMatch(brut);
  final entiers = decimales == null ? brut : brut.substring(0, decimales.start);
  final valeur = int.tryParse(entiers.replaceAll(RegExp('[.,]'), ''));
  if (valeur == null || decimales == null) return valeur;
  final fraction = double.parse('0.${decimales[1]}');
  return fraction >= 0.5 ? valeur + 1 : valeur;
}

/// Quantité en litres : le dernier séparateur introduit les décimales.
double? lireDecimal(String texte) {
  final brut = _chiffres(texte);
  if (brut == null) return null;
  final separateur = brut.lastIndexOf(RegExp('[.,]'));
  if (separateur < 0) return double.tryParse(brut);
  final entiers = brut.substring(0, separateur).replaceAll(RegExp('[.,]'), '');
  return double.tryParse('${entiers.isEmpty ? '0' : entiers}.${brut.substring(separateur + 1)}');
}
