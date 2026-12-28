import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';

/// Surface blanche standard de l'application.
class Carte extends StatelessWidget {
  const Carte({required this.child, this.onTap, this.marge = const EdgeInsets.all(16), super.key});

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets marge;

  @override
  Widget build(BuildContext context) {
    final forme = BorderRadius.circular(AppFormes.rayonCarte);
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: forme, boxShadow: AppFormes.ombre),
      child: Material(
        color: AppColors.carte,
        shape: RoundedRectangleBorder(
          borderRadius: forme,
          side: const BorderSide(color: AppColors.bordure),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: marge, child: child),
        ),
      ),
    );
  }
}

/// Titre de section, avec une action facultative à droite.
class TitreSection extends StatelessWidget {
  const TitreSection(this.titre, {this.action, this.onAction, super.key});

  final String titre;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 26, bottom: 10),
      child: Row(
        children: [
          Expanded(child: Text(titre, style: Theme.of(context).textTheme.titleLarge)),
          if (action != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 36),
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: Text(action!),
            ),
        ],
      ),
    );
  }
}

/// Ligne « libellé — valeur » des fiches détaillées.
class LigneInfo extends StatelessWidget {
  const LigneInfo(this.libelle, this.valeur, {this.icone, super.key});

  final String libelle;
  final String valeur;
  final IconData? icone;

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icone != null) ...[
            Icon(icone, size: 17, color: AppColors.texteSecondaire),
            const SizedBox(width: 10),
          ],
          Text(libelle, style: textes.bodyMedium?.copyWith(color: AppColors.texteSecondaire)),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              valeur.isEmpty ? 'Non renseigné' : valeur,
              textAlign: TextAlign.end,
              style: valeur.isEmpty
                  ? textes.bodyMedium?.copyWith(color: AppColors.texteSecondaire)
                  : textes.titleSmall?.copyWith(fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}
