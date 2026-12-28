import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_icons.dart';
import '../../core/utils/identifiants.dart';
import '../../core/utils/validateurs.dart';
import '../../models/bon_carburant.dart';
import '../../models/conducteur.dart';
import '../../models/enums.dart';
import '../../models/station.dart';
import '../../models/vehicule.dart';
import '../../repositories/bon_repository.dart';
import '../../services/app_services.dart';
import '../../services/controles_bon.dart';
import '../../services/droits.dart';
import '../../services/ocr/ticket_lu.dart';
import '../../widgets/boutons.dart';
import '../../widgets/champs.dart';
import '../../widgets/dialogues.dart';
import 'bon_detail_screen.dart';
import 'photo_ticket.dart';
import 'saisie_bon.dart';

/// Vérification d'un ticket scanné, saisie manuelle ou modification : un seul
/// formulaire, avec les mêmes contrôles dans les trois cas.
class BonFormScreen extends StatefulWidget {
  const BonFormScreen({this.bon, this.image, this.ticket, super.key});

  final BonCarburant? bon;
  final Uint8List? image;
  final TicketLu? ticket;

  @override
  State<BonFormScreen> createState() => _BonFormScreenState();
}

class _BonFormScreenState extends State<BonFormScreen> {
  final _formulaire = GlobalKey<FormState>();
  final _saisie = SaisieBon();
  late final AppServices _services = Services.of(context);
  late final String _id = widget.bon?.id ?? nouvelIdentifiant();

  List<Vehicule> _vehicules = [];
  List<Conducteur> _conducteurs = [];
  List<Station> _stations = [];
  List<AnomalieBon> _anomalies = [];
  Timer? _attenteControle;
  bool _pret = false;
  bool _enCours = false;

  bool get _gestion => _services.session.peut(Permission.voirToutLaFlotte);

  @override
  void initState() {
    super.initState();
    _preparer();
  }

  @override
  void dispose() {
    _attenteControle?.cancel();
    _saisie.liberer();
    super.dispose();
  }

  Future<void> _preparer() async {
    final vehicules = await _services.vehicules.lister();
    final conducteurs = await _services.conducteurs.lister(actifsSeulement: true);
    final stations = await _services.stations.lister(activesSeulement: true);
    if (!mounted) return;
    setState(() {
      _vehicules = vehicules;
      _conducteurs = conducteurs;
      _stations = stations;
      if (!_gestion) _saisie.conducteur = conducteurs.firstOrNull;
      if (widget.bon case final bon?) {
        _saisie.remplirDepuisBon(
          bon,
          vehicules: vehicules,
          conducteurs: conducteurs,
          stations: stations,
        );
      } else if (widget.ticket case final ticket?) {
        _saisie.remplirDepuisTicket(
          ticket,
          vehicules: vehicules,
          conducteurs: conducteurs,
          stations: stations,
          conducteurImpose: _gestion ? null : conducteurs.firstOrNull,
        );
      }
      _pret = true;
    });
    await _controler();
  }

  /// Note qu'un champ a été revu, puis relance les contrôles après une pause.
  void _modifier(ChampBon champ, [VoidCallback? action]) {
    setState(() {
      action?.call();
      _saisie.aVerifier.remove(champ);
    });
    _attenteControle?.cancel();
    _attenteControle = Timer(const Duration(milliseconds: 350), _controler);
  }

  BonCarburant? _construire() => _saisie.construire(
    id: _id,
    auteurId: _services.session.moi.id,
    source: widget.ticket == null ? SourceBon.manuel : SourceBon.scan,
    ancien: widget.bon,
  );

  Future<void> _controler() async {
    final bon = _construire();
    final anomalies = bon == null ? <AnomalieBon>[] : await _services.bons.controler(bon);
    if (mounted) setState(() => _anomalies = anomalies);
  }

  Signalement? _signalement(ChampBon champ) {
    final concernees = _anomalies.where((a) => a.champ == champ);
    final bloquante = concernees.where((a) => a.bloquante).firstOrNull;
    if (bloquante != null) return Signalement.erreur(bloquante.message);
    if (_saisie.aVerifier[champ] case final message?) return Signalement.incertain(message);
    final avertissement = concernees.firstOrNull;
    return avertissement == null ? null : Signalement.incertain(avertissement.message);
  }

