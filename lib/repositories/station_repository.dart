import '../core/utils/erreurs.dart';
import '../core/utils/normalisation.dart';
import '../models/enums.dart';
import '../models/station.dart';
import '../models/suivi.dart';
import '../services/droits.dart';
import 'depot.dart';

class StationRepository extends Depot {
  StationRepository(super.base, super.session);

  Future<List<Station>> lister({String recherche = '', bool activesSeulement = false}) async {
    final lignes = await db.query(
      'stations',
      where: 'supprime_le IS NULL ${activesSeulement ? 'AND actif = 1' : ''}',
      orderBy: 'actif DESC, nom COLLATE NOCASE',
    );
    final cle = Normalisation.cle(recherche);
    return lignes
        .map(Station.depuisLigne)
        .where((s) => Normalisation.cle('${s.nom} ${s.ville}').contains(cle))
        .toList();
  }

  Future<Station?> parId(String id) async {
    final lignes = await db.query('stations', where: 'id = ?', whereArgs: [id]);
    return lignes.isEmpty ? null : Station.depuisLigne(lignes.first);
  }

  Future<void> enregistrer({
    required String id,
    required String nom,
    required String ville,
    required String adresse,
    required String contact,
    required List<TypeCarburant> carburants,
    bool actif = true,
  }) async {
    session.exiger(Permission.gererFlotte);
    if (carburants.isEmpty) {
      throw const ErreurMetier('Choisissez au moins un carburant.');
    }
    final homonymes = (await lister()).where(
      (s) => s.id != id && Normalisation.cle(s.nom) == Normalisation.cle(nom),
    );
    if (homonymes.isNotEmpty) {
      throw const ErreurMetier('Une station porte déjà ce nom.');
    }
    final station = Station(
      id: id,
      nom: nom.trim(),
      ville: ville.trim(),
      adresse: adresse.trim(),
      contact: contact.trim(),
      carburants: carburants,
      actif: actif,
      suivi: Suivi.nouveau(),
    );
    await transaction((t) => ecrire(t, 'stations', station.versLigne()));
  }

  Future<void> changerActif(Station station, {required bool actif}) async {
    session.exiger(Permission.gererFlotte);
    await transaction(
      (t) => ecrire(t, 'stations', {...station.versLigne(), 'actif': actif ? 1 : 0}),
    );
  }
}
