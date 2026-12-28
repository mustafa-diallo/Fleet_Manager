import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_icons.dart';
import '../../core/utils/formats.dart';
import '../../models/bon_carburant.dart';
import '../../models/enums.dart';
import '../../repositories/filtre_bons.dart';
import '../../repositories/statistiques_repository.dart';
import '../../services/app_services.dart';
import '../../services/droits.dart';
import '../../widgets/carte.dart';
import '../../widgets/carte_bon.dart';
import '../../widgets/champs.dart';
import '../../widgets/etat_sync.dart';
import '../../widgets/etats.dart';
import '../fuel_tickets/bons_screen.dart';
import '../fuel_tickets/scan_screen.dart';
import 'graphiques.dart';

class _Donnees {
  const _Donnees(this.tableau, this.recents, this.demoPresente);

  final TableauDeBord tableau;
  final List<BonDetaille> recents;
  final bool demoPresente;
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({required this.onVoirBons, super.key});

  final VoidCallback onVoirBons;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _demo = false;

  Future<_Donnees> _charger(AppServices s) async {
    final demoPresente = await s.statistiques.demoPresente();
    final demo = _demo && demoPresente;
    final recents = await s.bons.lister();
    return _Donnees(
      await s.statistiques.tableauDeBord(demo: demo),
      recents.where((b) => b.bon.demo == demo).take(4).toList(),
      demoPresente,
    );
  }

  @override
  Widget build(BuildContext context) {
    final services = Services.of(context);
    return Scaffold(
      body: Chargeur<_Donnees>(
        cle: _demo,
        charger: _charger,
        construire: (context, donnees) => Column(
          children: [
            const _FondBarreEtat(),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => services.sync.synchroniser(forcer: true),
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    _EnTete(prenom: services.session.moi.prenom, tableau: donnees.tableau),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (donnees.demoPresente) ...[
                            ChoixSegmente<bool>(
                              options: const [false, true],
                              valeur: _demo,
                              afficher: (d) => d ? 'Démonstration' : 'Données réelles',
                              onChange: (d) => setState(() => _demo = d),
                            ),
                            const SizedBox(height: 14),
                          ],
                          ..._contenu(context, donnees, services),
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
    );
  }

  List<Widget> _contenu(BuildContext context, _Donnees donnees, AppServices services) {
    final t = donnees.tableau;
    final gestion = services.session.peut(Permission.voirToutLaFlotte);
    return [
      if (t.nombre(StatutBon.enAttente) > 0 && gestion) ...[
        _BonsATraiter(nombre: t.nombre(StatutBon.enAttente)),
        const SizedBox(height: 14),
      ],
      _Indicateurs(tableau: t, gestion: gestion),
      const TitreSection('Bons par statut'),
      _Statuts(tableau: t),
      if (t.totalBons == 0)
        Padding(
          padding: const EdgeInsets.only(top: 18),
          child: Carte(
            child: EtatVide(
              icone: AppIcons.bon,
              titre: 'Aucun bon enregistré',
              message: 'Les graphiques apparaîtront après les premiers pleins validés.',
              action: 'Scanner un ticket',
              onAction: () => ScanScreen.ouvrir(context),
            ),
          ),
        )
      else ...[
        const TitreSection('Dépenses mensuelles'),
        Carte(child: GraphiqueDepenses(t.depensesParMois)),
        if (t.parStation.isNotEmpty) ...[
          const TitreSection('Dépenses par station'),
          Carte(
            child: BarresHorizontales([
              for (final p in t.parStation)
                LigneBarre(
                  p.libelle.replaceFirst('Station ', ''),
                  p.valeur,
                  Formats.fcfa(p.valeur),
                ),
            ]),
          ),
          const TitreSection('Dépenses par carburant'),
          Carte(child: RepartitionCarburant(t.parCarburant)),
          const _NotePeriode(),
        ],
        if (t.consommations.isNotEmpty) ...[
          const TitreSection('Consommation par véhicule'),
          Carte(child: ConsommationsVehicules(t.consommations)),
        ],
        TitreSection('Activités récentes', action: 'Tout voir', onAction: widget.onVoirBons),
        for (final bon in donnees.recents) CarteBon(bon),
      ],
    ];
  }
}

/// Reste en place pendant le défilement : sans lui, le contenu passerait sous
/// l'heure et la batterie.
class _FondBarreEtat extends StatelessWidget {
  const _FondBarreEtat();

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light,
    child: Container(
      key: const Key('fond_barre_etat'),
      width: double.infinity,
      height: MediaQuery.paddingOf(context).top,
      color: AppColors.marine,
    ),
  );
}

/// Bandeau marine : le chiffre le plus attendu, seul et en grand.
class _EnTete extends StatelessWidget {
  const _EnTete({required this.prenom, required this.tableau});

  final String prenom;
  final TableauDeBord tableau;

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    final discret = textes.bodyMedium?.copyWith(color: const Color(0xFFB9C6DA));
    return Container(
      color: AppColors.marine,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Bonjour $prenom',
                  style: textes.titleLarge?.copyWith(color: Colors.white),
                ),
              ),
              const BoutonSync(surFondFonce: true),
            ],
          ),
          const SizedBox(height: 22),
          Text('Dépenses de ${Formats.moisAnnee(DateTime.now())}', style: discret),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              Formats.fcfa(tableau.depensesMois),
              style: textes.displaySmall?.copyWith(color: Colors.white),
            ),
          ),
          const SizedBox(height: 6),
          Text(_comparaison(), style: discret),
        ],
      ),
    );
  }

  String _comparaison() {
    final avant = tableau.depensesMoisPrecedent;
    if (avant == 0) return 'Aucune dépense validée le mois précédent';
    final ecart = ((tableau.depensesMois - avant) / avant * 100).round();
    if (ecart == 0) return 'Stable par rapport au mois précédent';
    return '${ecart > 0 ? '+' : ''}$ecart % par rapport au mois précédent';
  }
}

