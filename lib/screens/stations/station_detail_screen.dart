import 'package:flutter/material.dart';

import '../../core/theme/app_icons.dart';
import '../../models/bon_carburant.dart';
import '../../models/station.dart';
import '../../repositories/filtre_bons.dart';
import '../../services/app_services.dart';
import '../../services/droits.dart';
import '../../widgets/badges.dart';
import '../../widgets/carte.dart';
import '../../widgets/carte_bon.dart';
import '../../widgets/dialogues.dart';
import '../../widgets/etats.dart';
import 'station_form_screen.dart';

class StationDetailScreen extends StatelessWidget {
  const StationDetailScreen({required this.id, super.key});

  final String id;

  static Future<void> ouvrir(BuildContext context, String id) =>
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => StationDetailScreen(id: id)));

  Future<void> _basculer(BuildContext context, Station station) async {
    final activer = !station.actif;
    final accord = await confirmer(
      context,
      titre: activer ? 'Réactiver cette station ?' : 'Désactiver cette station ?',
      message: activer
          ? 'Elle sera de nouveau proposée lors de la saisie d’un bon.'
          : 'Elle ne sera plus proposée lors de la saisie. Ses bons sont conservés.',
      action: activer ? 'Réactiver' : 'Désactiver',
      destructif: !activer,
    );
    if (!accord || !context.mounted) return;
    try {
      await Services.of(context).stations.changerActif(station, actif: activer);
      if (!context.mounted) return;
      afficherSucces(context, activer ? 'Station réactivée.' : 'Station désactivée.');
    } on Object catch (e) {
      if (context.mounted) afficherErreur(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gestion = Services.of(context).session.peut(Permission.gererFlotte);
    return Chargeur<(Station?, List<BonDetaille>)>(
      charger: (s) async =>
          (await s.stations.parId(id), await s.bons.lister(FiltreBons(stationId: id))),
      construire: (context, donnees) {
        final (station, bons) = donnees;
        if (station == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const EtatVide(
              icone: AppIcons.station,
              titre: 'Station introuvable',
              message: 'Elle a peut-être été supprimée sur un autre appareil.',
            ),
          );
        }
        return Scaffold(
          appBar: AppBar(
            title: const Text('Station'),
            actions: [
              if (gestion) ...[
                IconButton(
                  tooltip: 'Modifier',
                  onPressed: () => StationFormScreen.ouvrir(context, station),
                  icon: const Icon(AppIcons.modifier, size: 20),
                ),
                IconButton(
                  tooltip: station.actif ? 'Désactiver' : 'Réactiver',
                  onPressed: () => _basculer(context, station),
                  icon: Icon(station.actif ? AppIcons.interdit : AppIcons.restaurer, size: 20),
                ),
              ],
              const SizedBox(width: 8),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              Text(station.nom, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 9),
              Row(children: [Pastille.actif(actif: station.actif)]),
              const SizedBox(height: 18),
              Carte(
                marge: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                child: Column(
                  children: [
                    LigneInfo('Ville', station.ville, icone: AppIcons.batiment),
                    const Divider(),
                    LigneInfo('Adresse', station.adresse, icone: AppIcons.station),
                    const Divider(),
                    LigneInfo('Contact', station.contact, icone: AppIcons.telephone),
                    const Divider(),
                    LigneInfo(
                      'Carburants',
                      station.carburants.map((c) => c.libelle).join(', '),
                      icone: AppIcons.carburant,
                    ),
                  ],
                ),
              ),
              TitreSection('Bons associés (${bons.length})'),
              if (bons.isEmpty)
                const Carte(child: Text('Aucun plein enregistré dans cette station.'))
              else
                for (final bon in bons) CarteBon(bon),
            ],
          ),
        );
      },
    );
  }
}
