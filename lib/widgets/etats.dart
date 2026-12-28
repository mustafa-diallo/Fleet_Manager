import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_icons.dart';
import '../core/utils/erreurs.dart';
import '../services/app_services.dart';

/// Écran ou liste sans contenu : dit pourquoi, et quoi faire ensuite.
class EtatVide extends StatelessWidget {
  const EtatVide({
    required this.icone,
    required this.titre,
    required this.message,
    this.action,
    this.onAction,
    super.key,
  });

  final IconData icone;
  final String titre;
  final String message;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icone, size: 36, color: AppColors.texteSecondaire),
            const SizedBox(height: 16),
            Text(titre, style: textes.titleMedium, textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(
              message,
              style: textes.bodyMedium?.copyWith(color: AppColors.texteSecondaire),
              textAlign: TextAlign.center,
            ),
            if (action != null) ...[
              const SizedBox(height: 20),
              FilledButton(onPressed: onAction, child: Text(action!)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Charge des données, puis les recharge dès que la base locale change.
///
/// Regroupe la gestion des états d'attente et d'erreur, pour que chaque écran
/// se limite à décrire son contenu.
class Chargeur<T> extends StatefulWidget {
  const Chargeur({required this.charger, required this.construire, this.cle, super.key});

  final Future<T> Function(AppServices services) charger;
  final Widget Function(BuildContext context, T donnees) construire;

  /// Un changement de clé (nouveau filtre, par exemple) relance la lecture.
  final Object? cle;

  @override
  State<Chargeur<T>> createState() => _ChargeurState<T>();
}

class _ChargeurState<T> extends State<Chargeur<T>> {
  late final AppServices _services;
  T? _donnees;
  Object? _erreur;
  bool _pret = false;
  int _demande = 0;

  @override
  void initState() {
    super.initState();
    _services = Services.of(context);
    _services.base.addListener(_charger);
    _charger();
  }

  @override
  void didUpdateWidget(Chargeur<T> ancien) {
    super.didUpdateWidget(ancien);
    if (ancien.cle != widget.cle) _charger();
  }

  @override
  void dispose() {
    _services.base.removeListener(_charger);
    super.dispose();
  }

  Future<void> _charger() async {
    if (!_services.base.estOuverte) return;
    final demande = ++_demande;
    T? donnees;
    Object? erreur;
    try {
      donnees = await widget.charger(_services);
    } on Object catch (e) {
      erreur = e;
    }
    // Une lecture plus récente a été lancée, ou l'écran est fermé.
    if (!mounted || demande != _demande) return;
    setState(() {
      _donnees = donnees;
      _erreur = erreur;
      _pret = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_pret) return const Center(child: CircularProgressIndicator(strokeWidth: 2.6));
    if (_erreur case final erreur?) {
      return EtatVide(
        icone: AppIcons.erreur,
        titre: 'Affichage impossible',
        message: messageErreur(erreur),
        action: 'Réessayer',
        onAction: _charger,
      );
    }
    return widget.construire(context, _donnees as T);
  }
}
