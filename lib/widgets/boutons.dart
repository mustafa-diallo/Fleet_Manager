import 'package:flutter/material.dart';

/// Bouton principal. Pendant [enCours], il affiche un indicateur et refuse un
/// second appui : un formulaire ne peut pas être envoyé deux fois.
class BoutonPrincipal extends StatelessWidget {
  const BoutonPrincipal({
    required this.texte,
    required this.onPressed,
    this.icone,
    this.enCours = false,
    this.couleur,
    super.key,
  });

  final String texte;
  final VoidCallback? onPressed;
  final IconData? icone;
  final bool enCours;
  final Color? couleur;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: enCours ? null : onPressed,
        style: couleur == null ? null : FilledButton.styleFrom(backgroundColor: couleur),
        child: enCours
            ? const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2.4),
              )
            : _Contenu(texte, icone),
      ),
    );
  }
}

class BoutonSecondaire extends StatelessWidget {
  const BoutonSecondaire({
    required this.texte,
    required this.onPressed,
    this.icone,
    this.couleur,
    super.key,
  });

  final String texte;
  final VoidCallback? onPressed;
  final IconData? icone;
  final Color? couleur;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: onPressed,
        style: couleur == null ? null : OutlinedButton.styleFrom(foregroundColor: couleur),
        child: _Contenu(texte, icone),
      ),
    );
  }
}

class _Contenu extends StatelessWidget {
  const _Contenu(this.texte, this.icone);

  final String texte;
  final IconData? icone;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icone != null) ...[Icon(icone, size: 18), const SizedBox(width: 9)],
        Flexible(child: Text(texte, maxLines: 1, overflow: TextOverflow.ellipsis)),
      ],
    );
  }
}
