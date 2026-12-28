import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_icons.dart';
import '../core/utils/erreurs.dart';

/// Demande une confirmation avant une action importante.
Future<bool> confirmer(
  BuildContext context, {
  required String titre,
  required String message,
  required String action,
  bool destructif = false,
}) async {
  final reponse = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(titre),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          style: TextButton.styleFrom(foregroundColor: AppColors.texteSecondaire),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          style: FilledButton.styleFrom(
            minimumSize: const Size(64, 44),
            backgroundColor: destructif ? AppColors.rouge : null,
          ),
          child: Text(action),
        ),
      ],
    ),
  );
  return reponse ?? false;
}

void afficherSucces(BuildContext context, String message) =>
    _afficher(context, message, AppIcons.valide, AppColors.marine);

void afficherErreur(BuildContext context, Object erreur) => _afficher(
  context,
  erreur is String ? erreur : messageErreur(erreur),
  AppIcons.erreur,
  AppColors.rouge,
);

void _afficher(BuildContext context, String message, IconData icone, Color fond) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        backgroundColor: fond,
        content: Row(
          children: [
            Icon(icone, color: Colors.white, size: 19),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
}
