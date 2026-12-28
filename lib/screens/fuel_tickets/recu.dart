import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formats.dart';
import '../../models/bon_carburant.dart';
import '../../widgets/plaque.dart';

/// Le bon, dessiné comme le ticket de papier dont il est issu : bord dentelé,
/// séparations en pointillé et total bien visible.
class Recu extends StatelessWidget {
  const Recu(this.detail, {super.key});

  final BonDetaille detail;

  @override
  Widget build(BuildContext context) {
    final bon = detail.bon;
    final textes = Theme.of(context).textTheme;
    return CustomPaint(
      painter: const _PapierPeintre(),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 36),
        child: Column(
          children: [
            Text(detail.station, style: textes.titleLarge, textAlign: TextAlign.center),
            const SizedBox(height: 3),
            Text(detail.ville, style: textes.bodySmall),
            const SizedBox(height: 10),
            Text(Formats.dateHeure(bon.dateHeure), style: textes.titleSmall),
            const _Pointilles(),
            _Ligne('N° du bon', bon.numeroBon),
            _Ligne('Véhicule', detail.vehicule),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Expanded(child: Text('Plaque', style: _discret(textes))),
                  Plaque(detail.immatriculation),
                ],
              ),
            ),
            _Ligne('Conducteur', detail.conducteur),
            _Ligne('Kilométrage', Formats.kilometres(bon.kilometrage)),
            const _Pointilles(),
            _Ligne('Carburant', bon.typeCarburant.libelle),
            _Ligne('Quantité', Formats.litres(bon.litres)),
            _Ligne('Prix unitaire', '${Formats.fcfa(bon.prixUnitaire)}/L'),
            const _Pointilles(),
            Row(
              children: [
                Text('Total', style: textes.titleLarge),
                const SizedBox(width: 16),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(Formats.fcfa(bon.montant), style: textes.headlineSmall),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static TextStyle? _discret(TextTheme textes) =>
      textes.bodyMedium?.copyWith(color: AppColors.texteSecondaire);
}

class _Ligne extends StatelessWidget {
  const _Ligne(this.libelle, this.valeur);

  final String libelle;
  final String valeur;

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(libelle, style: Recu._discret(textes)),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              valeur,
              textAlign: TextAlign.end,
              style: textes.titleSmall?.copyWith(fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}

class _Pointilles extends StatelessWidget {
  const _Pointilles();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 13),
      child: CustomPaint(size: Size(double.infinity, 1), painter: _PointillesPeintre()),
    );
  }
}

class _PointillesPeintre extends CustomPainter {
  const _PointillesPeintre();

  @override
  void paint(Canvas canvas, Size size) {
    final trait = Paint()
      ..color = const Color(0xFFCBD5E1)
      ..strokeWidth = 1.2;
    for (var x = 0.0; x < size.width; x += 8) {
      canvas.drawLine(Offset(x, 0), Offset(x + 4, 0), trait);
    }
  }

  @override
  bool shouldRepaint(_PointillesPeintre ancien) => false;
}

class _PapierPeintre extends CustomPainter {
  const _PapierPeintre();

  @override
  void paint(Canvas canvas, Size size) {
    const rayon = Radius.circular(AppFormes.rayonCarte);
    const hauteur = 7.0;
    final dents = (size.width / 14).round();
    final pas = size.width / dents;
    final bas = size.height - hauteur;
    final papier = Path()
      ..moveTo(0, AppFormes.rayonCarte)
      ..arcToPoint(const Offset(AppFormes.rayonCarte, 0), radius: rayon)
      ..lineTo(size.width - AppFormes.rayonCarte, 0)
      ..arcToPoint(Offset(size.width, AppFormes.rayonCarte), radius: rayon)
      ..lineTo(size.width, bas);
    for (var i = 0; i < dents; i++) {
      papier
        ..lineTo(size.width - pas * (i + 0.5), size.height)
        ..lineTo(size.width - pas * (i + 1), bas);
    }
    papier.close();
    canvas
      ..drawPath(
        papier.shift(const Offset(0, 3)),
        Paint()
          ..color = const Color(0x12142B4A)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      )
      ..drawPath(papier, Paint()..color = AppColors.carte)
      ..drawPath(
        papier,
        Paint()
          ..color = AppColors.bordure
          ..style = PaintingStyle.stroke,
      );
  }

  @override
  bool shouldRepaint(_PapierPeintre ancien) => false;
}
