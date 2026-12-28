import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_icons.dart';
import '../core/utils/formats.dart';
import '../core/utils/normalisation.dart';

/// État d'un champ rempli par l'OCR ou jugé par les contrôles.
class Signalement {
  const Signalement.incertain(this.message)
    : couleur = AppColors.orangeTexte,
      fond = AppColors.orangePale,
      icone = AppIcons.alerte;
  const Signalement.erreur(this.message)
    : couleur = AppColors.rouge,
      fond = AppColors.rougePale,
      icone = AppIcons.erreur;

  final String message;
  final Color couleur;
  final Color fond;
  final IconData icone;
}

/// Libellé au-dessus du champ et, si besoin, un signalement en dessous.
class CadreChamp extends StatelessWidget {
  const CadreChamp({
    required this.libelle,
    required this.child,
    this.facultatif = false,
    this.signalement,
    super.key,
  });

  final String libelle;
  final Widget child;
  final bool facultatif;
  final Signalement? signalement;

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              text: libelle,
              style: textes.titleSmall,
              children: [if (facultatif) TextSpan(text: '  facultatif', style: textes.bodySmall)],
            ),
          ),
          const SizedBox(height: 7),
          child,
          if (signalement case final s?)
            Padding(
              padding: const EdgeInsets.only(top: 7),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(s.icone, size: 14, color: s.couleur),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(s.message, style: textes.bodySmall?.copyWith(color: s.couleur)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

InputDecoration _decoration({
  String? indice,
  IconData? icone,
  Widget? suffixe,
  String? unite,
  Signalement? signalement,
}) {
  final bord = signalement == null
      ? null
      : OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: signalement.couleur, width: 1.3),
        );
  return InputDecoration(
    hintText: indice,
    prefixIcon: icone == null ? null : Icon(icone, size: 19, color: AppColors.texteSecondaire),
    suffixIcon: unite == null
        ? suffixe
        : Padding(
            padding: const EdgeInsets.only(left: 6, right: 14),
            child: Text(unite, style: const TextStyle(color: AppColors.texteSecondaire)),
          ),
    suffixIconConstraints: unite == null ? null : const BoxConstraints(),
    fillColor: signalement?.fond,
    enabledBorder: bord,
    focusedBorder: bord,
  );
}

class ChampTexte extends StatelessWidget {
  const ChampTexte({
    required this.libelle,
    required this.controleur,
    this.validateur,
    this.indice,
    this.icone,
    this.unite,
    this.facultatif = false,
    this.clavier,
    this.majuscules = TextCapitalization.none,
    this.action = TextInputAction.next,
    this.remplissage,
    this.signalement,
    this.onChange,
    this.onValide,
    this.lignes = 1,
    this.actif = true,
    super.key,
  });

  /// Nombre avec clavier numérique et unité à droite.
  const ChampTexte.nombre({
    required this.libelle,
    required this.controleur,
    required this.unite,
    this.validateur,
    this.signalement,
    this.onChange,
    this.action = TextInputAction.next,
    this.indice,
    super.key,
  }) : icone = null,
       facultatif = false,
       clavier = const TextInputType.numberWithOptions(decimal: true),
       majuscules = TextCapitalization.none,
       remplissage = null,
       onValide = null,
       lignes = 1,
       actif = true;

  final String libelle;
  final TextEditingController controleur;
  final FormFieldValidator<String>? validateur;
  final String? indice;
  final IconData? icone;
  final String? unite;
  final bool facultatif;
  final TextInputType? clavier;
  final TextCapitalization majuscules;
  final TextInputAction action;
  final Iterable<String>? remplissage;
  final Signalement? signalement;
  final ValueChanged<String>? onChange;
  final VoidCallback? onValide;
  final int lignes;
  final bool actif;

  @override
  Widget build(BuildContext context) {
    return CadreChamp(
      libelle: libelle,
      facultatif: facultatif,
      signalement: signalement,
      child: TextFormField(
        controller: controleur,
        validator: validateur,
        enabled: actif,
        keyboardType: clavier,
        textCapitalization: majuscules,
        textInputAction: lignes > 1 ? TextInputAction.newline : action,
        autofillHints: remplissage,
        maxLines: lignes,
        onChanged: onChange,
        onFieldSubmitted: onValide == null ? null : (_) => onValide!(),
        inputFormatters: [
          if (unite != null) FilteringTextInputFormatter.allow(RegExp(r'[0-9.,\s\u00A0]')),
        ],
        decoration: _decoration(
          indice: indice,
          icone: icone,
          unite: unite,
          signalement: signalement,
        ),
      ),
    );
  }
}

