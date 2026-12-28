import '../constants/app_constants.dart';
import 'normalisation.dart';

/// Contrôles de saisie des formulaires. Chaque fonction renvoie `null` si la
/// valeur convient, sinon la phrase à afficher sous le champ.
abstract final class Validateurs {
  static String? obligatoire(String? valeur, [String libelle = 'Ce champ']) {
    if (valeur == null || valeur.trim().isEmpty) return '$libelle est obligatoire.';
    return null;
  }

  static String? email(String? valeur) {
    final manque = obligatoire(valeur, "L'adresse email");
    if (manque != null) return manque;
    return emailFacultatif(valeur);
  }

  static String? emailFacultatif(String? valeur) {
    final texte = valeur?.trim() ?? '';
    if (texte.isEmpty) return null;
    final valide = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$').hasMatch(texte);
    return valide ? null : 'Adresse email invalide. Exemple : nom@domaine.sn';
  }

  static String? motDePasse(String? valeur) {
    if (valeur == null || valeur.isEmpty) return 'Le mot de passe est obligatoire.';
    if (valeur.length < AppConstants.longueurMinMotDePasse) {
      return 'Au moins ${AppConstants.longueurMinMotDePasse} caractères.';
    }
    if (!RegExp('[0-9]').hasMatch(valeur) || !RegExp('[A-Za-z]').hasMatch(valeur)) {
      return 'Mélangez des lettres et des chiffres.';
    }
    return null;
  }

  static String? telephone(String? valeur) {
    final manque = obligatoire(valeur, 'Le téléphone');
    if (manque != null) return manque;
    return telephoneFacultatif(valeur);
  }

  static String? telephoneFacultatif(String? valeur) {
    final texte = (valeur ?? '').replaceAll(RegExp(r'[\s.\-()]'), '');
    if (texte.isEmpty) return null;
    final valide = RegExp(r'^(\+|00)?\d{9,14}$').hasMatch(texte);
    return valide ? null : 'Numéro invalide. Exemple : 77 123 45 67';
  }

  static String? immatriculation(String? valeur) {
    final manque = obligatoire(valeur, "L'immatriculation");
    if (manque != null) return manque;
    if (Normalisation.identifiant(valeur!).length < 5) {
      return 'Immatriculation trop courte. Exemple : DK-4521-AB';
    }
    return null;
  }

  static String? nombrePositif(String? valeur, [String libelle = 'Cette valeur']) {
    final manque = obligatoire(valeur, libelle);
    if (manque != null) return manque;
    final nombre = lireNombre(valeur!);
    if (nombre == null) return 'Saisissez un nombre.';
    if (nombre <= 0) return 'La valeur doit être supérieure à zéro.';
    return null;
  }

  static String? entierPositifOuNul(String? valeur, [String libelle = 'Cette valeur']) {
    final manque = obligatoire(valeur, libelle);
    if (manque != null) return manque;
    final nombre = lireNombre(valeur!);
    if (nombre == null || nombre < 0) return 'Saisissez un nombre valide.';
    return null;
  }

  /// Accepte « 184 320 », « 42,30 » et « 42.30 ».
  static double? lireNombre(String texte) {
    final propre = texte.replaceAll(RegExp(r'[\s\u00A0\u202F]'), '').replaceAll(',', '.');
    return double.tryParse(propre);
  }
}
