import 'package:flutter/material.dart';

import '../core/theme/app_icons.dart';

/// Bouton flottant d'ajout. Une étiquette unique évite les conflits
/// d'animation entre les onglets, qui en ont chacun un.
class BoutonAjout extends StatelessWidget {
  const BoutonAjout({required this.texte, required this.onTap, super.key});

  final String texte;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton.extended(
      heroTag: 'ajout-$texte',
      onPressed: onTap,
      elevation: 2,
      backgroundColor: Theme.of(context).colorScheme.primary,
      foregroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      icon: const Icon(AppIcons.ajouter, size: 20),
      label: Text(texte),
    );
  }
}