/// Mot de passe, avec un bouton pour l'afficher.
class ChampMotDePasse extends StatefulWidget {
  const ChampMotDePasse({
    required this.libelle,
    required this.controleur,
    required this.validateur,
    this.nouveau = false,
    this.onValide,
    super.key,
  });

  final String libelle;
  final TextEditingController controleur;
  final FormFieldValidator<String> validateur;
  final bool nouveau;
  final VoidCallback? onValide;

  @override
  State<ChampMotDePasse> createState() => _ChampMotDePasseState();
}

class _ChampMotDePasseState extends State<ChampMotDePasse> {
  bool _visible = false;

  @override
  Widget build(BuildContext context) {
    return CadreChamp(
      libelle: widget.libelle,
      child: TextFormField(
        controller: widget.controleur,
        validator: widget.validateur,
        obscureText: !_visible,
        enableSuggestions: false,
        autocorrect: false,
        autofillHints: [if (widget.nouveau) AutofillHints.newPassword else AutofillHints.password],
        textInputAction: widget.onValide == null ? TextInputAction.next : TextInputAction.done,
        onFieldSubmitted: (_) => widget.onValide?.call(),
        decoration: _decoration(
          icone: AppIcons.cadenas,
          suffixe: IconButton(
            tooltip: _visible ? 'Masquer le mot de passe' : 'Afficher le mot de passe',
            onPressed: () => setState(() => _visible = !_visible),
            icon: Icon(
              _visible ? AppIcons.oeilBarre : AppIcons.oeil,
              size: 19,
              color: AppColors.texteSecondaire,
            ),
          ),
        ),
      ),
    );
  }
}

/// Zone tactile présentée comme un champ, utilisée par les sélecteurs.
class _ZoneSelection extends StatelessWidget {
  const _ZoneSelection({
    required this.texte,
    required this.vide,
    required this.icone,
    required this.onTap,
    this.erreur,
    this.signalement,
  });

  final String texte;
  final bool vide;
  final IconData icone;
  final VoidCallback? onTap;
  final String? erreur;
  final Signalement? signalement;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: InputDecorator(
        decoration: _decoration(signalement: signalement).copyWith(
          errorText: erreur,
          enabled: onTap != null,
          suffixIcon: Icon(icone, size: 18, color: AppColors.texteSecondaire),
        ),
        child: Text(
          texte,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            height: 1.25,
            color: vide ? AppColors.texteSecondaire : AppColors.texte,
          ),
        ),
      ),
    );
  }
}

/// Choix dans une liste, ouvert dans un panneau avec recherche.
class ChampChoix<T extends Object> extends StatelessWidget {
  const ChampChoix({
    required this.libelle,
    required this.valeur,
    required this.options,
    required this.afficher,
    required this.onChange,
    this.detail,
    this.obligatoire = true,
    this.facultatif = false,
    this.signalement,
    this.actif = true,
    this.vide = 'Tous',
    super.key,
  });

  final String libelle;
  final T? valeur;

  /// Texte affiché sans choix, quand le champ sert de filtre.
  final String vide;
  final List<T> options;
  final String Function(T) afficher;
  final String Function(T)? detail;
  final ValueChanged<T?> onChange;
  final bool obligatoire;
  final bool facultatif;
  final Signalement? signalement;
  final bool actif;

  @override
  Widget build(BuildContext context) {
    final courante = valeur;
    return CadreChamp(
      libelle: libelle,
      facultatif: facultatif,
      signalement: signalement,
      child: FormField<T>(
        // Recrée l'état quand la valeur change depuis l'extérieur.
        key: ValueKey(courante),
        initialValue: courante,
        validator: (v) => obligatoire && v == null ? 'Faites un choix.' : null,
        builder: (etat) => _ZoneSelection(
          texte: courante == null ? (obligatoire ? 'Choisir' : vide) : afficher(courante),
          vide: courante == null,
          icone: AppIcons.bas,
          erreur: etat.errorText,
          signalement: signalement,
          onTap: !actif
              ? null
              : () async {
                  FocusScope.of(context).unfocus();
                  final choix = await showModalBottomSheet<_Choix<T>>(
                    context: context,
                    isScrollControlled: true,
                    useSafeArea: true,
                    builder: (_) => _PanneauChoix<T>(
                      titre: libelle,
                      options: options,
                      valeur: courante,
                      afficher: afficher,
                      detail: detail,
                      vide: obligatoire ? null : vide,
                    ),
                  );
                  if (choix != null) onChange(choix.valeur);
                },
        ),
      ),
    );
  }
}

class _Choix<T> {
  const _Choix(this.valeur);
  final T? valeur;
}

