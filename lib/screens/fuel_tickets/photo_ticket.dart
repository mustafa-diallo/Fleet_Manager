import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_icons.dart';
import '../../services/ocr/ticket_lu.dart';

/// Photo en plein écran, avec zoom à deux doigts.
class PhotoPleinEcran extends StatelessWidget {
  const PhotoPleinEcran(this.image, {super.key});

  final Uint8List image;

  static Future<void> ouvrir(BuildContext context, Uint8List image) => Navigator.push(
    context,
    MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => PhotoPleinEcran(image)),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Photo du ticket', style: TextStyle(color: Colors.white)),
      ),
      body: InteractiveViewer(maxScale: 6, child: Center(child: Image.memory(image))),
    );
  }
}

/// En-tête de vérification : la photo d'origine et le bilan de la lecture.
class BandeauTicket extends StatelessWidget {
  const BandeauTicket({
    required this.image,
    required this.ticket,
    required this.restants,
    super.key,
  });

  final Uint8List image;
  final TicketLu? ticket;
  final int restants;

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    final lu = ticket;
    final complet = lu != null && restants == 0;
    final String titre;
    if (lu == null) {
      titre = 'Ticket non lu';
    } else if (complet) {
      titre = 'Tous les champs sont remplis';
    } else {
      titre = restants == 1 ? '1 champ à vérifier' : '$restants champs à vérifier';
    }
    return Material(
      color: complet ? AppColors.vertPale : AppColors.orangePale,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => PhotoPleinEcran.ouvrir(context, image),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(7),
                child: Image.memory(image, width: 66, height: 88, fit: BoxFit.cover),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(titre, style: textes.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      lu == null
                          ? 'Recopiez les informations de la photo.'
                          : 'Comparez chaque valeur avec la photo avant de soumettre.',
                      style: textes.bodySmall?.copyWith(color: AppColors.texte),
                    ),
                    const SizedBox(height: 7),
                    Row(
                      children: [
                        const Icon(AppIcons.zoom, size: 14, color: AppColors.bleu),
                        const SizedBox(width: 6),
                        Text(
                          'Agrandir la photo',
                          style: textes.labelMedium?.copyWith(color: AppColors.bleu),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
