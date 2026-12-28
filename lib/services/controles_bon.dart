import '../core/constants/app_constants.dart';
import '../core/utils/formats.dart';
import '../models/bon_carburant.dart';
import '../models/conducteur.dart';
import '../models/enums.dart';
import '../models/vehicule.dart';

enum NiveauControle { bloquant, avertissement }

/// Champ du formulaire concerné, pour le mettre en évidence.
enum ChampBon {
  numero,
  date,
  vehicule,
  conducteur,
  station,
  carburant,
  litres,
  prix,
  montant,
  kilometrage,
}

class AnomalieBon {
  const AnomalieBon(this.champ, this.message, [this.niveau = NiveauControle.bloquant]);

  final ChampBon champ;
  final String message;
  final NiveauControle niveau;

  bool get bloquante => niveau == NiveauControle.bloquant;
}

/// Tout ce qu'il faut connaître pour juger un bon, déjà lu en base.
class ContexteControle {
  const ContexteControle({
    required this.vehicule,
    required this.conducteur,
    required this.maintenant,
    this.precedent,
    this.suivant,
    this.memeNumero,
    this.memesDonnees,
    this.doublonProbable,
    this.conducteurAffecte = true,
  });

  final Vehicule? vehicule;
  final Conducteur? conducteur;
  final DateTime maintenant;

  /// Pleins voisins du même véhicule, selon la date du ticket.
  final BonCarburant? precedent;
  final BonCarburant? suivant;

  final BonCarburant? memeNumero;
  final BonCarburant? memesDonnees;
  final BonCarburant? doublonProbable;
  final bool conducteurAffecte;
}

/// Règles métier appliquées à tous les bons, scannés ou saisis à la main.
/// Cette classe ne lit pas la base : elle est donc simple à tester.
abstract final class ControlesBon {
  static List<AnomalieBon> verifier(BonCarburant bon, ContexteControle contexte) {
    return [
      ..._doublons(contexte),
      ..._date(bon, contexte),
      ..._vehiculeEtConducteur(contexte),
      ..._montant(bon),
      if (contexte.vehicule case final vehicule?) ...[
        ..._carburant(bon, vehicule),
        ..._capacite(bon, vehicule),
        ..._kilometrage(bon, vehicule, contexte),
      ],
    ];
  }

  static bool montantCoherent({
    required double litres,
    required num prixUnitaire,
    required num montant,
  }) {
    final attendu = litres * prixUnitaire;
    final relative = attendu * AppConstants.toleranceMontantRelative;
    final tolerance = relative > AppConstants.toleranceMontantFcfa
        ? relative
        : AppConstants.toleranceMontantFcfa;
    return (attendu - montant).abs() <= tolerance;
  }

  static Iterable<AnomalieBon> _doublons(ContexteControle c) sync* {
    if (c.memeNumero case final autre?) {
      yield AnomalieBon(
        ChampBon.numero,
        'Le bon ${autre.numeroBon} est déjà enregistré '
        '(plein du ${Formats.date(autre.dateHeure)}).',
      );
    } else if (c.memesDonnees case final autre?) {
      yield AnomalieBon(
        ChampBon.numero,
        'Ce ticket semble déjà enregistré sous le numéro ${autre.numeroBon} : '
        'même véhicule, même heure, mêmes litres et même montant.',
      );
    } else if (c.doublonProbable case final autre?) {
      yield AnomalieBon(
        ChampBon.numero,
        'Doublon possible : le bon ${autre.numeroBon} porte le même montant '
        'pour ce véhicule, le même jour.',
        NiveauControle.avertissement,
      );
    }
  }

  static Iterable<AnomalieBon> _date(BonCarburant bon, ContexteControle c) sync* {
    if (bon.dateHeure.isAfter(c.maintenant.add(AppConstants.toleranceDateFuture))) {
      yield const AnomalieBon(ChampBon.date, 'La date du ticket est dans le futur.');
    }
  }

  static Iterable<AnomalieBon> _vehiculeEtConducteur(ContexteControle c) sync* {
    final vehicule = c.vehicule;
    if (vehicule == null || vehicule.archive || vehicule.suivi.supprimeLe != null) {
      yield const AnomalieBon(ChampBon.vehicule, "Ce véhicule n'existe pas ou est archivé.");
    } else if (vehicule.etat == EtatVehicule.immobilise) {
      yield const AnomalieBon(ChampBon.vehicule, 'Ce véhicule est immobilisé.');
    } else if (vehicule.etat == EtatVehicule.maintenance) {
      yield const AnomalieBon(
        ChampBon.vehicule,
        'Ce véhicule est en maintenance.',
        NiveauControle.avertissement,
      );
    }

    final conducteur = c.conducteur;
    if (conducteur == null || !conducteur.actif || conducteur.suivi.supprimeLe != null) {
      yield const AnomalieBon(ChampBon.conducteur, "Ce conducteur n'existe pas ou est inactif.");
    } else if (!c.conducteurAffecte) {
      yield AnomalieBon(
        ChampBon.conducteur,
        "${conducteur.nomComplet} n'était pas affecté à ce véhicule à cette date.",
        NiveauControle.avertissement,
      );
    }
  }

  static Iterable<AnomalieBon> _montant(BonCarburant bon) sync* {
    final coherent = montantCoherent(
      litres: bon.litres,
      prixUnitaire: bon.prixUnitaire,
      montant: bon.montant,
    );
    if (coherent) return;
    final attendu = bon.litres * bon.prixUnitaire;
    yield AnomalieBon(
      ChampBon.montant,
      'Le montant ne correspond pas : ${Formats.litres(bon.litres)} × '
      '${Formats.fcfa(bon.prixUnitaire)} = ${Formats.fcfa(attendu)}.',
    );
  }

  static Iterable<AnomalieBon> _carburant(BonCarburant bon, Vehicule vehicule) sync* {
    if (bon.typeCarburant != vehicule.carburant) {
      yield AnomalieBon(
        ChampBon.carburant,
        'Ce véhicule roule au ${vehicule.carburant.libelle.toLowerCase()}, '
        'pas au ${bon.typeCarburant.libelle.toLowerCase()}.',
      );
    }
  }

  static Iterable<AnomalieBon> _capacite(BonCarburant bon, Vehicule vehicule) sync* {
    if (bon.litres > vehicule.capaciteReservoir) {
      yield AnomalieBon(
        ChampBon.litres,
        'La quantité dépasse la capacité du réservoir '
        '(${Formats.capacite(vehicule.capaciteReservoir)}).',
      );
    }
  }

  static Iterable<AnomalieBon> _kilometrage(
    BonCarburant bon,
    Vehicule vehicule,
    ContexteControle c,
  ) sync* {
    var reference = c.precedent?.kilometrage ?? -1;
    // Le relevé du véhicule ne sert que s'il n'est pas plus récent que le ticket.
    if (!vehicule.kilometrageLe.isAfter(bon.dateHeure) && vehicule.kilometrage > reference) {
      reference = vehicule.kilometrage;
    }
    if (bon.kilometrage <= reference) {
      yield AnomalieBon(
        ChampBon.kilometrage,
        'Le kilométrage doit dépasser le précédent relevé '
        '(${Formats.kilometres(reference)}).',
      );
    }
    if (c.suivant case final suivant? when bon.kilometrage >= suivant.kilometrage) {
      yield AnomalieBon(
        ChampBon.kilometrage,
        'Le plein suivant, le ${Formats.date(suivant.dateHeure)}, indique déjà '
        '${Formats.kilometres(suivant.kilometrage)}.',
      );
    }
  }
}
