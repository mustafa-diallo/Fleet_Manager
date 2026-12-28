import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../core/theme/app_icons.dart';
import '../services/app_services.dart';
import '../services/selecteur_image.dart';
import 'dialogues.dart';
import 'image_stockee.dart';

/// Demande d'où vient la photo, puis la renvoie prête à l'emploi.
Future<Uint8List?> demanderPhoto(BuildContext context) async {
  final origine = await showModalBottomSheet<OrigineImage>(
    context: context,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(AppIcons.camera),
            title: const Text('Prendre une photo'),
            onTap: () => Navigator.pop(context, OrigineImage.camera),
          ),
          ListTile(
            leading: const Icon(AppIcons.galerie),
            title: const Text('Choisir dans la galerie'),
            onTap: () => Navigator.pop(context, OrigineImage.galerie),
          ),
          const SizedBox(height: 12),
        ],
      ),
    ),
  );
  if (origine == null || !context.mounted) return null;
  try {
    return await Services.of(context).selecteur.choisir(origine);
  } on Object catch (e) {
    if (context.mounted) afficherErreur(context, e);
    return null;
  }
}

/// Photo facultative d'une fiche, dans un formulaire.
class ChampPhoto extends StatelessWidget {
  const ChampPhoto({
    required this.icone,
    required this.nouvelle,
    required this.actuelle,
    required this.onChange,
    super.key,
  });

  final IconData icone;
  final Uint8List? nouvelle;
  final String? actuelle;
  final ValueChanged<Uint8List> onChange;

  @override
  Widget build(BuildContext context) {
    final image = nouvelle;
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        children: [
          if (image != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.memory(image, width: 72, height: 72, fit: BoxFit.cover),
            )
          else
            Vignette(icone: icone, photo: actuelle, taille: 72),
          const SizedBox(width: 16),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: () async {
                  final photo = await demanderPhoto(context);
                  if (photo != null) onChange(photo);
                },
                icon: const Icon(AppIcons.camera, size: 18),
                label: Text(
                  image == null && actuelle == null ? 'Ajouter une photo' : 'Changer la photo',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
