import 'package:flutter/material.dart';

import '../../core/theme/app_icons.dart';
import '../../models/enums.dart';
import '../../models/utilisateur.dart';
import '../../services/app_services.dart';
import '../../widgets/badges.dart';
import '../../widgets/carte.dart';
import '../../widgets/champs.dart';
import '../../widgets/dialogues.dart';
import '../../widgets/etats.dart';
import '../../widgets/recherche.dart';

/// Réservé à l'administrateur : rôles et activation des comptes.
class UtilisateursScreen extends StatefulWidget {
  const UtilisateursScreen({super.key});

  @override
  State<UtilisateursScreen> createState() => _UtilisateursScreenState();
}

class _UtilisateursScreenState extends State<UtilisateursScreen> {
  String _recherche = '';

  Future<void> _gerer(Utilisateur utilisateur) => showModalBottomSheet<void>(
    context: context,
    builder: (_) => _PanneauUtilisateur(utilisateur),
  );

  @override
  Widget build(BuildContext context) {
    final monId = Services.of(context).session.moi.id;
    return Scaffold(
      appBar: AppBar(title: const Text('Utilisateurs et rôles')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
            child: BarreRecherche(
              indice: 'Nom ou email',
              onChange: (v) => setState(() => _recherche = v),
            ),
          ),
          Expanded(
            child: Chargeur<List<Utilisateur>>(
              cle: _recherche,
              charger: (s) => s.utilisateurs.lister(recherche: _recherche),
              construire: (context, utilisateurs) => utilisateurs.isEmpty
                  ? const EtatVide(
                      icone: AppIcons.conducteurs,
                      titre: 'Aucun utilisateur trouvé',
                      message: 'Les comptes apparaissent ici après leur inscription.',
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                      children: [
                        for (final u in utilisateurs)
                          _CarteUtilisateur(
                            u,
                            moi: u.id == monId,
                            onTap: u.id == monId ? null : () => _gerer(u),
                          ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CarteUtilisateur extends StatelessWidget {
  const _CarteUtilisateur(this.utilisateur, {required this.moi, required this.onTap});

  final Utilisateur utilisateur;
  final bool moi;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Carte(
        marge: const EdgeInsets.all(14),
        onTap: onTap,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    moi ? '${utilisateur.nomComplet} (vous)' : utilisateur.nomComplet,
                    style: textes.titleMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(utilisateur.email, style: textes.bodySmall, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 7),
                  Text(utilisateur.role.libelle, style: textes.titleSmall),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Pastille.actif(actif: utilisateur.actif),
          ],
        ),
      ),
    );
  }
}

class _PanneauUtilisateur extends StatefulWidget {
  const _PanneauUtilisateur(this.utilisateur);

  final Utilisateur utilisateur;

  @override
  State<_PanneauUtilisateur> createState() => _PanneauUtilisateurState();
}

class _PanneauUtilisateurState extends State<_PanneauUtilisateur> {
  late RoleUtilisateur _role = widget.utilisateur.role;
  late bool _actif = widget.utilisateur.actif;
  bool _enCours = false;

  Future<void> _enregistrer() async {
    setState(() => _enCours = true);
    final depot = Services.of(context).utilisateurs;
    final u = widget.utilisateur;
    try {
      if (_role != u.role) await depot.changerRole(u, _role);
      if (_actif != u.actif) await depot.changerActif(u.copie(role: _role), actif: _actif);
      if (!mounted) return;
      Navigator.pop(context);
      afficherSucces(context, 'Compte de ${u.nomComplet} mis à jour.');
    } on Object catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      afficherErreur(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.utilisateur.nomComplet, style: textes.titleLarge),
            Text(widget.utilisateur.email, style: textes.bodySmall),
            const SizedBox(height: 20),
            ChampChoix<RoleUtilisateur>(
              libelle: 'Rôle',
              valeur: _role,
              options: RoleUtilisateur.values,
              afficher: (r) => r.libelle,
              onChange: (r) => setState(() => _role = r!),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Compte actif'),
              subtitle: const Text(
                'Un compte inactif ne peut plus consulter ni modifier de données.',
              ),
              value: _actif,
              onChanged: (v) => setState(() => _actif = v),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _enCours ? null : _enregistrer,
                child: const Text('Enregistrer'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