  Future<void> _enregistrer({required bool soumettre}) async {
    FocusScope.of(context).unfocus();
    if (!_formulaire.currentState!.validate()) {
      afficherErreur(context, 'Complétez les champs signalés en rouge.');
      return;
    }
    final bon = _construire();
    if (bon == null) return;

    if (soumettre && _saisie.aVerifier.isNotEmpty) {
      final nombre = _saisie.aVerifier.length;
      final accord = await confirmer(
        context,
        titre: nombre == 1 ? '1 champ à vérifier' : '$nombre champs à vérifier',
        message: 'Avez-vous comparé les champs signalés en orange avec le ticket ?',
        action: 'Oui, soumettre',
      );
      if (!accord || !mounted) return;
    }

    setState(() => _enCours = true);
    try {
      await _services.bons.enregistrer(bon, soumettre: soumettre, image: widget.image);
      if (!mounted) return;
      afficherSucces(
        context,
        soumettre ? 'Bon ${bon.numeroBon} soumis pour validation.' : 'Brouillon enregistré.',
      );
      if (widget.bon == null) {
        await Navigator.pushReplacement(
          context,
          MaterialPageRoute<void>(builder: (_) => BonDetailScreen(id: _id)),
        );
      } else {
        Navigator.pop(context);
      }
    } on BonRefuse catch (e) {
      if (!mounted) return;
      setState(() {
        _enCours = false;
        _anomalies = e.anomalies;
      });
      afficherErreur(context, e);
    } on Object catch (e) {
      if (!mounted) return;
      setState(() => _enCours = false);
      afficherErreur(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.bon != null
              ? 'Modifier le bon'
              : widget.ticket != null
              ? 'Vérifier le ticket'
              : 'Saisie manuelle',
        ),
      ),
      body: !_pret
          ? const Center(child: CircularProgressIndicator(strokeWidth: 2.6))
          : Form(
              key: _formulaire,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                children: [
                  if (widget.image case final image?) ...[
                    BandeauTicket(
                      image: image,
                      ticket: widget.ticket,
                      restants: _saisie.aVerifier.length,
                    ),
                    const SizedBox(height: 22),
                  ],
                  if (!_gestion && _conducteurs.isEmpty) const _AucuneFiche(),
                  ..._champs(),
                  const SizedBox(height: 6),
                  BoutonPrincipal(
                    texte: 'Soumettre pour validation',
                    icone: AppIcons.envoyer,
                    enCours: _enCours,
                    onPressed: () => _enregistrer(soumettre: true),
                  ),
                  const SizedBox(height: 10),
                  BoutonSecondaire(
                    texte: 'Enregistrer en brouillon',
                    icone: AppIcons.brouillon,
                    onPressed: _enCours ? null : () => _enregistrer(soumettre: false),
                  ),
                ],
              ),
            ),
    );
  }

  List<Widget> _champs() => [
    ChampTexte(
      libelle: 'Numéro du bon',
      controleur: _saisie.numero,
      indice: 'BC-2026-0001',
      majuscules: TextCapitalization.characters,
      signalement: _signalement(ChampBon.numero),
      validateur: (v) => Validateurs.obligatoire(v, 'Le numéro du bon'),
      onChange: (_) => _modifier(ChampBon.numero),
    ),
    ChampDate(
      libelle: 'Date et heure',
      valeur: _saisie.date,
      avecHeure: true,
      signalement: _signalement(ChampBon.date),
      onChange: (d) => _modifier(ChampBon.date, () => _saisie.date = d),
    ),
    ChampChoix<Station>(
      libelle: 'Station',
      valeur: _saisie.station,
      options: _stations,
      afficher: (s) => s.nom,
      detail: (s) => s.ville,
      signalement: _signalement(ChampBon.station),
      onChange: (s) => _modifier(ChampBon.station, () => _saisie.station = s),
    ),
    ChampChoix<Vehicule>(
      libelle: 'Véhicule',
      valeur: _saisie.vehicule,
      options: _vehicules,
      afficher: (v) => '${v.immatriculation}, ${v.libelle}',
      signalement: _signalement(ChampBon.vehicule),
      onChange: (v) => _modifier(ChampBon.vehicule, () {
        _saisie.vehicule = v;
        _saisie.carburant ??= v?.carburant;
      }),
    ),
    ChampChoix<Conducteur>(
      libelle: 'Conducteur',
      valeur: _saisie.conducteur,
      options: _conducteurs,
      afficher: (c) => c.nomComplet,
      actif: _gestion,
      signalement: _signalement(ChampBon.conducteur),
      onChange: (c) => _modifier(ChampBon.conducteur, () => _saisie.conducteur = c),
    ),
    ChampTexte.nombre(
      libelle: 'Kilométrage',
      controleur: _saisie.kilometrage,
      unite: 'km',
      signalement: _signalement(ChampBon.kilometrage),
      validateur: (v) => Validateurs.nombrePositif(v, 'Le kilométrage'),
      onChange: (_) => _modifier(ChampBon.kilometrage),
    ),
    ChampChoix<TypeCarburant>(
      libelle: 'Carburant',
      valeur: _saisie.carburant,
      options: TypeCarburant.values,
      afficher: (c) => c.libelle,
      signalement: _signalement(ChampBon.carburant),
      onChange: (c) => _modifier(ChampBon.carburant, () => _saisie.carburant = c),
    ),
    Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: ChampTexte.nombre(
            libelle: 'Quantité',
            controleur: _saisie.litres,
            unite: 'L',
            signalement: _signalement(ChampBon.litres),
            validateur: (v) => Validateurs.nombrePositif(v, 'La quantité'),
            onChange: (_) => _modifier(ChampBon.litres, _saisie.actualiserMontant),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ChampTexte.nombre(
            libelle: 'Prix unitaire',
            controleur: _saisie.prix,
            unite: 'FCFA/L',
            signalement: _signalement(ChampBon.prix),
            validateur: (v) => Validateurs.nombrePositif(v, 'Le prix'),
            onChange: (_) => _modifier(ChampBon.prix, _saisie.actualiserMontant),
          ),
        ),
      ],
    ),
    ChampTexte.nombre(
      libelle: 'Montant total',
      controleur: _saisie.montant,
      unite: 'FCFA',
      action: TextInputAction.done,
      signalement: _signalement(ChampBon.montant),
      validateur: (v) => Validateurs.nombrePositif(v, 'Le montant'),
      onChange: (_) => _modifier(ChampBon.montant, () => _saisie.montantAutomatique = false),
    ),
  ];
}

class _AucuneFiche extends StatelessWidget {
  const _AucuneFiche();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.orangePale,
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Text(
        'Votre fiche conducteur est inactive ou n’a pas encore été reçue. Connectez-vous à '
        'Internet, puis contactez votre gestionnaire si le problème persiste.',
      ),
    );
  }
}
