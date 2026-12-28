import 'package:flutter/widgets.dart';

import '../../core/utils/validateurs.dart';
import '../../models/bon_carburant.dart';
import '../../models/conducteur.dart';
import '../../models/enums.dart';
import '../../models/station.dart';
import '../../models/suivi.dart';
import '../../models/vehicule.dart';
import '../../services/controles_bon.dart';
import '../../services/ocr/rapprochement.dart';
import '../../services/ocr/ticket_lu.dart';

/// Contenu du formulaire d'un bon, séparé de son affichage.
///
/// Garde aussi la liste des champs que l'OCR n'a pas lus avec certitude : ils
/// restent signalés tant que l'utilisateur ne les a pas modifiés.
class SaisieBon {
  final numero = TextEditingController();
  final kilometrage = TextEditingController();
  final litres = TextEditingController();
  final prix = TextEditingController();
  final montant = TextEditingController();

  DateTime? date;
  Vehicule? vehicule;
  Conducteur? conducteur;
  Station? station;
  TypeCarburant? carburant;

  final Map<ChampBon, String> aVerifier = {};

  /// Le montant suit litres × prix tant qu'il n'a pas été saisi lui-même.
  bool montantAutomatique = true;

  void liberer() {
    for (final c in [numero, kilometrage, litres, prix, montant]) {
      c.dispose();
    }
  }

  void remplirDepuisBon(
    BonCarburant bon, {
    required List<Vehicule> vehicules,
    required List<Conducteur> conducteurs,
    required List<Station> stations,
  }) {
    numero.text = bon.numeroBon;
    kilometrage.text = '${bon.kilometrage}';
    litres.text = _decimal(bon.litres);
    prix.text = '${bon.prixUnitaire}';
    montant.text = '${bon.montant}';
    montantAutomatique = false;
    date = bon.dateHeure;
    carburant = bon.typeCarburant;
    vehicule = vehicules.where((v) => v.id == bon.vehiculeId).firstOrNull;
    conducteur = conducteurs.where((c) => c.id == bon.conducteurId).firstOrNull;
    station = stations.where((s) => s.id == bon.stationId).firstOrNull;
  }

  /// [conducteurImpose] : un conducteur saisit toujours à son propre nom.
  void remplirDepuisTicket(
    TicketLu ticket, {
    required List<Vehicule> vehicules,
    required List<Conducteur> conducteurs,
    required List<Station> stations,
    Conducteur? conducteurImpose,
  }) {
    final v = Rapprochement.vehicule(ticket, vehicules);
    final c = Rapprochement.conducteur(ticket, conducteurs);
    final s = Rapprochement.station(ticket, stations);

    numero.text = ticket.numeroBon.valeur ?? '';
    kilometrage.text = '${ticket.kilometrage.valeur ?? ''}';
    litres.text = ticket.litres.valeur == null ? '' : _decimal(ticket.litres.valeur!);
    prix.text = '${ticket.prixUnitaire.valeur ?? ''}';
    montant.text = '${ticket.montant.valeur ?? ''}';
    montantAutomatique = ticket.montant.valeur == null;
    date = ticket.dateHeure.valeur;
    carburant = ticket.carburant.valeur;
    vehicule = v.valeur;
    station = s.valeur;
    conducteur = conducteurImpose ?? c.valeur;

    _signaler(ChampBon.numero, ticket.numeroBon);
    _signaler(ChampBon.date, ticket.dateHeure);
    _signaler(ChampBon.kilometrage, ticket.kilometrage);
    _signaler(ChampBon.carburant, ticket.carburant);
    _signaler(ChampBon.litres, ticket.litres);
    _signaler(ChampBon.prix, ticket.prixUnitaire);
    _signaler(ChampBon.montant, ticket.montant);
    _signalerFiche(ChampBon.vehicule, v, ticket.immatriculation.valeur);
    _signalerFiche(ChampBon.station, s, ticket.station.valeur);

    final nomLu = ticket.conducteur.valeur;
    if (conducteurImpose == null) {
      _signalerFiche(ChampBon.conducteur, c, nomLu);
    } else if (c.valeur?.id != conducteurImpose.id && nomLu != null) {
      aVerifier[ChampBon.conducteur] =
          'Le ticket indique « $nomLu » : le bon sera enregistré à votre nom.';
    }
  }

  void _signaler(ChampBon champ, ChampLu<Object> lu) {
    switch (lu.confiance) {
      case Confiance.reconnu:
        break;
      case Confiance.incertain:
        aVerifier[champ] = 'Lecture incertaine : comparez avec le ticket.';
      case Confiance.absent:
        aVerifier[champ] = 'Non reconnu sur le ticket : à compléter.';
    }
  }

  void _signalerFiche(ChampBon champ, ChampLu<Object> fiche, String? texteLu) {
    if (!fiche.aVerifier) return;
    if (texteLu == null) return _signaler(champ, fiche);
    aVerifier[champ] = fiche.valeur == null
        ? 'Le ticket indique « $texteLu », absent de vos fiches.'
        : 'Le ticket indique « $texteLu » : confirmez ce choix.';
  }

  /// Recalcule le montant quand les litres ou le prix changent.
  void actualiserMontant() {
    if (!montantAutomatique) return;
    final l = Validateurs.lireNombre(litres.text);
    final p = Validateurs.lireNombre(prix.text);
    montant.text = l == null || p == null ? '' : '${(l * p).round()}';
  }

  /// Bon correspondant à la saisie, ou `null` s'il manque une information.
  BonCarburant? construire({
    required String id,
    required String auteurId,
    required SourceBon source,
    BonCarburant? ancien,
  }) {
    final l = Validateurs.lireNombre(litres.text);
    final p = Validateurs.lireNombre(prix.text);
    final m = Validateurs.lireNombre(montant.text);
    final km = Validateurs.lireNombre(kilometrage.text);
    if (l == null || p == null || m == null || km == null) return null;
    if (l <= 0 || p <= 0 || m <= 0 || numero.text.trim().isEmpty) return null;
    if (date == null || vehicule == null || conducteur == null) return null;
    if (station == null || carburant == null) return null;
    return BonCarburant(
      id: id,
      numeroBon: numero.text.trim().toUpperCase(),
      dateHeure: date!,
      vehiculeId: vehicule!.id,
      conducteurId: conducteur!.id,
      stationId: station!.id,
      typeCarburant: carburant!,
      litres: l,
      prixUnitaire: p.round(),
      montant: m.round(),
      kilometrage: km.round(),
      source: ancien?.source ?? source,
      cheminImage: ancien?.cheminImage,
      auteurId: ancien?.auteurId ?? auteurId,
      suivi: ancien?.suivi ?? Suivi.nouveau(),
    );
  }

  static String _decimal(double valeur) {
    final texte = valeur == valeur.roundToDouble() ? '${valeur.round()}' : '$valeur';
    return texte.replaceAll('.', ',');
  }
}
