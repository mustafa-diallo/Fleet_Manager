import 'package:flutter/material.dart';

import '../../core/theme/app_icons.dart';
import '../../models/conducteur.dart';
import '../../widgets/badges.dart';
import '../../widgets/bouton_ajout.dart';
import '../../widgets/carte.dart';
import '../../widgets/etats.dart';
import '../../widgets/image_stockee.dart';
import '../../widgets/recherche.dart';
import 'conducteur_detail_screen.dart';
import 'conducteur_form_screen.dart';

class ConducteursScreen extends StatefulWidget {
  const ConducteursScreen({super.key});

  @override
  State<ConducteursScreen> createState() => _ConducteursScreenState();
}

class _ConducteursScreenState extends State<ConducteursScreen> with AutomaticKeepAliveClientMixin {
  String _recherche = '';

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
      floatingActionButton: BoutonAjout(
        texte: 'Conducteur',
        onTap: () => ConducteurFormScreen.ouvrir(context),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: BarreRecherche(
              indice: 'Nom, téléphone ou email',
              onChange: (v) => setState(() => _recherche = v),
            ),
          ),
          Expanded(
            child: Chargeur<List<Conducteur>>(
              cle: _recherche,
              charger: (s) => s.conducteurs.lister(recherche: _recherche),
              construire: (context, conducteurs) => conducteurs.isEmpty
                  ? _vide()
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(20, 2, 20, 96),
                      itemCount: conducteurs.length,
                      itemBuilder: (_, i) => _CarteConducteur(conducteurs[i]),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _vide() {
    if (_recherche.isNotEmpty) {
      return const EtatVide(
        icone: AppIcons.recherche,
        titre: 'Aucun conducteur trouvé',
        message: 'Vérifiez l’orthographe du nom.',
      );
    }
    return EtatVide(
      icone: AppIcons.conducteurs,
      titre: 'Aucun conducteur',
      message:
          'Les conducteurs qui s’inscrivent apparaissent ici. Vous pouvez aussi créer '
          'leur fiche.',
      action: 'Ajouter un conducteur',
      onAction: () => ConducteurFormScreen.ouvrir(context),
    );
  }
}

class _CarteConducteur extends StatelessWidget {
  const _CarteConducteur(this.conducteur);

  final Conducteur conducteur;

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Carte(
        marge: const EdgeInsets.all(14),
        onTap: () => ConducteurDetailScreen.ouvrir(context, conducteur.id),
        child: Row(
          children: [
            Vignette(icone: AppIcons.conducteur, photo: conducteur.photo),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(conducteur.nomComplet, style: textes.titleMedium),
                  const SizedBox(height: 3),
                  Text(
                    conducteur.telephone.isEmpty ? 'Téléphone non renseigné' : conducteur.telephone,
                    style: textes.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Pastille.actif(actif: conducteur.actif),
                if (conducteur.demo) ...[const SizedBox(height: 6), Pastille.demo()],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
