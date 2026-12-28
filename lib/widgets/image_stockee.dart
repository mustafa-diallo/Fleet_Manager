import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_icons.dart';
import '../services/app_services.dart';

/// Affiche une photo rangée sur le téléphone, ou la télécharge si elle vient
/// d'un autre appareil.
class ImageStockee extends StatefulWidget {
  const ImageStockee(
    this.nom, {
    required this.construire,
    this.absente = 'Photo indisponible hors ligne',
    super.key,
  });

  final String nom;
  final Widget Function(Uint8List image) construire;
  final String absente;

  @override
  State<ImageStockee> createState() => _ImageStockeeState();
}

class _ImageStockeeState extends State<ImageStockee> {
  Future<Uint8List?>? _lecture;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _lecture ??= Services.of(context).sync.image(widget.nom);
  }

  @override
  void didUpdateWidget(ImageStockee ancien) {
    super.didUpdateWidget(ancien);
    if (ancien.nom != widget.nom) _lecture = Services.of(context).sync.image(widget.nom);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List?>(
      future: _lecture,
      builder: (context, resultat) {
        if (resultat.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator(strokeWidth: 2.4));
        }
        final image = resultat.data;
        if (image != null) return widget.construire(image);
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(AppIcons.galerie, color: AppColors.texteSecondaire),
              const SizedBox(height: 8),
              Text(widget.absente, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        );
      },
    );
  }
}

/// Vignette ronde ou carrée : photo si elle existe, sinon une icône.
class Vignette extends StatelessWidget {
  const Vignette({required this.icone, this.photo, this.taille = 46, super.key});

  final IconData icone;
  final String? photo;
  final double taille;

  @override
  Widget build(BuildContext context) {
    final icone = Icon(this.icone, size: taille * 0.46, color: AppColors.marine);
    return Container(
      width: taille,
      height: taille,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.champ,
        borderRadius: BorderRadius.circular(taille * 0.22),
      ),
      child: photo == null
          ? icone
          : ImageStockee(
              photo!,
              absente: '',
              construire: (image) => Image.memory(
                image,
                fit: BoxFit.cover,
                width: taille,
                height: taille,
                cacheWidth: (taille * 3).round(),
              ),
            ),
    );
  }
}
