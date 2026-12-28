import '../../core/utils/normalisation.dart';
import '../../models/enums.dart';
import '../controles_bon.dart';
import 'element_texte.dart';
import 'libelles_ticket.dart';
import 'nombres_ticket.dart';
import 'ticket_lu.dart';

/// Transforme le texte lu par l'OCR en informations de ravitaillement.
///
/// Pour chaque champ : on cherche d'abord son libellé, puis sa forme (une
/// plaque, une date…). Une valeur trouvée sans libellé est « incertaine ».
class AnalyseurTicket {
  AnalyseurTicket._(this._lignes);

  factory AnalyseurTicket.depuisElements(List<ElementTexte> elements) =>
      AnalyseurTicket.depuisLignes(reconstituerLignes(elements));

  factory AnalyseurTicket.depuisLignes(List<String> lignes) =>
      AnalyseurTicket._(lignes.map(analyserLigne).toList());

  final List<LigneTicket> _lignes;

  static final RegExp _formeNumero = RegExp(
    r'\b([A-Z]{2,4})\s*[-–—]?\s*(\d{4})\s*[-–—]\s*([0-9OIL]{3,6})\b',
  );
  static final RegExp _formePlaque = RegExp(
    r'\b([A-Z0-9]{2})\s*[-–—. ]?\s*([0-9OISBZ]{3,4})\s*[-–—. ]?\s*([A-Z0-9]{1,2})\b',
  );
  static final RegExp _formeDate = RegExp(
    r'\b([0-9OIl]{1,2})\s*[/.\-]\s*([0-9OIl]{1,2})\s*[/.\-]\s*([0-9OIl]{4}|[0-9OIl]{2})\b',
  );
  static final RegExp _formeHeure = RegExp(r'\b(\d{1,2})\s*[:hH]\s*(\d{2})\b');

  TicketLu analyser() {
    var litres = _litres();
    var prix = _entier(Rubrique.prix, 50, 5000);
    var montant = _montant();

    final l = litres.valeur;
    final p = prix.valeur;
    final m = montant.valeur;
    if (l != null && p != null && m != null) {
      // Le montant sert de preuve : s'il ne tombe pas juste, une des trois
      // valeurs a été mal lue et l'utilisateur doit toutes les vérifier.
      if (!ControlesBon.montantCoherent(litres: l, prixUnitaire: p, montant: m)) {
        litres = litres.douteux();
        prix = prix.douteux();
        montant = montant.douteux();
      }
    } else if (l != null && p != null) {
      montant = ChampLu((l * p).round(), Confiance.incertain);
    } else if (l != null && m != null && l > 0) {
      prix = ChampLu((m / l).round(), Confiance.incertain);
    } else if (p != null && m != null && p > 0) {
      litres = ChampLu(double.parse((m / p).toStringAsFixed(2)), Confiance.incertain);
    }

    return TicketLu(
      lignes: _lignes.map((l) => l.texte).toList(),
      station: _station(),
      dateHeure: _dateHeure(),
      numeroBon: _numeroBon(),
      vehicule: _texte(Rubrique.vehicule),
      immatriculation: _plaque(),
      conducteur: _texte(Rubrique.conducteur),
      kilometrage: _entier(Rubrique.kilometrage, 1, 3000000),
      carburant: _carburant(),
      litres: litres,
      prixUnitaire: prix,
      montant: montant,
    );
  }

  /// Valeurs candidates pour une rubrique : celle de la ligne, ou celle de la
  /// ligne suivante si l'OCR a décalé la valeur.
  Iterable<ChampLu<String>> _candidats(Rubrique rubrique) sync* {
    for (var i = 0; i < _lignes.length; i++) {
      if (_lignes[i].rubrique != rubrique) continue;
      if (_lignes[i].valeur.isNotEmpty) {
        yield ChampLu(_lignes[i].valeur, Confiance.reconnu);
      } else if (i + 1 < _lignes.length && _lignes[i + 1].rubrique == null) {
        yield ChampLu(_lignes[i + 1].texte, Confiance.incertain);
      }
    }
  }

