import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_icons.dart';
import '../models/enums.dart';

/// Étiquette d'état. La couleur est toujours doublée d'une icône et d'un mot.
class Pastille extends StatelessWidget {
  const Pastille({
    required this.texte,
    required this.icone,
    required this.couleur,
    required this.fond,
    super.key,
  });

  factory Pastille.bon(StatutBon statut) => switch (statut) {
    StatutBon.cree => const Pastille(
      texte: 'Créé',
      icone: AppIcons.brouillon,
      couleur: AppColors.texteSecondaire,
      fond: AppColors.champ,
    ),
    StatutBon.enAttente => const Pastille(
      texte: 'En attente',
      icone: AppIcons.horloge,
      couleur: AppColors.orangeTexte,
      fond: AppColors.orangePale,
    ),
    StatutBon.valide => const Pastille(
      texte: 'Validé',
      icone: AppIcons.valide,
      couleur: AppColors.vert,
      fond: AppColors.vertPale,
    ),
    StatutBon.rejete => const Pastille(
      texte: 'Rejeté',
      icone: AppIcons.rejete,
      couleur: AppColors.rouge,
      fond: AppColors.rougePale,
    ),
  };

  factory Pastille.vehicule(EtatVehicule etat) => switch (etat) {
    EtatVehicule.actif => const Pastille(
      texte: 'Actif',
      icone: AppIcons.valide,
      couleur: AppColors.vert,
      fond: AppColors.vertPale,
    ),
    EtatVehicule.maintenance => const Pastille(
      texte: 'En maintenance',
      icone: AppIcons.maintenance,
      couleur: AppColors.orangeTexte,
      fond: AppColors.orangePale,
    ),
    EtatVehicule.immobilise => const Pastille(
      texte: 'Immobilisé',
      icone: AppIcons.interdit,
      couleur: AppColors.rouge,
      fond: AppColors.rougePale,
    ),
  };

  factory Pastille.actif({required bool actif}) => actif
      ? const Pastille(
          texte: 'Actif',
          icone: AppIcons.valide,
          couleur: AppColors.vert,
          fond: AppColors.vertPale,
        )
      : const Pastille(
          texte: 'Inactif',
          icone: AppIcons.interdit,
          couleur: AppColors.texteSecondaire,
          fond: AppColors.champ,
        );

  factory Pastille.demo() => const Pastille(
    texte: 'Démo',
    icone: AppIcons.demo,
    couleur: AppColors.bleu,
    fond: AppColors.bleuPale,
  );

  final String texte;
  final IconData icone;
  final Color couleur;
  final Color fond;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: fond, borderRadius: BorderRadius.circular(6)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icone, size: 13, color: couleur),
          const SizedBox(width: 5),
          Text(texte, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: couleur)),
        ],
      ),
    );
  }
}

/// Icône de synchronisation d'une ligne.
class IconeSync extends StatelessWidget {
  const IconeSync(this.statut, {super.key});

  final StatutSync statut;

  @override
  Widget build(BuildContext context) {
    final (icone, couleur) = switch (statut) {
      StatutSync.synchronise => (AppIcons.nuageOk, AppColors.vert),
      StatutSync.enAttente => (AppIcons.nuageAttente, AppColors.orangeTexte),
      StatutSync.echec => (AppIcons.nuageEchec, AppColors.rouge),
    };
    return Tooltip(
      message: statut.libelle,
      child: Icon(icone, size: 17, color: couleur, semanticLabel: statut.libelle),
    );
  }
}

/// Icône et texte de synchronisation, pour la fiche d'un bon.
class PastilleSync extends StatelessWidget {
  const PastilleSync(this.statut, {super.key});

  final StatutSync statut;

  @override
  Widget build(BuildContext context) => switch (statut) {
    StatutSync.synchronise => const Pastille(
      texte: 'Synchronisé',
      icone: AppIcons.nuageOk,
      couleur: AppColors.texteSecondaire,
      fond: AppColors.champ,
    ),
    StatutSync.enAttente => const Pastille(
      texte: 'À synchroniser',
      icone: AppIcons.nuageAttente,
      couleur: AppColors.orangeTexte,
      fond: AppColors.orangePale,
    ),
    StatutSync.echec => const Pastille(
      texte: 'Échec d’envoi',
      icone: AppIcons.nuageEchec,
      couleur: AppColors.rouge,
      fond: AppColors.rougePale,
    ),
  };
}
