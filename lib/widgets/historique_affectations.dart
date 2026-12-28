import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_icons.dart';
import '../core/utils/formats.dart';
import '../models/affectation.dart';
import '../services/app_services.dart';
import '../services/droits.dart';
import 'carte.dart';
import 'dialogues.dart';

/// Périodes d'affectation, de la plus récente à la plus ancienne.
class HistoriqueAffectations extends StatelessWidget {
  const HistoriqueAffectations(
    this.affectations, {
    required this.titre,
    required this.vide,
    super.key,
  });

  final List<AffectationDetaillee> affectations;
  final String Function(AffectationDetaillee) titre;
  final String vide;

  Future<void> _terminer(BuildContext context, AffectationDetaillee a) async {
    final accord = await confirmer(
      context,
      titre: 'Mettre fin à l’affectation ?',
      message:
          '${a.conducteur} ne sera plus affecté au véhicule ${a.immatriculation}. '
          'La période reste dans l’historique.',
      action: 'Terminer',
    );
    if (!accord || !context.mounted) return;
    try {
      await Services.of(context).affectations.terminer(a.affectation);
      if (context.mounted) afficherSucces(context, 'Affectation terminée.');
    } on Object catch (e) {
      if (context.mounted) afficherErreur(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (affectations.isEmpty) return Carte(child: Text(vide));
    final textes = Theme.of(context).textTheme;
    final gestion = Services.of(context).session.peut(Permission.gererFlotte);
    return Carte(
      marge: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Column(
        children: [
          for (final (i, a) in affectations.indexed) ...[
            if (i > 0) const Divider(),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 11),
              child: Row(
                children: [
                  Icon(
                    a.affectation.enCours ? AppIcons.lien : AppIcons.historique,
                    size: 18,
                    color: a.affectation.enCours ? AppColors.vert : AppColors.texteSecondaire,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(titre(a), style: textes.titleSmall),
                        const SizedBox(height: 2),
                        Text(_periode(a.affectation), style: textes.bodySmall),
                      ],
                    ),
                  ),
                  if (a.affectation.enCours && gestion)
                    TextButton(
                      onPressed: () => _terminer(context, a),
                      child: const Text('Terminer'),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  static String _periode(Affectation a) {
    final debut = Formats.date(a.dateDebut);
    final fin = a.dateFin;
    return fin == null ? 'Depuis le $debut' : 'Du $debut au ${Formats.date(fin)}';
  }
}