  /// Lignes utilisables sans libellé reconnu.
  Iterable<String> get _lignesLibres =>
      _lignes.where((l) => l.rubrique != Rubrique.ignoree).map((l) => l.texte);

  ChampLu<String> _texte(Rubrique rubrique) {
    for (final candidat in _candidats(rubrique)) {
      final texte = candidat.valeur!;
      if (RegExp('[A-Za-zÀ-ÿ]{2}').hasMatch(texte)) return candidat;
    }
    return const ChampLu.absent();
  }

  ChampLu<int> _entier(Rubrique rubrique, int minimum, int maximum) {
    for (final candidat in _candidats(rubrique)) {
      final valeur = lireEntier(candidat.valeur!);
      if (valeur != null && valeur >= minimum && valeur <= maximum) {
        return ChampLu(valeur, candidat.confiance);
      }
    }
    // À défaut de libellé, l'unité suffit : « 184 320 km », « 755 FCFA/L ».
    final unite = switch (rubrique) {
      Rubrique.kilometrage => RegExp(r'([\dOIl][\dOIl .]*)\s*KM\b', caseSensitive: false),
      Rubrique.prix => RegExp(r'([\dOIl][\dOIl .]*)\s*(F\s?CFA|F)\s*/\s*L', caseSensitive: false),
      _ => null,
    };
    if (unite != null) {
      for (final ligne in _lignesLibres) {
        final valeur = lireEntier(unite.firstMatch(ligne)?[1] ?? '');
        if (valeur != null && valeur >= minimum && valeur <= maximum) {
          return ChampLu(valeur, Confiance.incertain);
        }
      }
    }
    return const ChampLu.absent();
  }

  ChampLu<double> _litres() {
    for (final candidat in _candidats(Rubrique.quantite)) {
      final valeur = lireDecimal(candidat.valeur!);
      if (valeur != null && valeur > 0 && valeur < 2000) {
        return ChampLu(valeur, candidat.confiance);
      }
    }
    final forme = RegExp(r'(\d[\d ]*[.,]\d{1,3})\s*(L|LITRES?)\b', caseSensitive: false);
    for (final ligne in _lignesLibres) {
      final valeur = lireDecimal(forme.firstMatch(ligne)?[1] ?? '');
      if (valeur != null && valeur > 0) return ChampLu(valeur, Confiance.incertain);
    }
    return const ChampLu.absent();
  }

  /// Le plus grand total imprimé : un ticket peut porter un sous-total.
  ChampLu<int> _montant() {
    ChampLu<int> meilleur = const ChampLu.absent();
    for (final candidat in _candidats(Rubrique.montant)) {
      final valeur = lireEntier(candidat.valeur!);
      if (valeur != null && valeur > (meilleur.valeur ?? 99)) {
        meilleur = ChampLu(valeur, candidat.confiance);
      }
    }
    return meilleur;
  }

  ChampLu<String> _numeroBon() {
    String mettreEnForme(RegExpMatch m) =>
        '${m[1]}-${m[2]}-${corrigerChiffres(m[3]!.replaceAll('L', '1'))}';

    for (final candidat in _candidats(Rubrique.numeroBon)) {
      final cle = Normalisation.cle(candidat.valeur!);
      final forme = _formeNumero.firstMatch(cle);
      if (forme != null) return ChampLu(mettreEnForme(forme), candidat.confiance);
      // Autre format de numéro : on garde la valeur, à vérifier.
      if (RegExp(r'\d{3}').hasMatch(cle)) return ChampLu(cle, Confiance.incertain);
    }
    for (final ligne in _lignesLibres) {
      final forme = _formeNumero.firstMatch(Normalisation.cle(ligne));
      if (forme != null) return ChampLu(mettreEnForme(forme), Confiance.incertain);
    }
    return const ChampLu.absent();
  }

