import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_icons.dart';
import '../screens/profile/synchronisation_screen.dart';
import '../services/app_services.dart';
import '../services/sync_service.dart';

/// Résumé en un mot de l'état de synchronisation.
(IconData, Color, String) resumeSync(EtatSync etat) {
  if (!etat.enLigne) {
    return (AppIcons.horsLigne, AppColors.texteSecondaire, 'Hors ligne');
  }
  if (etat.enCours) return (AppIcons.actualiser, AppColors.bleu, 'Synchronisation');
  if (etat.enEchec > 0 || etat.erreur != null) {
    return (AppIcons.nuageEchec, AppColors.rouge, 'Échec');
  }
  if (etat.enAttente > 0) {
    return (AppIcons.nuageAttente, AppColors.orangeTexte, '${etat.enAttente} en attente');
  }
  return (AppIcons.nuageOk, AppColors.vert, 'Synchronisé');
}

/// Bouton toujours visible qui indique si tout est bien partagé.
class BoutonSync extends StatelessWidget {
  const BoutonSync({this.surFondFonce = false, super.key});

  final bool surFondFonce;

  @override
  Widget build(BuildContext context) {
    final sync = Services.of(context).sync;
    return ListenableBuilder(
      listenable: sync,
      builder: (context, _) {
        final (icone, couleur, texte) = resumeSync(sync.etat);
        return Material(
          color: surFondFonce ? AppColors.marineClair : AppColors.champ,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const SynchronisationScreen()),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icone, size: 16, color: surFondFonce ? Colors.white : couleur),
                  const SizedBox(width: 7),
                  Text(
                    texte,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: surFondFonce ? Colors.white : AppColors.texte,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
