import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// Marque de l'application : un F dont les barres évoquent deux véhicules
/// en route, dessiné en code pour rester net à toutes les tailles.
class Logo extends StatelessWidget {
  const Logo({this.clair = false, this.taille = 44, this.avecNom = true, super.key});

  /// Version pour fond foncé.
  final bool clair;
  final double taille;
  final bool avecNom;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CustomPaint(
          size: Size.square(taille),
          painter: MarqueLogo(clair: clair),
        ),
        if (avecNom) ...[
          SizedBox(width: taille * 0.3),
          Text(
            'Fleet Manager',
            style: TextStyle(
              fontSize: taille * 0.5,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              color: clair ? Colors.white : AppColors.marine,
            ),
          ),
        ],
      ],
    );
  }
}

class MarqueLogo extends CustomPainter {
  const MarqueLogo({required this.clair});

  final bool clair;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.width;
    RRect barre(double x, double y, double l, double h) => RRect.fromRectAndRadius(
      Rect.fromLTWH(x * c, y * c, l * c, h * c),
      Radius.circular(c * 0.05),
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(c * 0.24)),
      Paint()..color = clair ? Colors.white : AppColors.marine,
    );
    final trait = Paint()..color = clair ? AppColors.marine : Colors.white;
    canvas
      ..drawRRect(barre(0.25, 0.22, 0.14, 0.56), trait)
      ..drawRRect(barre(0.25, 0.22, 0.36, 0.14), trait)
      ..drawRRect(barre(0.66, 0.22, 0.11, 0.14), Paint()..color = AppColors.bleu)
      ..drawRRect(barre(0.25, 0.45, 0.24, 0.14), trait)
      ..drawRRect(barre(0.54, 0.45, 0.11, 0.14), Paint()..color = AppColors.orange);
  }

  @override
  bool shouldRepaint(MarqueLogo ancien) => ancien.clair != clair;
}
