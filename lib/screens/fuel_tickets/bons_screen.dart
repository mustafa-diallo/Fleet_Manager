import 'package:flutter/material.dart';

import '../../core/theme/app_icons.dart';
import '../../core/utils/formats.dart';
import '../../models/bon_carburant.dart';
import '../../models/enums.dart';
import '../../repositories/filtre_bons.dart';
import '../../services/app_services.dart';
import '../../services/droits.dart';
import '../../widgets/carte_bon.dart';
import '../../widgets/etats.dart';
import '../../widgets/recherche.dart';
import 'filtres_sheet.dart';
import 'scan_screen.dart';

/// Tous les bons visibles par l'utilisateur, avec recherche et filtres.
class BonsScreen extends StatefulWidget {
  const BonsScreen({this.filtreInitial = const FiltreBons(), this.titre, super.key});

  final FiltreBons filtreInitial;
  final String? titre;

  @override
  State<BonsScreen> createState() => _BonsScreenState();
}

class _BonsScreenState extends State<BonsScreen> {
  late FiltreBons _filtre = widget.filtreInitial;

  Future<void> _ouvrirFiltres() async {
    final nouveau = await FiltresSheet.ouvrir(context, _filtre);
    if (nouveau != null) setState(() => _filtre = nouveau);
  }

  @override
  Widget build(BuildContext context) {
    final gestion = Services.of(context).session.peut(Permission.voirToutLaFlotte);
    return Scaffold(
      appBar: AppBar(title: Text(widget.titre ?? (gestion ? 'Bons de carburant' : 'Mes bons'))),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: BarreRecherche(
              indice: gestion ? 'N° de bon, plaque, conducteur' : 'N° de bon ou plaque',
              nombreFiltres: _filtre.nombreCriteres,
              onChange: (v) => setState(() => _filtre = _filtre.avec(recherche: v)),
              onFiltres: _ouvrirFiltres,
            ),
          ),
          PucesFiltre<StatutBon>(
            options: StatutBon.values,
            valeur: _filtre.statut,
            afficher: (s) => s.libelle,
            onChange: (s) => setState(() => _filtre = _filtre.avec(statut: () => s)),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: Chargeur<List<BonDetaille>>(
              cle: _filtre,
              charger: (s) => s.bons.lister(_filtre),
              construire: (context, bons) => bons.isEmpty ? _vide() : _liste(bons),
            ),
          ),
        ],
      ),
    );
  }

  Widget _liste(List<BonDetaille> bons) {
    final total = bons.fold(0, (t, b) => t + b.bon.montant);
    return RefreshIndicator(
      onRefresh: () => Services.of(context).sync.synchroniser(forcer: true),
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        itemCount: bons.length + 1,
        itemBuilder: (context, i) {
          if (i > 0) return CarteBon(bons[i - 1]);
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              '${bons.length} ${bons.length > 1 ? 'bons' : 'bon'}, ${Formats.fcfa(total)} au total',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          );
        },
      ),
    );
  }

  Widget _vide() {
    final filtree =
        _filtre.recherche.isNotEmpty || _filtre.statut != null || _filtre.nombreCriteres > 0;
    if (filtree) {
      return EtatVide(
        icone: AppIcons.recherche,
        titre: 'Aucun bon trouvé',
        message: 'Aucun bon ne correspond à ces critères.',
        action: 'Effacer les filtres',
        onAction: () => setState(() => _filtre = FiltreBons(recherche: _filtre.recherche)),
      );
    }
    return EtatVide(
      icone: AppIcons.bon,
      titre: 'Aucun bon enregistré',
      message: 'Photographiez un ticket de carburant : ses informations seront lues pour vous.',
      action: 'Scanner un ticket',
      onAction: () => ScanScreen.ouvrir(context),
    );
  }
}
