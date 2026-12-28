import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/formats.dart';
import '../models/bon_carburant.dart';
import '../screens/fuel_tickets/bon_detail_screen.dart';
import 'badges.dart';
import 'carte.dart';
import 'plaque.dart';

/// Résumé d'un bon dans les listes.
class CarteBon extends StatelessWidget {
  const CarteBon(this.detail, {super.key});

  final BonDetaille detail;

  @override
  Widget build(BuildContext context) {
    final bon = detail.bon;
    final textes = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Carte(
        marge: const EdgeInsets.all(14),
        onTap: () => BonDetailScreen.ouvrir(context, bon.id),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    bon.numeroBon,
                    style: textes.titleMedium,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Pastille.bon(bon.statut),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${detail.station}, ${Formats.dateHeure(bon.dateHeure)}',
              style: textes.bodySmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Flexible(child: Plaque(detail.immatriculation)),
                      const SizedBox(width: 9),
                      Flexible(
                        child: Text(
                          detail.conducteur,
                          style: textes.bodySmall?.copyWith(color: AppColors.texte),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 9),
                if (bon.demo) ...[Pastille.demo(), const SizedBox(width: 9)],
                IconeSync(bon.suivi.statutSync),
              ],
            ),
            const Padding(padding: EdgeInsets.symmetric(vertical: 11), child: Divider()),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${Formats.litres(bon.litres)}, ${bon.typeCarburant.libelle}',
                    style: textes.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 10),
                Text(Formats.fcfa(bon.montant), style: textes.titleMedium),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
