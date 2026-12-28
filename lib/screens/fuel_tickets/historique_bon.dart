import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_icons.dart';
import '../../core/utils/formats.dart';
import '../../models/enums.dart';
import '../../models/historique_validation.dart';
import '../../widgets/carte.dart';

/// Toutes les étapes d'un bon, de la plus récente à la plus ancienne.
class HistoriqueBon extends StatelessWidget {
  const HistoriqueBon(this.etapes, {super.key});

  final List<HistoriqueValidation> etapes;

  static (IconData, Color) _style(ActionHistorique action) => switch (action) {
    ActionHistorique.creation => (AppIcons.ajouter, AppColors.texteSecondaire),
    ActionHistorique.soumission => (AppIcons.envoyer, AppColors.bleu),
    ActionHistorique.modification => (AppIcons.modifier, AppColors.bleu),
    ActionHistorique.validation => (AppIcons.valide, AppColors.vert),
    ActionHistorique.rejet => (AppIcons.rejete, AppColors.rouge),
    ActionHistorique.suppression => (AppIcons.supprimer, AppColors.rouge),
    ActionHistorique.conflit => (AppIcons.alerte, AppColors.orangeTexte),
  };

  @override
  Widget build(BuildContext context) {
    if (etapes.isEmpty) return const Carte(child: Text('Aucune étape enregistrée.'));
    final textes = Theme.of(context).textTheme;
    return Carte(
      child: Column(
        children: [
          for (final (i, etape) in etapes.indexed)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : 18),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(_style(etape.action).$1, size: 18, color: _style(etape.action).$2),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(etape.action.libelle, style: textes.titleSmall),
                        const SizedBox(height: 2),
                        Text(
                          '${etape.auteurNom}, ${Formats.dateHeure(etape.dateAction)}',
                          style: textes.bodySmall,
                        ),
                        if (etape.commentaire != null) ...[
                          const SizedBox(height: 5),
                          Text(etape.commentaire!, style: textes.bodyMedium),
                        ],
                        for (final c in etape.changements)
                          Padding(
                            padding: const EdgeInsets.only(top: 5),
                            child: Text(
                              '${c.champ} : ${c.avant} → ${c.apres}',
                              style: textes.bodySmall?.copyWith(color: AppColors.texte),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