  ChampLu<String> _plaque() {
    String? lire(String texte) {
      final forme = _formePlaque.firstMatch(Normalisation.cle(texte));
      if (forme == null) return null;
      String lettres(String t) =>
          t.replaceAll('0', 'O').replaceAll('1', 'I').replaceAll('8', 'B').replaceAll('5', 'S');
      return '${lettres(forme[1]!)}-${corrigerChiffres(forme[2]!)}-${lettres(forme[3]!)}';
    }

    for (final candidat in _candidats(Rubrique.plaque)) {
      final plaque = lire(candidat.valeur!);
      if (plaque != null) return ChampLu(plaque, candidat.confiance);
    }
    // Sans libellé, on n'accepte qu'une plaque écrite avec ses tirets.
    final stricte = RegExp(r'\b[A-Z]{2}\s?-\s?\d{3,4}\s?-\s?[A-Z]{1,2}\b');
    for (final ligne in _lignesLibres) {
      final trouve = stricte.firstMatch(Normalisation.cle(ligne));
      if (trouve != null) return ChampLu(lire(trouve[0]!)!, Confiance.incertain);
    }
    return const ChampLu.absent();
  }

  ChampLu<DateTime> _dateHeure() {
    for (var i = 0; i < _lignes.length; i++) {
      final date = _formeDate.firstMatch(_lignes[i].texte);
      if (date == null) continue;
      final jour = int.parse(corrigerChiffres(date[1]!));
      final mois = int.parse(corrigerChiffres(date[2]!));
      var annee = int.parse(corrigerChiffres(date[3]!));
      if (annee < 100) annee += 2000;
      if (mois < 1 || mois > 12 || jour < 1 || annee < 2000 || annee > 2100) continue;
      if (jour > DateTime(annee, mois + 1, 0).day) continue;

      // L'heure suit la date, ou figure sur une des deux lignes voisines.
      final voisines = [
        _lignes[i].texte.substring(date.end),
        if (i + 1 < _lignes.length) _lignes[i + 1].texte,
        for (final h in _candidats(Rubrique.heure)) h.valeur!,
      ];
      for (final texte in voisines) {
        final heure = _formeHeure.firstMatch(texte);
        if (heure == null) continue;
        final h = int.parse(heure[1]!);
        final m = int.parse(heure[2]!);
        if (h < 24 && m < 60) {
          return ChampLu(DateTime(annee, mois, jour, h, m), Confiance.reconnu);
        }
      }
      return ChampLu(DateTime(annee, mois, jour), Confiance.incertain);
    }
    return const ChampLu.absent();
  }

  ChampLu<TypeCarburant> _carburant() {
    TypeCarburant? lire(String texte) {
      final cle = corrigerLettres(Normalisation.cle(texte));
      if (RegExp(r'GAS\s?-?OIL|GAZOLE|GAZOIL|DIESEL').hasMatch(cle)) return TypeCarburant.gasoil;
      if (RegExp('SUPER|SANS PLOMB|ESSENCE').hasMatch(cle)) return TypeCarburant.superSansPlomb;
      if (Normalisation.similarite(cle, 'GASOIL') >= 0.66) return TypeCarburant.gasoil;
      return null;
    }

    for (final candidat in _candidats(Rubrique.carburant)) {
      final type = lire(candidat.valeur!);
      if (type != null) return ChampLu(type, candidat.confiance);
    }
    for (final ligne in _lignesLibres) {
      final type = lire(ligne);
      if (type != null) return ChampLu(type, Confiance.incertain);
    }
    return const ChampLu.absent();
  }

  /// « GAS0IL » → « GASOIL » : dans un mot, les chiffres sont des lettres.
  static String corrigerLettres(String cle) =>
      cle.replaceAll('0', 'O').replaceAll('1', 'I').replaceAll('5', 'S');

  /// Le nom de la station figure en tête du ticket.
  ChampLu<String> _station() {
    for (final ligne in _lignes.take(5)) {
      final cle = Normalisation.cle(ligne.texte);
      if (cle.startsWith('STATION') || ligne.rubrique == Rubrique.station) {
        return ChampLu(ligne.texte, Confiance.reconnu);
      }
    }
    for (final ligne in _lignes.take(2)) {
      if (ligne.rubrique == null && RegExp('[A-Za-z]{4}').hasMatch(ligne.texte)) {
        return ChampLu(ligne.texte, Confiance.incertain);
      }
    }
    return const ChampLu.absent();
  }
}
