import 'package:flutter/material.dart';

import '../../core/theme/app_icons.dart';
import '../../models/station.dart';
import '../../widgets/badges.dart';
import '../../widgets/bouton_ajout.dart';
import '../../widgets/carte.dart';
import '../../widgets/etats.dart';
import '../../widgets/image_stockee.dart';
import '../../widgets/recherche.dart';
import 'station_detail_screen.dart';
import 'station_form_screen.dart';

class StationsScreen extends StatefulWidget {
  const StationsScreen({super.key});

  @override
  State<StationsScreen> createState() => _StationsScreenState();
}

class _StationsScreenState extends State<StationsScreen> with AutomaticKeepAliveClientMixin {
  String _recherche = '';

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
      floatingActionButton: BoutonAjout(
        texte: 'Station',
        onTap: () => StationFormScreen.ouvrir(context),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: BarreRecherche(
              indice: 'Nom ou ville',
              onChange: (v) => setState(() => _recherche = v),
            ),
          ),
          Expanded(
            child: Chargeur<List<Station>>(
              cle: _recherche,
              charger: (s) => s.stations.lister(recherche: _recherche),
              construire: (context, stations) => stations.isEmpty
                  ? const EtatVide(
                      icone: AppIcons.station,
                      titre: 'Aucune station trouvée',
                      message: 'Modifiez la recherche ou ajoutez une station.',
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(20, 2, 20, 96),
                      itemCount: stations.length,
                      itemBuilder: (_, i) => _CarteStation(stations[i]),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CarteStation extends StatelessWidget {
  const _CarteStation(this.station);

  final Station station;

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Carte(
        marge: const EdgeInsets.all(14),
        onTap: () => StationDetailScreen.ouvrir(context, station.id),
        child: Row(
          children: [
            const Vignette(icone: AppIcons.carburant),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(station.nom, style: textes.titleMedium),
                  const SizedBox(height: 3),
                  Text('${station.adresse}, ${station.ville}', style: textes.bodySmall),
                ],
              ),
            ),
            if (!station.actif) ...[const SizedBox(width: 8), Pastille.actif(actif: false)],
          ],
        ),
      ),
    );
  }
}
