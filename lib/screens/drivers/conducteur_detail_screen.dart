import 'package:flutter/material.dart';

import '../../core/theme/app_icons.dart';
import '../../models/affectation.dart';
import '../../models/bon_carburant.dart';
import '../../models/conducteur.dart';
import '../../repositories/filtre_bons.dart';
import '../../services/app_services.dart';
import '../../services/droits.dart';
import '../../widgets/badges.dart';
import '../../widgets/boutons.dart';
import '../../widgets/carte.dart';
import '../../widgets/carte_bon.dart';
import '../../widgets/dialogues.dart';
import '../../widgets/etats.dart';
import '../../widgets/historique_affectations.dart';
import '../../widgets/image_stockee.dart';
import 'affectation_sheet.dart';
import 'conducteur_form_screen.dart';

class _Fiche {
  const _Fiche(this.conducteur, this.affectations, this.bons);

  final Conducteur? conducteur;
  final List<AffectationDetaillee> affectations;
  final List<BonDetaille> bons;
}

class ConducteurDetailScreen extends StatelessWidget {
  const ConducteurDetailScreen({required this.id, super.key});

  final String id;

  static Future<void> ouvrir(BuildContext context, String id) => Navigator.push(
    context,
    MaterialPageRoute<void>(builder: (_) => ConducteurDetailScreen(id: id)),
  );

  Future<_Fiche> _charger(AppServices s) async => _Fiche(
    await s.conducteurs.parId(id),
    await s.affectations.lister(conducteurId: id),
    await s.bons.lister(FiltreBons(conducteurId: id)),
  );

  Future<void> _basculer(BuildContext context, Conducteur conducteur) async {
    final activer = !conducteur.actif;
    final accord = await confirmer(
      context,
      titre: activer ? 'Réactiver ce conducteur ?' : 'Désactiver ce conducteur ?',
      message: activer
          ? 'Il pourra de nouveau être affecté à un véhicule.'
          : 'Ses affectations en cours prendront fin et ses nouveaux bons seront refusés. '
                'Son historique est conservé.',
      action: activer ? 'Réactiver' : 'Désactiver',
      destructif: !activer,
    );
    if (!accord || !context.mounted) return;
    try {
      await Services.of(context).conducteurs.changerActif(conducteur, actif: activer);
      if (!context.mounted) return;
      afficherSucces(context, activer ? 'Conducteur réactivé.' : 'Conducteur désactivé.');
    } on Object catch (e) {
      if (context.mounted) afficherErreur(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gestion = Services.of(context).session.peut(Permission.gererFlotte);
    return Chargeur<_Fiche>(
      charger: _charger,
      construire: (context, fiche) {
        final c = fiche.conducteur;
        if (c == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const EtatVide(
              icone: AppIcons.conducteur,
              titre: 'Conducteur introuvable',
              message: 'Sa fiche a peut-être été supprimée sur un autre appareil.',
            ),
          );
        }
        return Scaffold(
          appBar: AppBar(
            title: const Text('Conducteur'),
            actions: [
              if (gestion) ...[
                IconButton(
                  tooltip: 'Modifier',
                  onPressed: () => ConducteurFormScreen.ouvrir(context, c),
                  icon: const Icon(AppIcons.modifier, size: 20),
                ),
                IconButton(
                  tooltip: c.actif ? 'Désactiver' : 'Réactiver',
                  onPressed: () => _basculer(context, c),
                  icon: Icon(c.actif ? AppIcons.interdit : AppIcons.restaurer, size: 20),
                ),
              ],
              const SizedBox(width: 8),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: _contenu(context, c, fiche, gestion: gestion),
          ),
        );
      },
    );
  }

  List<Widget> _contenu(BuildContext context, Conducteur c, _Fiche fiche, {required bool gestion}) {
    final textes = Theme.of(context).textTheme;
    return [
      Row(
        children: [
          Vignette(icone: AppIcons.conducteur, photo: c.photo, taille: 64),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(c.nomComplet, style: textes.headlineSmall),
                const SizedBox(height: 7),
                Row(
                  children: [
                    Pastille.actif(actif: c.actif),
                    if (c.demo) ...[const SizedBox(width: 6), Pastille.demo()],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      const TitreSection('Coordonnées'),
      Carte(
        marge: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        child: Column(
          children: [
            LigneInfo('Téléphone', c.telephone, icone: AppIcons.telephone),
            const Divider(),
            LigneInfo('Email', c.email, icone: AppIcons.email),
            const Divider(),
            LigneInfo('Permis', c.numeroPermis, icone: AppIcons.permis),
            const Divider(),
            LigneInfo('Compte', c.userId == null ? 'Aucun' : 'Inscrit', icone: AppIcons.bouclier),
          ],
        ),
      ),
      const TitreSection('Affectations'),
      if (gestion && c.actif) ...[
        BoutonSecondaire(
          texte: 'Affecter un véhicule',
          icone: AppIcons.lien,
          onPressed: () => AffectationSheet.pourConducteur(context, c),
        ),
        const SizedBox(height: 12),
      ],
      HistoriqueAffectations(
        fiche.affectations,
        titre: (a) => '${a.immatriculation}, ${a.vehicule}',
        vide: 'Ce conducteur n’a encore reçu aucun véhicule.',
      ),
      TitreSection('Bons de carburant (${fiche.bons.length})'),
      if (fiche.bons.isEmpty)
        const Carte(child: Text('Aucun bon enregistré par ce conducteur.'))
      else
        for (final bon in fiche.bons) CarteBon(bon),
    ];
  }
}
