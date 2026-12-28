import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formats.dart';
import '../../repositories/statistiques_repository.dart';
import '../../widgets/plaque.dart';

/// Dépenses validées des six derniers mois. Le mois en cours est accentué ;
/// toucher une barre affiche son montant exact.
class GraphiqueDepenses extends StatelessWidget {
  const GraphiqueDepenses(this.mois, {super.key});

  final List<DepenseMois> mois;

  /// Graduation ronde : 1, 2 ou 5 fois une puissance de dix.
  static double _pas(double maximum) {
    final brut = maximum / 3;
    final puissance = pow(10, (log(brut) / ln10).floor()).toDouble();
    for (final facteur in const [1, 2, 5]) {
      if (brut <= facteur * puissance) return facteur * puissance;
    }
    return 10 * puissance;
  }

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    final maximum = mois.map((m) => m.montant).reduce(max).toDouble();
    if (maximum == 0) {
      return Text(
        'Aucune dépense validée sur les six derniers mois.',
        style: textes.bodyMedium?.copyWith(color: AppColors.texteSecondaire),
      );
    }
    final pas = _pas(maximum);
    final sommet = (maximum / pas).ceil() * pas;
    return SizedBox(
      height: 190,
      child: BarChart(
        BarChartData(
          maxY: sommet,
          alignment: BarChartAlignment.spaceAround,
          borderData: FlBorderData(show: false),
          gridData: FlGridData(
            drawVerticalLine: false,
            horizontalInterval: pas,
            getDrawingHorizontalLine: (_) => const FlLine(color: AppColors.bordure, strokeWidth: 1),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: MediaQuery.textScalerOf(context).scale(50),
                interval: pas,
                getTitlesWidget: (valeur, meta) => SideTitleWidget(
                  meta: meta,
                  child: Text(
                    Formats.fcfaCourt(valeur),
                    style: textes.labelSmall?.copyWith(color: AppColors.texteSecondaire),
                  ),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: MediaQuery.textScalerOf(context).scale(28),
                getTitlesWidget: (valeur, meta) => SideTitleWidget(
                  meta: meta,
                  child: Text(
                    Formats.moisCourt(mois[valeur.toInt()].mois),
                    style: textes.labelSmall?.copyWith(color: AppColors.texteSecondaire),
                  ),
                ),
              ),
            ),
          ),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => AppColors.marine,
              fitInsideHorizontally: true,
              fitInsideVertically: true,
              getTooltipItem: (groupe, _, barre, _) => BarTooltipItem(
                '${Formats.moisAnnee(mois[groupe.x].mois)}\n',
                const TextStyle(color: Color(0xFFB9C6DA), fontSize: 12),
                children: [
                  TextSpan(
                    text: Formats.fcfa(barre.toY),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          barGroups: [
            for (final (i, m) in mois.indexed)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: m.montant.toDouble(),
                    width: 22,
                    color: i == mois.length - 1 ? AppColors.bleu : const Color(0xFFA9C2F7),
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class LigneBarre {
  const LigneBarre(this.libelle, this.valeur, this.texte);

  final String libelle;
  final double valeur;
  final String texte;
}

/// Comparaison d'une même mesure : une seule couleur, la valeur écrite.
class BarresHorizontales extends StatelessWidget {
  const BarresHorizontales(this.lignes, {super.key});

  final List<LigneBarre> lignes;

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    final maximum = lignes.map((l) => l.valeur).reduce(max);
    return Column(
      children: [
        for (final (i, l) in lignes.indexed)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 15),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l.libelle,
                        style: textes.bodyMedium,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(l.texte, style: textes.titleSmall),
                  ],
                ),
                const SizedBox(height: 6),
                BarreProportion(maximum == 0 ? 0 : l.valeur / maximum),
              ],
            ),
          ),
      ],
    );
  }
}

class BarreProportion extends StatelessWidget {
  const BarreProportion(this.proportion, {super.key});

  final double proportion;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 8,
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(color: AppColors.champ, borderRadius: BorderRadius.circular(4)),
      child: FractionallySizedBox(
        widthFactor: proportion.clamp(0.0, 1.0),
        child: DecoratedBox(
          decoration: BoxDecoration(color: AppColors.bleu, borderRadius: BorderRadius.circular(4)),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

/// Part de chaque carburant dans la dépense : une barre partagée en deux.
class RepartitionCarburant extends StatelessWidget {
  const RepartitionCarburant(this.parts, {super.key});

  final List<Part> parts;

  /// La couleur suit le carburant, quel que soit son rang.
  static Color _couleur(String libelle) => libelle == 'Gasoil' ? AppColors.bleu : AppColors.orange;

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    final total = parts.fold(0.0, (t, p) => t + p.valeur);
    return Column(
      children: [
        Row(
          children: [
            for (final (i, p) in parts.indexed) ...[
              if (i > 0) const SizedBox(width: 2),
              Expanded(
                flex: max(1, (p.valeur / total * 1000).round()),
                child: Container(
                  height: 14,
                  decoration: BoxDecoration(
                    color: _couleur(p.libelle),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 14),
        for (final p in parts)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: _couleur(p.libelle),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(child: Text(p.libelle, style: textes.bodyMedium)),
                Text('${(p.valeur / total * 100).round()} %', style: textes.bodySmall),
                const SizedBox(width: 12),
                Text(Formats.fcfa(p.valeur), style: textes.titleSmall),
              ],
            ),
          ),
      ],
    );
  }
}

/// Litres consommés par véhicule et consommation moyenne en L/100 km.
class ConsommationsVehicules extends StatelessWidget {
  const ConsommationsVehicules(this.vehicules, {super.key});

  final List<ConsommationVehicule> vehicules;

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    final maximum = vehicules.map((v) => v.litres).reduce(max);
    return Column(
      children: [
        for (final (i, v) in vehicules.take(6).indexed)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        v.libelle,
                        style: textes.titleSmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Plaque(v.immatriculation),
                  ],
                ),
                const SizedBox(height: 8),
                BarreProportion(v.litres / maximum),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(Formats.litres(v.litres), style: textes.bodySmall),
                    const Spacer(),
                    Text(
                      v.moyenne == null
                          ? 'Moyenne dès le 2e plein validé'
                          : Formats.consommation(v.moyenne),
                      style: textes.bodySmall?.copyWith(color: AppColors.texte),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}
