import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_icons.dart';
import '../screens/dashboard/dashboard_screen.dart';
import '../screens/flotte_screen.dart';
import '../screens/fuel_tickets/bons_screen.dart';
import '../screens/fuel_tickets/scan_screen.dart';
import '../screens/profile/profil_screen.dart';
import '../screens/vehicles/mes_vehicules_screen.dart';
import '../services/app_services.dart';
import '../services/droits.dart';

/// Écrans principaux et barre du bas. Les rubriques dépendent du rôle, mais
/// les droits sont vérifiés de nouveau dans chaque dépôt.
class NavigationPrincipale extends StatefulWidget {
  const NavigationPrincipale({super.key});

  @override
  State<NavigationPrincipale> createState() => _NavigationPrincipaleState();
}

class _NavigationPrincipaleState extends State<NavigationPrincipale> {
  int _onglet = 0;
  final Set<int> _visites = {0};

  void _ouvrir(int onglet) => setState(() {
    _onglet = onglet;
    _visites.add(onglet);
  });

  @override
  Widget build(BuildContext context) {
    final gestion = Services.of(context).session.peut(Permission.voirToutLaFlotte);
    final pages = [
      DashboardScreen(onVoirBons: () => _ouvrir(1)),
      const BonsScreen(),
      if (gestion) const FlotteScreen() else const MesVehiculesScreen(),
      const ProfilScreen(),
    ];

    return PopScope(
      canPop: _onglet == 0,
      onPopInvokedWithResult: (sorti, _) {
        if (!sorti) _ouvrir(0);
      },
      child: Scaffold(
        // Chaque page n'est construite qu'à sa première visite, puis conservée.
        body: IndexedStack(
          index: _onglet,
          children: [
            for (final (i, page) in pages.indexed)
              if (_visites.contains(i)) page else const SizedBox.shrink(),
          ],
        ),
        bottomNavigationBar: _BarreDuBas(
          onglet: _onglet,
          gestion: gestion,
          onChange: _ouvrir,
          onScanner: () => ScanScreen.ouvrir(context),
        ),
      ),
    );
  }
}

class _BarreDuBas extends StatelessWidget {
  const _BarreDuBas({
    required this.onglet,
    required this.gestion,
    required this.onChange,
    required this.onScanner,
  });

  final int onglet;
  final bool gestion;
  final ValueChanged<int> onChange;
  final VoidCallback onScanner;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.carte,
        border: Border(top: BorderSide(color: AppColors.bordure)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 66,
          child: Row(
            children: [
              _rubrique(0, AppIcons.accueil, 'Accueil'),
              _rubrique(1, AppIcons.bon, 'Bons'),
              Expanded(child: _BoutonScanner(onTap: onScanner)),
              _rubrique(2, AppIcons.vehicule, gestion ? 'Flotte' : 'Véhicules'),
              _rubrique(3, AppIcons.conducteur, 'Profil'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _rubrique(int index, IconData icone, String libelle) {
    final actif = index == onglet;
    final couleur = actif ? AppColors.bleu : AppColors.texteSecondaire;
    return Expanded(
      child: Semantics(
        selected: actif,
        button: true,
        child: InkResponse(
          onTap: () => onChange(index),
          radius: 40,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icone, size: 22, color: couleur),
              const SizedBox(height: 5),
              Text(
                libelle,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: actif ? FontWeight.w700 : FontWeight.w600,
                  color: couleur,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BoutonScanner extends StatelessWidget {
  const _BoutonScanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Tooltip(
        message: 'Scanner un ticket',
        child: Material(
          color: AppColors.orange,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: const SizedBox.square(
              dimension: 50,
              child: Icon(
                AppIcons.scan,
                size: 25,
                color: AppColors.marine,
                semanticLabel: 'Scanner un ticket',
              ),
            ),
          ),
        ),
      ),
    );
  }
}
