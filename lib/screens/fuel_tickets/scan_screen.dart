import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_icons.dart';
import '../../services/app_services.dart';
import '../../services/ocr/ticket_lu.dart';
import '../../services/selecteur_image.dart';
import '../../widgets/boutons.dart';
import '../../widgets/dialogues.dart';
import 'bon_form_screen.dart';

/// Première étape d'un bon : photographier le ticket, l'importer, ou passer
/// directement à la saisie manuelle.
class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  static Future<void> ouvrir(BuildContext context) =>
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const ScanScreen()));

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  Uint8List? _image;
  bool _lecture = false;

  @override
  void initState() {
    super.initState();
    _reprendrePhotoPerdue();
  }

  /// Android peut fermer l'application pendant la prise de vue.
  Future<void> _reprendrePhotoPerdue() async {
    try {
      final image = await Services.of(context).selecteur.recuperer();
      if (image != null && mounted) setState(() => _image = image);
    } on Object {
      // Aucune photo à reprendre : l'écran s'ouvre normalement.
    }
  }

  Future<void> _choisir(OrigineImage origine) async {
    try {
      final image = await Services.of(context).selecteur.choisir(origine);
      if (image != null && mounted) setState(() => _image = image);
    } on Object catch (e) {
      if (mounted) afficherErreur(context, e);
    }
  }

  Future<void> _lire() async {
    final image = _image!;
    setState(() => _lecture = true);
    TicketLu? ticket;
    try {
      ticket = await Services.of(context).ocr.lire(image);
    } on Object catch (e) {
      if (mounted) afficherErreur(context, e);
    }
    if (!mounted) return;
    setState(() => _lecture = false);
    if (ticket == null || ticket.illisible) {
      final continuer = await confirmer(
        context,
        titre: 'Ticket illisible',
        message:
            'Trop peu d’informations ont été reconnues. Vous pouvez reprendre une photo '
            'plus nette ou saisir le bon à la main ; la photo sera conservée.',
        action: 'Saisir à la main',
      );
      if (!continuer || !mounted) return;
    }
    await Navigator.pushReplacement(
      context,
      MaterialPageRoute<void>(
        builder: (_) => BonFormScreen(image: image, ticket: ticket),
      ),
    );
  }

  void _saisir() => Navigator.pushReplacement(
    context,
    MaterialPageRoute<void>(builder: (_) => const BonFormScreen()),
  );

  @override
  Widget build(BuildContext context) {
    final image = _image;
    return PopScope(
      canPop: !_lecture,
      child: Scaffold(
        appBar: AppBar(title: Text(image == null ? 'Scanner un ticket' : 'Vérifier la photo')),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Column(
              children: [
                Expanded(
                  child: image == null
                      ? const _Consigne()
                      : _Apercu(image: image, lecture: _lecture),
                ),
                const SizedBox(height: 20),
                if (image == null) ..._choix() else ..._validation(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _choix() => [
    BoutonPrincipal(
      texte: 'Prendre une photo',
      icone: AppIcons.camera,
      onPressed: () => _choisir(OrigineImage.camera),
    ),
    const SizedBox(height: 10),
    BoutonSecondaire(
      texte: 'Choisir dans la galerie',
      icone: AppIcons.galerie,
      onPressed: () => _choisir(OrigineImage.galerie),
    ),
    const SizedBox(height: 6),
    TextButton.icon(
      onPressed: _saisir,
      icon: const Icon(AppIcons.clavier, size: 18),
      label: const Text('Saisir le bon à la main'),
    ),
  ];

  List<Widget> _validation() => [
    BoutonPrincipal(
      texte: 'Lire le ticket',
      icone: AppIcons.scan,
      enCours: _lecture,
      onPressed: _lire,
    ),
    const SizedBox(height: 10),
    BoutonSecondaire(
      texte: 'Changer de photo',
      icone: AppIcons.restaurer,
      onPressed: _lecture ? null : () => setState(() => _image = null),
    ),
  ];
}

class _Consigne extends StatelessWidget {
  const _Consigne();

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Flexible(
          child: AspectRatio(aspectRatio: 0.82, child: CustomPaint(painter: _ViseurPeintre())),
        ),
        const SizedBox(height: 26),
        Text('Cadrez le ticket en entier', textAlign: TextAlign.center, style: textes.titleLarge),
        const SizedBox(height: 6),
        Text(
          'Posez-le à plat, dans un endroit bien éclairé. La lecture se fait sur votre '
          'téléphone, même sans connexion.',
          textAlign: TextAlign.center,
          style: textes.bodyMedium?.copyWith(color: AppColors.texteSecondaire),
        ),
      ],
    );
  }
}

/// Ticket stylisé dans un viseur.
class _ViseurPeintre extends CustomPainter {
  const _ViseurPeintre();

  @override
  void paint(Canvas canvas, Size size) {
    final l = size.width;
    final h = size.height;
    final papier = Rect.fromLTRB(l * 0.24, h * 0.12, l * 0.76, h * 0.88);
    final contour = Path()
      ..moveTo(papier.left, papier.top)
      ..lineTo(papier.right, papier.top)
      ..lineTo(papier.right, papier.bottom);
    const dents = 9;
    final pas = papier.width / dents;
    for (var i = 0; i < dents; i++) {
      contour
        ..lineTo(papier.right - pas * (i + 0.5), papier.bottom - pas * 0.45)
        ..lineTo(papier.right - pas * (i + 1), papier.bottom);
    }
    contour.close();
    canvas
      ..drawPath(contour, Paint()..color = AppColors.carte)
      ..drawPath(
        contour,
        Paint()
          ..color = AppColors.bordure
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );

    void ligne(double y, double debut, double fin, Color couleur, [double epaisseur = 5]) {
      canvas.drawLine(
        Offset(papier.left + papier.width * debut, papier.top + papier.height * y),
        Offset(papier.left + papier.width * fin, papier.top + papier.height * y),
        Paint()
          ..color = couleur
          ..strokeWidth = epaisseur
          ..strokeCap = StrokeCap.round,
      );
    }

    ligne(0.11, 0.24, 0.76, AppColors.marine, 7);
    ligne(0.19, 0.34, 0.66, AppColors.bordure);
    for (final y in const [0.33, 0.42, 0.51, 0.60]) {
      ligne(y, 0.14, 0.38, AppColors.bordure);
      ligne(y, 0.56, 0.86, const Color(0xFFB8C4D6));
    }
    ligne(0.76, 0.14, 0.40, AppColors.marine, 7);
    ligne(0.76, 0.54, 0.86, AppColors.marine, 7);

    final trait = Paint()
      ..color = AppColors.orange
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;
    final cadre = Rect.fromLTRB(l * 0.1, h * 0.03, l * 0.9, h * 0.97);
    final c = l * 0.11;
    for (final (x, y, dx, dy) in [
      (cadre.left, cadre.top, 1, 1),
      (cadre.right, cadre.top, -1, 1),
      (cadre.left, cadre.bottom, 1, -1),
      (cadre.right, cadre.bottom, -1, -1),
    ]) {
      canvas
        ..drawLine(Offset(x, y), Offset(x + c * dx, y), trait)
        ..drawLine(Offset(x, y), Offset(x, y + c * dy), trait);
    }
  }

  @override
  bool shouldRepaint(_ViseurPeintre ancien) => false;
}

class _Apercu extends StatelessWidget {
  const _Apercu({required this.image, required this.lecture});

  final Uint8List image;
  final bool lecture;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: ColoredBox(
              color: AppColors.champ,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  InteractiveViewer(maxScale: 5, child: Image.memory(image, fit: BoxFit.contain)),
                  if (lecture) const _LigneLecture(),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          lecture ? 'Lecture du ticket en cours…' : 'Le texte est-il net et entier ?',
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ],
    );
  }
}

/// Trait qui parcourt l'image pendant la lecture.
class _LigneLecture extends StatefulWidget {
  const _LigneLecture();

  @override
  State<_LigneLecture> createState() => _LigneLectureState();
}

class _LigneLectureState extends State<_LigneLecture> with SingleTickerProviderStateMixin {
  late final AnimationController _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: CurvedAnimation(parent: _animation, curve: Curves.easeInOut),
      builder: (context, _) => Align(
        alignment: Alignment(0, _animation.value * 1.9 - 0.95),
        child: Container(height: 3, color: AppColors.orange),
      ),
    );
  }
}
