import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_icons.dart';
import '../../core/utils/formats.dart';
import '../../models/bon_carburant.dart';
import '../../models/enums.dart';
import '../../models/historique_validation.dart';
import '../../services/app_services.dart';
import '../../services/controles_bon.dart';
import '../../services/droits.dart';
import '../../widgets/badges.dart';
import '../../widgets/carte.dart';
import '../../widgets/dialogues.dart';
import '../../widgets/etats.dart';
import '../../widgets/image_stockee.dart';
import 'bon_form_screen.dart';
import 'decision_bon.dart';
import 'historique_bon.dart';
import 'photo_ticket.dart';
import 'recu.dart';

class _Fiche {
  const _Fiche(this.detail, this.historique, this.anomalies);

  final BonDetaille? detail;
  final List<HistoriqueValidation> historique;
  final List<AnomalieBon> anomalies;
}

/// Fiche complète d'un bon, présentée comme un reçu.
class BonDetailScreen extends StatelessWidget {
  const BonDetailScreen({required this.id, super.key});

  final String id;

  static Future<void> ouvrir(BuildContext context, String id) =>
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => BonDetailScreen(id: id)));

  Future<_Fiche> _charger(AppServices s) async {
    final detail = await s.bons.parId(id);
    if (detail == null) return const _Fiche(null, [], []);
    final aControler = detail.bon.statut != StatutBon.valide;
    return _Fiche(
      detail,
      await s.bons.historique(id),
      aControler ? await s.bons.controler(detail.bon) : const [],
    );
  }

  Future<void> _supprimer(BuildContext context, BonCarburant bon) async {
    final accord = await confirmer(
      context,
      titre: 'Supprimer ce bon ?',
      message:
          'Le bon ${bon.numeroBon} disparaîtra de toutes les listes, sur tous les appareils. '
          'Son numéro pourra être réutilisé.',
      action: 'Supprimer',
      destructif: true,
    );
    if (!accord || !context.mounted) return;
    final navigation = Navigator.of(context);
    try {
      await Services.of(context).bons.supprimer(bon);
      if (context.mounted) afficherSucces(context, 'Bon supprimé.');
      navigation.pop();
    } on Object catch (e) {
      if (context.mounted) afficherErreur(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = Services.of(context).session;
    return Chargeur<_Fiche>(
      charger: _charger,
      construire: (context, fiche) {
        final detail = fiche.detail;
        if (detail == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const EtatVide(
              icone: AppIcons.bon,
              titre: 'Bon introuvable',
              message: 'Il a été supprimé ou n’est plus accessible.',
            ),
          );
        }
        final bon = detail.bon;
        final aDecider = bon.statut == StatutBon.enAttente && session.peut(Permission.deciderBon);
        return Scaffold(
          appBar: AppBar(
            title: const Text('Bon de carburant'),
            actions: [
              if (bon.modifiable) ...[
                IconButton(
                  tooltip: 'Modifier',
                  icon: const Icon(AppIcons.modifier, size: 20),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(builder: (_) => BonFormScreen(bon: bon)),
                  ),
                ),
                IconButton(
                  tooltip: 'Supprimer',
                  icon: const Icon(AppIcons.supprimer, size: 20),
                  onPressed: () => _supprimer(context, bon),
                ),
              ],
              const SizedBox(width: 8),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: _contenu(context, detail, fiche),
          ),
          bottomNavigationBar: aDecider
              ? BarreDecision(bon: bon, auteurEstMoi: bon.auteurId == session.moi.id)
              : null,
        );
      },
    );
  }

  List<Widget> _contenu(BuildContext context, BonDetaille detail, _Fiche fiche) {
    final bon = detail.bon;
    return [
      Wrap(
        spacing: 6,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Pastille.bon(bon.statut),
          if (bon.demo) Pastille.demo(),
          PastilleSync(bon.suivi.statutSync),
        ],
      ),
      const SizedBox(height: 14),
      Recu(detail),
      if (bon.commentaireDecision case final commentaire?) ...[
        const SizedBox(height: 14),
        _Commentaire(commentaire, rejete: bon.statut == StatutBon.rejete),
      ],
      if (fiche.anomalies.isNotEmpty) ...[
        const TitreSection('Points à vérifier'),
        for (final anomalie in fiche.anomalies) _LigneAnomalie(anomalie),
      ],
      if (bon.cheminImage case final nom?) ...[
        const TitreSection('Photo du ticket'),
        Carte(
          marge: EdgeInsets.zero,
          child: SizedBox(
            height: 240,
            child: ImageStockee(
              nom,
              construire: (image) => Material(
                child: InkWell(
                  onTap: () => PhotoPleinEcran.ouvrir(context, image),
                  child: Image.memory(
                    image,
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                    width: double.infinity,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
      const TitreSection('Informations'),
      Carte(
        marge: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        child: Column(
          children: [
            LigneInfo('Origine', bon.source.libelle),
            const Divider(),
            LigneInfo('Créé le', Formats.dateHeure(bon.suivi.creeLe)),
            if (bon.decideLe case final date?) ...[
              const Divider(),
              LigneInfo('Décision', '${bon.decideParNom ?? ''}, ${Formats.dateHeure(date)}'),
            ],
          ],
        ),
      ),
      const TitreSection('Historique'),
      HistoriqueBon(fiche.historique),
    ];
  }
}

class _Commentaire extends StatelessWidget {
  const _Commentaire(this.texte, {required this.rejete});

  final String texte;
  final bool rejete;

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: rejete ? AppColors.rougePale : AppColors.vertPale,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            rejete ? 'Motif du rejet' : 'Commentaire de validation',
            style: textes.titleSmall?.copyWith(color: rejete ? AppColors.rouge : AppColors.vert),
          ),
          const SizedBox(height: 4),
          Text(texte, style: textes.bodyMedium),
        ],
      ),
    );
  }
}

class _LigneAnomalie extends StatelessWidget {
  const _LigneAnomalie(this.anomalie);

  final AnomalieBon anomalie;

  @override
  Widget build(BuildContext context) {
    final couleur = anomalie.bloquante ? AppColors.rouge : AppColors.orangeTexte;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: anomalie.bloquante ? AppColors.rougePale : AppColors.orangePale,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(anomalie.bloquante ? AppIcons.erreur : AppIcons.alerte, size: 17, color: couleur),
          const SizedBox(width: 10),
          Expanded(child: Text(anomalie.message)),
        ],
      ),
    );
  }
}
