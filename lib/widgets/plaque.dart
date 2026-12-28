import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// Immatriculation présentée comme une plaque : bande bleue et caractères
/// espacés. C'est ainsi que l'on repère un véhicule dans toute l'application.
class Plaque extends StatelessWidget {
  const Plaque(this.immatriculation, {this.grande = false, super.key});

  final String immatriculation;
  final bool grande;

  @override
  Widget build(BuildContext context) {
    final taille = grande ? 17.0 : 12.0;
    return Semantics(
      label: 'Immatriculation $immatriculation',
      excludeSemantics: true,
      // Se réduit plutôt que d'être coupée quand la place manque.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AppColors.carte,
            borderRadius: BorderRadius.circular(grande ? 6 : 4),
            border: Border.all(color: AppColors.marine, width: grande ? 1.6 : 1.1),
          ),
          child: IntrinsicHeight(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ColoredBox(
                  color: AppColors.bleu,
                  child: SizedBox(width: grande ? 9 : 5),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: grande ? 11 : 7,
                    vertical: grande ? 5 : 2.5,
                  ),
                  child: Text(
                    immatriculation,
                    style: TextStyle(
                      fontSize: taille,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      height: 1.2,
                      color: AppColors.marine,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
