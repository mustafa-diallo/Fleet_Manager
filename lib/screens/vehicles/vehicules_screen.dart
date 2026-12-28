import 'package:flutter/material.dart';

import '../../core/theme/app_icons.dart';
import '../../core/utils/formats.dart';
import '../../models/enums.dart';
import '../../models/vehicule.dart';
import '../../widgets/badges.dart';
import '../../widgets/bouton_ajout.dart';
import '../../widgets/carte.dart';
import '../../widgets/champs.dart';
import '../../widgets/etats.dart';
import '../../widgets/image_stockee.dart';
import '../../widgets/plaque.dart';
import '../../widgets/recherche.dart';
import 'vehicule_detail_screen.dart';
import 'vehicule_form_screen.dart';

IconData iconeVehicule(TypeVehicule type) => switch (type) {
  TypeVehicule.voiture => AppIcons.voiture,
  TypeVehicule.camionnette => AppIcons.camionnette,
  TypeVehicule.camion => AppIcons.vehicule,
};

class VehiculesScreen extends StatefulWidget {
  const VehiculesScreen({super.key});

  @override
  State<VehiculesScreen> createState() => _VehiculesScreenState();
}

class _VehiculesScreenState extends State<VehiculesScreen> with AutomaticKeepAliveClientMixin {
  String _recherche = '';
  TypeVehicule? _type;
  EtatVehicule? _etat;
  bool _archives = false;

  @override
  bool get wantKeepAlive => true;

  int get _nombreFiltres => [_etat, if (_archives) true].nonNulls.length;

  Future<void> _filtrer() async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, rafraichir) {
          void changer(VoidCallback action) {
            setState(action);
            rafraichir(() {});
          }

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Filtrer les véhicules', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 18),
                  ChampChoix<EtatVehicule>(
                    libelle: 'État',
                    valeur: _etat,
                    options: EtatVehicule.values,
                    afficher: (e) => e.libelle,
                    obligatoire: false,
                    onChange: (e) => changer(() => _etat = e),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Afficher les véhicules archivés'),
                    value: _archives,
                    onChanged: (v) => changer(() => _archives = v),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Voir les résultats'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
      floatingActionButton: BoutonAjout(
        texte: 'Véhicule',
        onTap: () => VehiculeFormScreen.ouvrir(context),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: BarreRecherche(
              indice: 'Plaque, marque ou modèle',
              nombreFiltres: _nombreFiltres,
              onChange: (v) => setState(() => _recherche = v),
              onFiltres: _filtrer,
            ),
          ),
          PucesFiltre<TypeVehicule>(
            options: TypeVehicule.values,
            valeur: _type,
            afficher: (t) => '${t.libelle}s',
            onChange: (t) => setState(() => _type = t),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: Chargeur<List<Vehicule>>(
              cle: (_recherche, _type, _etat, _archives),
              charger: (s) => s.vehicules.lister(
                recherche: _recherche,
                type: _type,
                etat: _etat,
                archives: _archives,
              ),
              construire: (context, vehicules) => vehicules.isEmpty
                  ? _vide()
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(20, 2, 20, 96),
                      itemCount: vehicules.length,
                      itemBuilder: (_, i) => CarteVehicule(vehicules[i]),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _vide() {
    final filtree = _recherche.isNotEmpty || _type != null || _nombreFiltres > 0;
    if (filtree) {
      return const EtatVide(
        icone: AppIcons.recherche,
        titre: 'Aucun véhicule trouvé',
        message: 'Modifiez la recherche ou les filtres.',
      );
    }
    return EtatVide(
      icone: AppIcons.vehicule,
      titre: 'Votre flotte est vide',
      message: 'Ajoutez un premier véhicule pour suivre ses pleins.',
      action: 'Ajouter un véhicule',
      onAction: () => VehiculeFormScreen.ouvrir(context),
    );
  }
}

class CarteVehicule extends StatelessWidget {
  const CarteVehicule(this.vehicule, {super.key});

  final Vehicule vehicule;

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Carte(
        marge: const EdgeInsets.all(14),
        onTap: () => VehiculeDetailScreen.ouvrir(context, vehicule.id),
        child: Row(
          children: [
            Vignette(icone: iconeVehicule(vehicule.type), photo: vehicule.photo),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          vehicule.libelle,
                          style: textes.titleMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Pastille.vehicule(vehicule.etat),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Flexible(flex: 3, child: Plaque(vehicule.immatriculation)),
                            const SizedBox(width: 9),
                            Flexible(
                              flex: 2,
                              child: Text(
                                Formats.kilometres(vehicule.kilometrage),
                                style: textes.bodySmall,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 9),
                      if (vehicule.demo) Pastille.demo(),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
