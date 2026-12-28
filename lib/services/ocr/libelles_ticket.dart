import '../../core/utils/normalisation.dart';

/// Rubriques que l'on sait reconnaître sur un ticket.
enum Rubrique {
  numeroBon,
  vehicule,
  plaque,
  conducteur,
  kilometrage,
  carburant,
  quantite,
  prix,
  montant,
  date,
  heure,
  station,

  /// Lignes comprises mais sans intérêt. Les identifier évite les erreurs :
  /// « Paiement : Bon de carburant » n'est pas un numéro de bon.
  ignoree,
}

/// Libellés rencontrés sur les tickets, sans accent et en majuscules.
/// Pour accepter un nouveau format, il suffit d'ajouter une variante ici.
const Map<Rubrique, List<String>> _variantes = {
  Rubrique.numeroBon: [
    'BON CARB.',
    'BON CARBURANT',
    'BON DE CARBURANT',
    'BON N°',
    'BON NO',
    'N° BON',
    'N° DU BON',
    'N° DE BON',
    'NO BON',
    'NUMERO BON',
    'NUMERO DU BON',
    'BON',
    'REFERENCE',
  ],
  Rubrique.vehicule: ['VEHICULE', 'VEHICULE TYPE', 'VEH.', 'VEH'],
  Rubrique.plaque: ['PLAQUE', 'IMMATRICULATION', 'IMMAT.', 'IMMAT', 'MATRICULE'],
  Rubrique.conducteur: ['CONDUCTEUR', 'CHAUFFEUR', 'NOM DU CONDUCTEUR'],
  Rubrique.kilometrage: ['KILOMETRAGE', 'COMPTEUR', 'KILOMETRES', 'INDEX KM', 'ODOMETRE', 'KM'],
  Rubrique.carburant: ['PRODUIT', 'CARBURANT', 'TYPE CARBURANT', 'TYPE DE CARBURANT', 'ARTICLE'],
  Rubrique.quantite: ['QUANTITE', 'QUANTITE (L)', 'VOLUME', 'LITRES', 'LITRAGE', 'QTE'],
  Rubrique.prix: [
    'PRIX UNIT.',
    'PRIX UNITAIRE',
    'PRIX/L',
    'PRIX AU LITRE',
    'PRIX LITRE',
    'PRIX',
    'P.U.',
    'PU',
  ],
  Rubrique.montant: [
    'TOTAL',
    'MONTANT',
    'MONTANT TOTAL',
    'TOTAL TTC',
    'TOTAL A PAYER',
    'NET A PAYER',
    'A PAYER',
  ],
  Rubrique.date: ['DATE', 'DATE ET HEURE', 'DATE/HEURE'],
  Rubrique.heure: ['HEURE'],
  Rubrique.station: ['STATION', 'STATION SERVICE'],
  Rubrique.ignoree: [
    'PAIEMENT',
    'MODE DE PAIEMENT',
    'REGLEMENT',
    'POMPE',
    'PISTOLET',
    'TEL',
    'TELEPHONE',
    'CAISSIER',
    'CAISSE',
    'TICKET DE CAISSE N°',
    'TICKET N°',
    'TVA',
    'CLIENT',
    'NINEA',
    'MERCI',
  ],
};

class LigneTicket {
  const LigneTicket(this.texte, this.rubrique, this.valeur);

  final String texte;
  final Rubrique? rubrique;
  final String valeur;
}

/// Sépare le libellé et la valeur d'une ligne, en tolérant les fautes de
/// lecture : « Kilornetrage: 184 320 km » reste un kilométrage.
LigneTicket analyserLigne(String ligne) {
  final texte = ligne.replaceAll(RegExp(r'\s+'), ' ').trim();
  final deuxPoints = texte.indexOf(':');

  if (deuxPoints > 0) {
    final rubrique = _parRessemblance(texte.substring(0, deuxPoints));
    if (rubrique != null) {
      return LigneTicket(texte, rubrique, _nettoyer(texte.substring(deuxPoints + 1)));
    }
  }

  // Sans deux-points : le libellé doit figurer en tête de ligne.
  final cle = Normalisation.sansAccents(texte).toUpperCase();
  Rubrique? meilleure;
  var longueur = 0;
  _variantes.forEach((rubrique, variantes) {
    for (final variante in variantes) {
      if (variante.length > longueur && _commencePar(cle, variante)) {
        meilleure = rubrique;
        longueur = variante.length;
      }
    }
  });
  if (meilleure == null) return LigneTicket(texte, null, texte);
  return LigneTicket(texte, meilleure, _nettoyer(texte.substring(longueur)));
}

Rubrique? _parRessemblance(String etiquette) {
  final cle = Normalisation.cle(etiquette);
  Rubrique? meilleure;
  var score = 0.0;
  _variantes.forEach((rubrique, variantes) {
    for (final variante in variantes) {
      final ressemblance = Normalisation.similarite(cle, variante);
      // Un libellé très court doit être lu sans aucune faute.
      final seuil = variante.length <= 4 ? 1.0 : 0.72;
      if (ressemblance >= seuil && ressemblance > score) {
        meilleure = rubrique;
        score = ressemblance;
      }
    }
  });
  return meilleure;
}

bool _commencePar(String cle, String variante) {
  if (!cle.startsWith(variante)) return false;
  if (cle.length == variante.length) return true;
  return !RegExp('[A-Z]').hasMatch(cle[variante.length]);
}

String _nettoyer(String valeur) => valeur.replaceFirst(RegExp(r'^[\s:.=]+'), '').trim();
