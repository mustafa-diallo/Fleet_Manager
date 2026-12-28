import 'dart:math';

/// Fragment de texte lu sur l'image, avec sa position. Ce type ne dépend pas
/// de ML Kit : l'analyse du ticket peut donc être testée sans téléphone.
class ElementTexte {
  const ElementTexte({
    required this.texte,
    required this.centreX,
    required this.centreY,
    required this.hauteur,
    this.angle = 0,
  });

  final String texte;
  final double centreX;
  final double centreY;
  final double hauteur;

  /// Inclinaison du texte, en degrés.
  final double angle;
}

/// Reconstitue les lignes du ticket à partir de la position des fragments.
///
/// Sur un ticket, le libellé et la valeur sont éloignés et l'OCR les renvoie
/// souvent séparément. On redresse donc l'image, puis on assemble les
/// fragments situés à la même hauteur, de gauche à droite.
List<String> reconstituerLignes(List<ElementTexte> elements) {
  final fragments = elements.where((e) => e.texte.trim().isNotEmpty).toList();
  if (fragments.isEmpty) return [];

  final inclinaison = _mediane([for (final f in fragments) f.angle]) * pi / 180;
  final redresses = [
    for (final f in fragments)
      _Fragment(
        f.texte.trim(),
        f.centreX * cos(inclinaison) + f.centreY * sin(inclinaison),
        f.centreY * cos(inclinaison) - f.centreX * sin(inclinaison),
        f.hauteur,
      ),
  ]..sort((a, b) => a.y.compareTo(b.y));

  final lignes = <List<_Fragment>>[];
  for (final fragment in redresses) {
    final derniere = lignes.isEmpty ? null : lignes.last;
    if (derniere != null && _memeLigne(derniere, fragment)) {
      derniere.add(fragment);
    } else {
      lignes.add([fragment]);
    }
  }
  return [
    for (final ligne in lignes)
      (ligne..sort((a, b) => a.x.compareTo(b.x))).map((f) => f.texte).join(' '),
  ];
}

class _Fragment {
  const _Fragment(this.texte, this.x, this.y, this.hauteur);

  final String texte;
  final double x;
  final double y;
  final double hauteur;
}

bool _memeLigne(List<_Fragment> ligne, _Fragment fragment) {
  final y = ligne.map((f) => f.y).reduce((a, b) => a + b) / ligne.length;
  // La plus grande hauteur : un « : » isolé est minuscule mais reste aligné.
  final hauteur = max(ligne.map((f) => f.hauteur).reduce(max), fragment.hauteur);
  return (fragment.y - y).abs() < hauteur * 0.45;
}

double _mediane(List<double> valeurs) {
  final triees = [...valeurs]..sort();
  return triees[triees.length ~/ 2];
}
