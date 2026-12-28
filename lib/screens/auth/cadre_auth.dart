import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_icons.dart';

/// Mise en page commune aux écrans d'authentification.
class CadreAuth extends StatelessWidget {
  const CadreAuth({
    required this.titre,
    required this.introduction,
    required this.children,
    this.entete,
    super.key,
  });

  final String titre;
  final String introduction;
  final List<Widget> children;
  final Widget? entete;

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    return Scaffold(
      appBar: Navigator.canPop(context) ? AppBar() : null,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (entete != null) ...[entete!, const SizedBox(height: 36)],
                    Text(titre, style: textes.headlineSmall),
                    const SizedBox(height: 6),
                    Text(
                      introduction,
                      style: textes.bodyLarge?.copyWith(color: AppColors.texteSecondaire),
                    ),
                    const SizedBox(height: 28),
                    ...children,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Message d'erreur du formulaire, visible sans masquer les champs.
class EncartErreur extends StatelessWidget {
  const EncartErreur(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 18),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: AppColors.rougePale,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(AppIcons.erreur, size: 18, color: AppColors.rouge),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.rouge),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
