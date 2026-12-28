import 'dart:async';

import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_icons.dart';

/// Barre de recherche. Attend une courte pause avant de lancer la requête.
class BarreRecherche extends StatefulWidget {
  const BarreRecherche({
    required this.indice,
    required this.onChange,
    this.onFiltres,
    this.nombreFiltres = 0,
    super.key,
  });

  final String indice;
  final ValueChanged<String> onChange;
  final VoidCallback? onFiltres;
  final int nombreFiltres;

  @override
  State<BarreRecherche> createState() => _BarreRechercheState();
}

class _BarreRechercheState extends State<BarreRecherche> {
  final TextEditingController _controleur = TextEditingController();
  Timer? _attente;

  @override
  void dispose() {
    _attente?.cancel();
    _controleur.dispose();
    super.dispose();
  }

  void _changer(String texte) {
    setState(() {});
    _attente?.cancel();
    _attente = Timer(const Duration(milliseconds: 250), () => widget.onChange(texte));
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _controleur,
            onChanged: _changer,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: widget.indice,
              prefixIcon: const Icon(
                AppIcons.recherche,
                size: 19,
                color: AppColors.texteSecondaire,
              ),
              suffixIcon: _controleur.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Effacer la recherche',
                      icon: const Icon(AppIcons.fermer, size: 18),
                      onPressed: () {
                        _controleur.clear();
                        _changer('');
                      },
                    ),
            ),
          ),
        ),
        if (widget.onFiltres != null) ...[
          const SizedBox(width: 10),
          Badge.count(
            count: widget.nombreFiltres,
            isLabelVisible: widget.nombreFiltres > 0,
            backgroundColor: AppColors.bleu,
            child: IconButton.outlined(
              tooltip: 'Filtres',
              onPressed: widget.onFiltres,
              style: IconButton.styleFrom(
                fixedSize: const Size(50, 50),
                backgroundColor: AppColors.carte,
                side: const BorderSide(color: AppColors.bordure),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              icon: const Icon(AppIcons.filtres, size: 19, color: AppColors.texte),
            ),
          ),
        ],
      ],
    );
  }
}

/// Filtre rapide : une rangée de puces dont une seule est active.
class PucesFiltre<T extends Object> extends StatelessWidget {
  const PucesFiltre({
    required this.options,
    required this.valeur,
    required this.afficher,
    required this.onChange,
    this.tous = 'Tous',
    super.key,
  });

  final List<T> options;
  final T? valeur;
  final String Function(T) afficher;
  final ValueChanged<T?> onChange;
  final String tous;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: [
          _puce(context, tous, actif: valeur == null, onTap: () => onChange(null)),
          for (final option in options)
            _puce(
              context,
              afficher(option),
              actif: option == valeur,
              onTap: () => onChange(option),
            ),
        ],
      ),
    );
  }

  Widget _puce(
    BuildContext context,
    String texte, {
    required bool actif,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(texte),
        selected: actif,
        showCheckmark: false,
        onSelected: (_) => onTap(),
        labelStyle: Theme.of(
          context,
        ).textTheme.labelMedium?.copyWith(color: actif ? Colors.white : AppColors.texte),
        selectedColor: AppColors.marine,
        backgroundColor: AppColors.carte,
        side: BorderSide(color: actif ? AppColors.marine : AppColors.bordure),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}
