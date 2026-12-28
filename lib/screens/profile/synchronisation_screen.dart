import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_icons.dart';
import '../../core/utils/formats.dart';
import '../../services/app_services.dart';
import '../../widgets/boutons.dart';
import '../../widgets/carte.dart';
import '../../widgets/etat_sync.dart';
import '../../widgets/etats.dart';

/// État détaillé des envois : ce qui attend, ce qui a échoué et pourquoi.
class SynchronisationScreen extends StatelessWidget {
  const SynchronisationScreen({super.key});

  static const Map<String, String> _noms = {
    'users': 'Profil',
    'stations': 'Station',
    'vehicules': 'Véhicule',
    'conducteurs': 'Conducteur',
    'affectations': 'Affectation',
    'bons_carburant': 'Bon de carburant',
    'historique_validations': 'Historique',
    'images': 'Photo',
  };

  @override
  Widget build(BuildContext context) {
    final sync = Services.of(context).sync;
    final textes = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Synchronisation')),
      body: ListenableBuilder(
        listenable: sync,
        builder: (context, _) {
          final etat = sync.etat;
          final (icone, couleur, texte) = resumeSync(etat);
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              Carte(
                child: Column(
                  children: [
                    Icon(icone, size: 34, color: couleur),
                    const SizedBox(height: 12),
                    Text(texte, style: textes.titleLarge),
                    const SizedBox(height: 4),
                    Text(
                      etat.enLigne
                          ? 'Vos données sont partagées automatiquement.'
                          : 'Continuez à travailler : tout partira au retour de la connexion.',
                      textAlign: TextAlign.center,
                      style: textes.bodyMedium?.copyWith(color: AppColors.texteSecondaire),
                    ),
                    const SizedBox(height: 14),
                    const Divider(),
                    LigneInfo('En attente d’envoi', '${etat.enAttente}'),
                    const Divider(),
                    LigneInfo('En échec', '${etat.enEchec}'),
                    const Divider(),
                    LigneInfo(
                      'Dernière réussite',
                      etat.derniere == null ? 'Pas encore' : Formats.relatif(etat.derniere!),
                    ),
                  ],
                ),
              ),
              if (etat.erreur case final erreur?) ...[
                const SizedBox(height: 12),
                Text(erreur, style: textes.bodyMedium?.copyWith(color: AppColors.rouge)),
              ],
              const SizedBox(height: 18),
              BoutonPrincipal(
                texte: 'Synchroniser maintenant',
                icone: AppIcons.actualiser,
                enCours: etat.enCours,
                onPressed: etat.enLigne ? () => sync.synchroniser(forcer: true) : null,
              ),
              if (etat.enEchec > 0) ...[
                const TitreSection('Envois en échec'),
                Chargeur<List<Map<String, Object?>>>(
                  cle: etat.enEchec,
                  charger: (s) => s.sync.echecs(),
                  construire: (context, echecs) => Column(
                    children: [
                      for (final echec in echecs)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Carte(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(AppIcons.nuageEchec, size: 19, color: AppColors.rouge),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _noms[echec['entite']] ?? 'Élément',
                                        style: textes.titleSmall,
                                      ),
                                      const SizedBox(height: 2),
                                      Text('${echec['derniere_erreur']}', style: textes.bodySmall),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
