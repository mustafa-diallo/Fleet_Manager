import 'package:flutter/widgets.dart';

import '../core/utils/erreurs.dart';
import '../database/base_locale.dart';
import '../database/donnees_demo.dart';
import '../models/utilisateur.dart';
import '../repositories/affectation_repository.dart';
import '../repositories/bon_repository.dart';
import '../repositories/conducteur_repository.dart';
import '../repositories/station_repository.dart';
import '../repositories/statistiques_repository.dart';
import '../repositories/utilisateur_repository.dart';
import '../repositories/vehicule_repository.dart';
import 'auth_service.dart';
import 'distant/source_distante.dart';
import 'ocr/ocr_service.dart';
import 'reseau.dart';
import 'selecteur_image.dart';
import 'session.dart';
import 'stockage_images.dart';
import 'sync_service.dart';

/// Assemble les services et les dépôts, et gère l'ouverture de session.
class AppServices {
  AppServices({
    required this.auth,
    required this.distant,
    required this.reseau,
    required this.ocr,
    required this.selecteur,
    required this.images,
    BaseLocale? base,
  }) : base = base ?? BaseLocale();

  final ServiceAuth auth;
  final SourceDistante distant;
  final Reseau reseau;
  final ServiceOcr ocr;
  final SelecteurImage selecteur;
  final StockageImages images;
  final BaseLocale base;

  final Session session = Session();

  late final SyncService sync = SyncService(
    base: base,
    session: session,
    distant: distant,
    reseau: reseau,
    images: images,
  );
  late final UtilisateurRepository utilisateurs = UtilisateurRepository(base, session);
  late final StationRepository stations = StationRepository(base, session);
  late final VehiculeRepository vehicules = VehiculeRepository(base, session, images);
  late final ConducteurRepository conducteurs = ConducteurRepository(base, session, images);
  late final AffectationRepository affectations = AffectationRepository(base, session);
  late final BonRepository bons = BonRepository(base, session, images);
  late final StatistiquesRepository statistiques = StatistiquesRepository(base, session);
  late final DonneesDemo demo = DonneesDemo(base, session);

  /// Rouvre la session de la dernière utilisation, même sans connexion.
  Future<void> restaurerSession() async {
    final uid = await auth.uidMemorise();
    if (uid == null) return;
    try {
      await _ouvrir(uid);
    } on ErreurReseau {
      // Première ouverture interrompue : il faudra se reconnecter en ligne.
      await deconnecter();
    }
  }

  Future<void> connecter(String email, String motDePasse) async {
    await _ouvrir(await auth.connecter(email, motDePasse));
  }

  Future<void> inscrire(DemandeInscription demande) async {
    await _ouvrir(await auth.inscrire(demande));
  }

  Future<void> deconnecter() async {
    await sync.arreter();
    session.fermer();
    await auth.deconnecter();
    await base.fermer();
  }

  Future<void> _ouvrir(String uid) async {
    await base.ouvrir(uid);
    var profil = await utilisateurs.parId(uid);
    if (profil == null) {
      // Première connexion sur ce téléphone : le profil vient du serveur.
      final distante = await distant.lireUtilisateur(uid);
      if (distante == null) {
        await auth.deconnecter();
        await base.fermer();
        throw const ErreurMetier('Aucun profil ne correspond à ce compte.');
      }
      profil = Utilisateur.depuisLigne({
        ...distante,
        'statut_sync': 'synchronise',
        'version_distante': distante['version'],
      });
      await base.db.insert('users', profil.versLigne());
    }
    session.ouvrir(profil);
    await sync.demarrer();
    // Sans attendre : l'écran s'affiche tout de suite avec les données locales.
    sync.synchroniser(forcer: true).ignore();
  }
}

/// Rend les services accessibles à tous les écrans.
class Services extends InheritedWidget {
  const Services({required this.services, required super.child, super.key});

  final AppServices services;

  static AppServices of(BuildContext context) {
    // Les services ne changent jamais : inutile de s'abonner.
    final element = context.getElementForInheritedWidgetOfExactType<Services>();
    return (element!.widget as Services).services;
  }

  @override
  bool updateShouldNotify(Services ancien) => false;
}
