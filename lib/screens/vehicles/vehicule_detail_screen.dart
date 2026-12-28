import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_icons.dart';
import '../../core/utils/formats.dart';
import '../../models/affectation.dart';
import '../../models/bon_carburant.dart';
import '../../models/enums.dart';
import '../../models/vehicule.dart';
import '../../repositories/filtre_bons.dart';
import '../../services/app_services.dart';
import '../../services/droits.dart';
import '../../widgets/badges.dart';
import '../../widgets/boutons.dart';
import '../../widgets/carte.dart';
import '../../widgets/carte_bon.dart';
import '../../widgets/dialogues.dart';
import '../../widgets/etats.dart';
import '../../widgets/historique_affectations.dart';
import '../../widgets/image_stockee.dart';
import '../../widgets/plaque.dart';
import '../drivers/affectation_sheet.dart';
import 'vehicule_form_screen.dart';
import 'vehicules_screen.dart';

class _Fiche {
  const _Fiche(this.vehicule, this.bons, this.affectations, this.consommation);

  final Vehicule? vehicule;
  final List<BonDetaille> bons;
  final List<AffectationDetaillee> affectations;
  final double? consommation;
}

/// Fiche d'un véhicule : caractéristiques, statistiques et historiques.
class VehiculeDetailScreen extends StatelessWidget {
  const VehiculeDetailScreen({required this.id, super.key});

  final String id;

  static Future<void> ouvrir(BuildContext context, String id) => Navigator.push(
    context,
    MaterialPageRoute<void>(builder: (_) => VehiculeDetailScreen(id: id)),
  );

  Future<_Fiche> _charger(AppServices s) async => _Fiche(
    await s.vehicules.parId(id),
    await s.bons.lister(FiltreBons(vehiculeId: id)),
    await s.affectations.lister(vehiculeId: id),
    await s.statistiques.consommationVehicule(id),
  );

  Future<void> _archiver(BuildContext context, Vehicule vehicule) async {
    final archiver = !vehicule.archive;
    final accord = await confirmer(
      context,
      titre: archiver ? 'Archiver ce véhicule ?' : 'Restaurer ce véhicule ?',
      message: archiver
          ? 'Il disparaîtra des listes et son affectation en cours prendra fin. '
                'Ses bons et ses statistiques sont conservés.'
          : 'Il redeviendra disponible dans la flotte.',
      action: archiver ? 'Archiver' : 'Restaurer',
      destructif: archiver,
    );
    if (!accord || !context.mounted) return;
    try {
      await Services.of(context).vehicules.archiver(vehicule, archive: archiver);
      if (!context.mounted) return;
      afficherSucces(context, archiver ? 'Véhicule archivé.' : 'Véhicule restauré.');
    } on Object catch (e) {
      if (context.mounted) afficherErreur(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gestion = Services.of(context).session.peut(Permission.gererFlotte);
    return Chargeur<_Fiche>(
      charger: _charger,
      construire: (context, fiche) {
        final vehicule = fiche.vehicule;
        if (vehicule == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const EtatVide(
              icone: AppIcons.vehicule,
              titre: 'Véhicule introuvable',
              message: 'Il a peut-être été supprimé sur un autre appareil.',
            ),
          );
        }
        return Scaffold(
          appBar: AppBar(
            title: Text(vehicule.libelle),
            actions: [
              if (gestion) ...[
                IconButton(
                  tooltip: 'Modifier',
                  onPressed: () => VehiculeFormScreen.ouvrir(context, vehicule),
                  icon: const Icon(AppIcons.modifier, size: 20),
                ),
                IconButton(
                  tooltip: vehicule.archive ? 'Restaurer' : 'Archiver',
                  onPressed: () => _archiver(context, vehicule),
                  icon: Icon(vehicule.archive ? AppIcons.restaurer : AppIcons.archiver, size: 20),
                ),
              ],
              const SizedBox(width: 8),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: _contenu(context, vehicule, fiche, gestion: gestion),
          ),
        );
      },
    );
  }

  List<Widget> _contenu(BuildContext context, Vehicule v, _Fiche fiche, {required bool gestion}) {
    final valides = fiche.bons.where((b) => b.bon.statut == StatutBon.valide);
    final depenses = valides.fold(0, (t, b) => t + b.bon.montant);
    final litres = valides.fold(0.0, (t, b) => t + b.bon.litres);
    final enCours = fiche.affectations.where((a) => a.affectation.enCours).firstOrNull;
    return [
      if (v.photo != null) ...[
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            height: 180,
            child: ColoredBox(
              color: AppColors.champ,
              child: ImageStockee(
                v.photo!,
                construire: (image) => Image.memory(image, fit: BoxFit.cover),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
      ],
      Row(
        children: [
          Expanded(child: Plaque(v.immatriculation, grande: true)),
          const SizedBox(width: 10),
          if (v.demo) ...[Pastille.demo(), const SizedBox(width: 6)],
          if (v.archive)
            const Pastille(
              texte: 'Archivé',
              icone: AppIcons.archiver,
              couleur: AppColors.texteSecondaire,
              fond: AppColors.champ,
            )
          else
            Pastille.vehicule(v.etat),
        ],
      ),
      const SizedBox(height: 18),
      Carte(
        child: Column(
          children: [
            Row(
              children: [
                Expanded(child: _Chiffre('Dépenses validées', Formats.fcfa(depenses))),
                Expanded(child: _Chiffre('Litres', Formats.litres(litres))),
              ],
            ),
            const Padding(padding: EdgeInsets.symmetric(vertical: 14), child: Divider()),
            Row(
              children: [
                Expanded(child: _Chiffre('Consommation', Formats.consommation(fiche.consommation))),
                Expanded(child: _Chiffre('Kilométrage', Formats.kilometres(v.kilometrage))),
              ],
            ),
          ],
        ),
      ),
      if (fiche.consommation == null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            'La consommation se calcule à partir du deuxième plein validé.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      const TitreSection('Caractéristiques'),
      Carte(
        marge: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        child: Column(
          children: [
            LigneInfo('Type', v.type.libelle, icone: iconeVehicule(v.type)),
            const Divider(),
            LigneInfo('Carburant', v.carburant.libelle, icone: AppIcons.carburant),
            const Divider(),
            LigneInfo('Réservoir', Formats.capacite(v.capaciteReservoir), icone: AppIcons.goutte),
          ],
        ),
      ),
      const TitreSection('Affectations'),
      if (gestion && !v.archive) ...[
        BoutonSecondaire(
          texte: enCours == null ? 'Affecter un conducteur' : 'Changer de conducteur',
          icone: AppIcons.lien,
          onPressed: () => AffectationSheet.pourVehicule(context, v),
        ),
        const SizedBox(height: 12),
      ],
      HistoriqueAffectations(
        fiche.affectations,
        titre: (a) => a.conducteur,
        vide: 'Aucun conducteur n’a encore été affecté à ce véhicule.',
      ),
      TitreSection('Ravitaillements (${fiche.bons.length})'),
      if (fiche.bons.isEmpty)
        const Carte(child: Text('Aucun plein enregistré pour ce véhicule.'))
      else
        for (final bon in fiche.bons) CarteBon(bon),
    ];
  }
}

class _Chiffre extends StatelessWidget {
  const _Chiffre(this.libelle, this.valeur);

  final String libelle;
  final String valeur;

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(libelle, style: textes.bodySmall),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(valeur, style: textes.titleMedium?.copyWith(fontSize: 16.5)),
        ),
      ],
    );
  }
}