class _BonsATraiter extends StatelessWidget {
  const _BonsATraiter({required this.nombre});

  final int nombre;

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    return Material(
      color: AppColors.orangePale,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => const BonsScreen(
              filtreInitial: FiltreBons(statut: StatutBon.enAttente),
              titre: 'Bons à valider',
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Icon(AppIcons.horloge, color: AppColors.orangeTexte, size: 22),
              const SizedBox(width: 13),
              Expanded(
                child: Text(
                  nombre == 1
                      ? '1 bon attend votre décision'
                      : '$nombre bons attendent votre décision',
                  style: textes.titleMedium,
                ),
              ),
              const Icon(AppIcons.suivant, color: AppColors.orangeTexte, size: 19),
            ],
          ),
        ),
      ),
    );
  }
}

class _Indicateurs extends StatelessWidget {
  const _Indicateurs({required this.tableau, required this.gestion});

  final TableauDeBord tableau;
  final bool gestion;

  @override
  Widget build(BuildContext context) {
    final t = tableau;
    final cases = [
      if (gestion) ...[
        _Indicateur(
          AppIcons.vehicule,
          'Véhicules',
          '${t.vehicules}',
          t.vehiculesActifs > 1 ? '${t.vehiculesActifs} actifs' : '${t.vehiculesActifs} actif',
        ),
        _Indicateur(AppIcons.conducteurs, 'Conducteurs', '${t.conducteurs}', 'actifs'),
      ],
      _Indicateur(AppIcons.carburant, 'Pleins', '${t.nombre(StatutBon.valide)}', 'validés'),
      _Indicateur(AppIcons.goutte, 'Litres', Formats.entier(t.litres), 'consommés'),
    ];
    return LayoutBuilder(
      builder: (context, contraintes) {
        final colonnes = contraintes.maxWidth > 560 ? 4 : 2;
        final largeur = (contraintes.maxWidth - 12 * (colonnes - 1)) / colonnes;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [for (final c in cases) SizedBox(width: largeur, child: c)],
        );
      },
    );
  }
}

class _Indicateur extends StatelessWidget {
  const _Indicateur(this.icone, this.libelle, this.valeur, this.precision);

  final IconData icone;
  final String libelle;
  final String valeur;
  final String precision;

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    return Carte(
      marge: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icone, size: 16, color: AppColors.texteSecondaire),
              const SizedBox(width: 7),
              Expanded(
                child: Text(libelle, style: textes.bodySmall, overflow: TextOverflow.ellipsis),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(valeur, style: textes.headlineSmall),
          Text(precision, style: textes.bodySmall),
        ],
      ),
    );
  }
}

class _Statuts extends StatelessWidget {
  const _Statuts({required this.tableau});

  final TableauDeBord tableau;

  @override
  Widget build(BuildContext context) {
    const styles = {
      StatutBon.cree: (AppIcons.brouillon, AppColors.texteSecondaire),
      StatutBon.enAttente: (AppIcons.horloge, AppColors.orangeTexte),
      StatutBon.valide: (AppIcons.valide, AppColors.vert),
      StatutBon.rejete: (AppIcons.rejete, AppColors.rouge),
    };
    final textes = Theme.of(context).textTheme;
    return Carte(
      marge: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
      child: Row(
        children: [
          for (final MapEntry(key: statut, value: (icone, couleur)) in styles.entries)
            Expanded(
              child: Column(
                children: [
                  Icon(icone, size: 18, color: couleur),
                  const SizedBox(height: 6),
                  Text('${tableau.nombre(statut)}', style: textes.titleLarge),
                  const SizedBox(height: 2),
                  Text(statut.libelle, style: textes.bodySmall),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _NotePeriode extends StatelessWidget {
  const _NotePeriode();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 9),
      child: Text(
        'Bons validés des ${StatistiquesRepository.nombreMois} derniers mois.',
        style: Theme.of(context).textTheme.bodySmall,
      ),
    );
  }
}
