import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_icons.dart';
import '../../models/utilisateur.dart';
import '../../services/app_services.dart';
import '../../services/droits.dart';
import '../../widgets/carte.dart';
import '../../widgets/dialogues.dart';
import '../../widgets/etats.dart';
import '../admin/utilisateurs_screen.dart';
import 'modifier_profil_screen.dart';
import 'synchronisation_screen.dart';

class ProfilScreen extends StatelessWidget {
  const ProfilScreen({super.key});

  static void _aller(BuildContext context, Widget ecran) =>
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => ecran));

  Future<void> _basculerDemo(BuildContext context, {required bool presente}) async {
    final accord = await confirmer(
      context,
      titre: presente ? 'Retirer les données de démonstration ?' : 'Charger la démonstration ?',
      message: presente
          ? 'Les véhicules, conducteurs et bons marqués « Démo » seront supprimés sur tous les '
                'appareils, y compris les bons scannés pour ces véhicules.'
          : 'Trois véhicules, trois conducteurs et dix-huit pleins fictifs seront ajoutés avec '
                'un badge « Démo ». Ils ne comptent jamais dans les statistiques réelles.',
      action: presente ? 'Retirer' : 'Charger',
      destructif: presente,
    );
    if (!accord || !context.mounted) return;
    try {
      final demo = Services.of(context).demo;
      await (presente ? demo.retirer() : demo.charger());
      if (!context.mounted) return;
      afficherSucces(context, presente ? 'Démonstration retirée.' : 'Démonstration chargée.');
    } on Object catch (e) {
      if (context.mounted) afficherErreur(context, e);
    }
  }

  Future<void> _deconnecter(BuildContext context) async {
    final services = Services.of(context);
    final etat = services.sync.etat;
    final enAttente = etat.enAttente + etat.enEchec;
    final accord = await confirmer(
      context,
      titre: 'Se déconnecter ?',
      message: enAttente == 0
          ? 'Une connexion Internet peut être nécessaire pour vous reconnecter.'
          : 'Des modifications n’ont pas encore été envoyées. Elles restent sur ce téléphone '
                'et partiront à votre prochaine connexion.',
      action: 'Se déconnecter',
    );
    if (accord) await services.deconnecter();
  }

  @override
  Widget build(BuildContext context) {
    final services = Services.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: Chargeur<(Utilisateur, bool)>(
        charger: (s) async => (
          s.session.moi,
          s.session.peut(Permission.gererFlotte) && await s.statistiques.demoPresente(),
        ),
        construire: (context, donnees) {
          final (moi, demoPresente) = donnees;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              _Identite(moi),
              const TitreSection('Coordonnées'),
              Carte(
                marge: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                child: Column(
                  children: [
                    LigneInfo('Email', moi.email, icone: AppIcons.email),
                    const Divider(),
                    LigneInfo('Téléphone', moi.telephone, icone: AppIcons.telephone),
                    const Divider(),
                    LigneInfo('Adresse', moi.adresse, icone: AppIcons.station),
                  ],
                ),
              ),
              const TitreSection('Application'),
              Carte(
                marge: EdgeInsets.zero,
                child: Column(
                  children: [
                    _Entree(
                      AppIcons.modifier,
                      'Modifier mon profil',
                      onTap: () => _aller(context, const ModifierProfilScreen()),
                    ),
                    const Divider(),
                    _Entree(
                      AppIcons.actualiser,
                      'Synchronisation',
                      onTap: () => _aller(context, const SynchronisationScreen()),
                    ),
                    if (services.session.peut(Permission.gererUtilisateurs)) ...[
                      const Divider(),
                      _Entree(
                        AppIcons.bouclier,
                        'Utilisateurs et rôles',
                        onTap: () => _aller(context, const UtilisateursScreen()),
                      ),
                    ],
                    if (services.session.peut(Permission.gererFlotte)) ...[
                      const Divider(),
                      _Entree(
                        AppIcons.demo,
                        demoPresente ? 'Retirer la démonstration' : 'Charger la démonstration',
                        onTap: () => _basculerDemo(context, presente: demoPresente),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Carte(
                marge: EdgeInsets.zero,
                child: _Entree(
                  AppIcons.deconnexion,
                  'Se déconnecter',
                  couleur: AppColors.rouge,
                  onTap: () => _deconnecter(context),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Identite extends StatelessWidget {
  const _Identite(this.moi);

  final Utilisateur moi;

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    return Row(
      children: [
        Container(
          width: 60,
          height: 60,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.marine,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(moi.initiales, style: textes.titleLarge?.copyWith(color: Colors.white)),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(moi.nomComplet, style: textes.titleLarge),
              const SizedBox(height: 2),
              Text(moi.role.libelle, style: textes.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}

class _Entree extends StatelessWidget {
  const _Entree(this.icone, this.texte, {required this.onTap, this.couleur});

  final IconData icone;
  final String texte;
  final VoidCallback onTap;
  final Color? couleur;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      minTileHeight: 56,
      leading: Icon(icone, size: 20, color: couleur ?? AppColors.texteSecondaire),
      title: Text(texte, style: Theme.of(context).textTheme.titleSmall?.copyWith(color: couleur)),
      trailing: const Icon(AppIcons.suivant, size: 18, color: AppColors.texteSecondaire),
    );
  }
}
