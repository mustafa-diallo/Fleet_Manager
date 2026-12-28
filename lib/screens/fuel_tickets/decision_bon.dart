import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_icons.dart';
import '../../models/bon_carburant.dart';
import '../../services/app_services.dart';
import '../../widgets/boutons.dart';
import '../../widgets/champs.dart';
import '../../widgets/dialogues.dart';

/// Actions du gestionnaire, fixées en bas de la fiche d'un bon en attente.
class BarreDecision extends StatelessWidget {
  const BarreDecision({required this.bon, required this.auteurEstMoi, super.key});

  final BonCarburant bon;
  final bool auteurEstMoi;

  Future<void> _decider(BuildContext context, {required bool valider}) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (_) => _PanneauDecision(bon: bon, valider: valider),
      );

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.carte,
        border: Border(top: BorderSide(color: AppColors.bordure)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: auteurEstMoi
              ? Text(
                  'Vous avez saisi ce bon : un autre gestionnaire doit le valider.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                )
              : Row(
                  children: [
                    Expanded(
                      child: BoutonSecondaire(
                        texte: 'Rejeter',
                        icone: AppIcons.fermer,
                        couleur: AppColors.rouge,
                        onPressed: () => _decider(context, valider: false),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: BoutonPrincipal(
                        texte: 'Valider',
                        icone: AppIcons.coche,
                        couleur: AppColors.vert,
                        onPressed: () => _decider(context, valider: true),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _PanneauDecision extends StatefulWidget {
  const _PanneauDecision({required this.bon, required this.valider});

  final BonCarburant bon;
  final bool valider;

  @override
  State<_PanneauDecision> createState() => _PanneauDecisionState();
}

class _PanneauDecisionState extends State<_PanneauDecision> {
  final _formulaire = GlobalKey<FormState>();
  final _commentaire = TextEditingController();
  bool _enCours = false;

  @override
  void dispose() {
    _commentaire.dispose();
    super.dispose();
  }

  Future<void> _confirmer() async {
    if (!_formulaire.currentState!.validate()) return;
    setState(() => _enCours = true);
    final bons = Services.of(context).bons;
    final messager = context;
    try {
      if (widget.valider) {
        await bons.valider(widget.bon.id, commentaire: _commentaire.text);
      } else {
        await bons.rejeter(widget.bon.id, commentaire: _commentaire.text);
      }
      if (!messager.mounted) return;
      Navigator.pop(messager);
      afficherSucces(messager, widget.valider ? 'Bon validé.' : 'Bon rejeté.');
    } on Object catch (e) {
      if (!messager.mounted) return;
      Navigator.pop(messager);
      afficherErreur(messager, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Form(
        key: _formulaire,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.valider
                  ? 'Valider le bon ${widget.bon.numeroBon}'
                  : 'Rejeter le bon ${widget.bon.numeroBon}',
              style: textes.titleLarge,
            ),
            const SizedBox(height: 6),
            Text(
              widget.valider
                  ? 'Le bon sera verrouillé et compté dans les dépenses.'
                  : 'Le conducteur verra ce motif et pourra corriger son bon.',
              style: textes.bodyMedium?.copyWith(color: AppColors.texteSecondaire),
            ),
            const SizedBox(height: 18),
            ChampTexte(
              libelle: widget.valider ? 'Commentaire' : 'Motif du rejet',
              controleur: _commentaire,
              facultatif: widget.valider,
              lignes: 3,
              majuscules: TextCapitalization.sentences,
              validateur: widget.valider
                  ? null
                  : (v) => (v ?? '').trim().isEmpty ? 'Expliquez la raison du rejet.' : null,
            ),
            BoutonPrincipal(
              texte: widget.valider ? 'Valider le bon' : 'Rejeter le bon',
              couleur: widget.valider ? AppColors.vert : AppColors.rouge,
              enCours: _enCours,
              onPressed: _confirmer,
            ),
            const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }
}