class _PanneauChoix<T extends Object> extends StatefulWidget {
  const _PanneauChoix({
    required this.titre,
    required this.options,
    required this.valeur,
    required this.afficher,
    required this.vide,
    this.detail,
  });

  final String titre;
  final List<T> options;
  final T? valeur;
  final String Function(T) afficher;
  final String Function(T)? detail;
  final String? vide;

  @override
  State<_PanneauChoix<T>> createState() => _PanneauChoixState<T>();
}

class _PanneauChoixState<T extends Object> extends State<_PanneauChoix<T>> {
  String _recherche = '';

  @override
  Widget build(BuildContext context) {
    final cle = Normalisation.cle(_recherche);
    final visibles = widget.options.where((o) {
      final texte = '${widget.afficher(o)} ${widget.detail?.call(o) ?? ''}';
      return Normalisation.cle(texte).contains(cle);
    }).toList();

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Text(widget.titre, style: Theme.of(context).textTheme.titleLarge),
          ),
          if (widget.options.length > 6)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: TextField(
                onChanged: (v) => setState(() => _recherche = v),
                decoration: _decoration(indice: 'Rechercher', icone: AppIcons.recherche),
              ),
            ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.only(bottom: 16),
              children: [
                if (widget.vide case final vide?)
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                    title: Text(vide),
                    trailing: widget.valeur == null ? const _Coche() : null,
                    onTap: () => Navigator.pop(context, _Choix<T>(null)),
                  ),
                for (final option in visibles)
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                    title: Text(widget.afficher(option)),
                    subtitle: widget.detail == null ? null : Text(widget.detail!(option)),
                    trailing: option == widget.valeur ? const _Coche() : null,
                    onTap: () => Navigator.pop(context, _Choix<T>(option)),
                  ),
                if (visibles.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('Aucun résultat.', textAlign: TextAlign.center),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Coche extends StatelessWidget {
  const _Coche();

  @override
  Widget build(BuildContext context) => const Icon(AppIcons.coche, size: 20, color: AppColors.bleu);
}

class ChampDate extends StatelessWidget {
  const ChampDate({
    required this.libelle,
    required this.valeur,
    required this.onChange,
    this.avecHeure = false,
    this.obligatoire = true,
    this.signalement,
    super.key,
  });

  final String libelle;
  final DateTime? valeur;
  final ValueChanged<DateTime> onChange;
  final bool avecHeure;
  final bool obligatoire;
  final Signalement? signalement;

  Future<void> _choisir(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final maintenant = DateTime.now();
    final initiale = valeur ?? maintenant;
    final date = await showDatePicker(
      context: context,
      initialDate: initiale.isAfter(maintenant) ? maintenant : initiale,
      firstDate: DateTime(2015),
      lastDate: maintenant,
    );
    if (date == null || !context.mounted) return;
    if (!avecHeure) return onChange(date);
    final heure = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initiale),
    );
    if (heure == null) return;
    onChange(DateTime(date.year, date.month, date.day, heure.hour, heure.minute));
  }

  @override
  Widget build(BuildContext context) {
    final date = valeur;
    return CadreChamp(
      libelle: libelle,
      signalement: signalement,
      child: FormField<DateTime>(
        key: ValueKey(date),
        initialValue: date,
        validator: (v) => obligatoire && v == null ? 'Choisissez une date.' : null,
        builder: (etat) => _ZoneSelection(
          texte: date == null
              ? 'Choisir'
              : avecHeure
              ? Formats.dateHeure(date)
              : Formats.date(date),
          vide: date == null,
          icone: AppIcons.calendrier,
          erreur: etat.errorText,
          signalement: signalement,
          onTap: () => _choisir(context),
        ),
      ),
    );
  }
}

/// Petit nombre d'options, toutes visibles.
class ChoixSegmente<T> extends StatelessWidget {
  const ChoixSegmente({
    required this.options,
    required this.valeur,
    required this.afficher,
    required this.onChange,
    super.key,
  });

  final List<T> options;
  final T valeur;
  final String Function(T) afficher;
  final ValueChanged<T> onChange;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: AppColors.champ, borderRadius: BorderRadius.circular(10)),
      child: Row(
        children: [
          for (final option in options)
            Expanded(
              child: Semantics(
                selected: option == valeur,
                button: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChange(option),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                    decoration: BoxDecoration(
                      color: option == valeur ? AppColors.carte : null,
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(
                        color: option == valeur ? AppColors.bordure : Colors.transparent,
                      ),
                    ),
                    child: Text(
                      afficher(option),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: option == valeur ? AppColors.marine : AppColors.texteSecondaire,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
