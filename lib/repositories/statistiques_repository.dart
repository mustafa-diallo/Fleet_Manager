import '../models/enums.dart';
import '../services/droits.dart';
import 'conducteur_repository.dart';
import 'depot.dart';

/// Une part d'un graphique : libellé et montant ou quantité.
class Part {
  const Part(this.libelle, this.valeur);

  final String libelle;
  final double valeur;
}

class DepenseMois {
  const DepenseMois(this.mois, this.montant);

  final DateTime mois;
  final int montant;
}

class ConsommationVehicule {
  const ConsommationVehicule({
    required this.vehiculeId,
    required this.libelle,
    required this.immatriculation,
    required this.litres,
    required this.moyenne,
  });

  final String vehiculeId;
  final String libelle;
  final String immatriculation;
  final double litres;

  /// En L/100 km, ou `null` avec moins de deux pleins validés.
  final double? moyenne;
}

class TableauDeBord {
  const TableauDeBord({
    required this.vehicules,
    required this.vehiculesActifs,
    required this.conducteurs,
    required this.bonsParStatut,
    required this.litres,
    required this.depensesMois,
    required this.depensesMoisPrecedent,
    required this.depensesParMois,
    required this.parStation,
    required this.parCarburant,
    required this.consommations,
  });

  final int vehicules;
  final int vehiculesActifs;
  final int conducteurs;
  final Map<StatutBon, int> bonsParStatut;
  final double litres;
  final int depensesMois;
  final int depensesMoisPrecedent;
  final List<DepenseMois> depensesParMois;
  final List<Part> parStation;
  final List<Part> parCarburant;
  final List<ConsommationVehicule> consommations;

  int nombre(StatutBon statut) => bonsParStatut[statut] ?? 0;
  int get totalBons => bonsParStatut.values.fold(0, (a, b) => a + b);
}

/// Un plein, réduit à ce qu'exige le calcul de consommation.
class PleinReleve {
  const PleinReleve(this.kilometrage, this.litres);

  final int kilometrage;
  final double litres;
}

/// Consommation en L/100 km, calculée d'un plein à l'autre : le premier plein
/// a servi aux kilomètres d'avant, on ne compte donc que les suivants.
double? consommationMoyenne(List<PleinReleve> pleins) {
  if (pleins.length < 2) return null;
  final tries = [...pleins]..sort((a, b) => a.kilometrage.compareTo(b.kilometrage));
  final distance = tries.last.kilometrage - tries.first.kilometrage;
  if (distance <= 0) return null;
  final litres = tries.skip(1).fold(0.0, (total, p) => total + p.litres);
  return litres / distance * 100;
}

/// Indicateurs calculés en SQL. Seuls les bons validés comptent dans les
/// litres et les dépenses. Les données de démonstration sont toujours à part.
class StatistiquesRepository extends Depot {
  StatistiquesRepository(super.base, super.session);

  static const int nombreMois = 6;

  Future<bool> demoPresente() async {
    final lignes = await db.rawQuery(
      'SELECT COUNT(*) AS n FROM vehicules WHERE demo = 1 AND supprime_le IS NULL',
    );
    return (lignes.first['n']! as int) > 0;
  }

  Future<TableauDeBord> tableauDeBord({bool demo = false, DateTime? maintenant}) async {
    final date = maintenant ?? DateTime.now();
    final mois = DateTime(date.year, date.month);
    final moisSuivant = DateTime(date.year, date.month + 1);
    final debut = DateTime(date.year, date.month - nombreMois + 1);

    // Un conducteur ne reçoit que ses propres chiffres.
    final toutVoir = session.peut(Permission.voirToutLaFlotte);
    final portee = toutVoir ? '' : 'AND c.user_id = ?';
    final base = <Object?>[demo ? 1 : 0, if (!toutVoir) session.moi.id];

    Future<List<Map<String, Object?>>> bons(
      String colonnes, {
      String condition = '',
      List<Object?> valeurs = const [],
      String fin = '',
    }) {
      return db.rawQuery(
        '''
        SELECT $colonnes FROM bons_carburant b
        JOIN conducteurs c ON c.id = b.conducteur_id
        JOIN vehicules v ON v.id = b.vehicule_id
        JOIN stations s ON s.id = b.station_id
        WHERE b.supprime_le IS NULL AND b.demo = ? $portee $condition $fin''',
        [...base, ...valeurs],
      );
    }

    Future<int> depenses(DateTime de, DateTime a) async {
      final lignes = await bons(
        'COALESCE(SUM(b.montant), 0) AS total',
        condition: "AND b.statut = 'valide' AND b.date_heure >= ? AND b.date_heure < ?",
        valeurs: [de.millisecondsSinceEpoch, a.millisecondsSinceEpoch],
      );
      return (lignes.first['total']! as num).toInt();
    }

    Future<List<Part>> repartition(String colonne) async {
      final lignes = await bons(
        '$colonne AS libelle, SUM(b.montant) AS total',
        condition: "AND b.statut = 'valide' AND b.date_heure >= ?",
        valeurs: [debut.millisecondsSinceEpoch],
        fin: 'GROUP BY $colonne ORDER BY total DESC',
      );
      return [
        for (final l in lignes) Part(l['libelle']! as String, (l['total']! as num).toDouble()),
      ];
    }

    final statuts = await bons('b.statut AS statut, COUNT(*) AS n', fin: 'GROUP BY b.statut');
    final litres = await bons(
      'COALESCE(SUM(b.litres), 0) AS total',
      condition: "AND b.statut = 'valide'",
    );

    return TableauDeBord(
      vehicules: await _compter('vehicules', 'archive = 0', demo),
      vehiculesActifs: await _compter('vehicules', "archive = 0 AND etat = 'actif'", demo),
      conducteurs: await _compter(
        'conducteurs',
        'actif = 1 AND ${ConducteurRepository.horsGestion}',
        demo,
      ),
      bonsParStatut: {
        for (final l in statuts) StatutBon.depuis(l['statut']! as String): l['n']! as int,
      },
      litres: (litres.first['total']! as num).toDouble(),
      depensesMois: await depenses(mois, moisSuivant),
      depensesMoisPrecedent: await depenses(DateTime(date.year, date.month - 1), mois),
      depensesParMois: [
        for (var i = 0; i < nombreMois; i++)
          DepenseMois(
            DateTime(debut.year, debut.month + i),
            await depenses(
              DateTime(debut.year, debut.month + i),
              DateTime(debut.year, debut.month + i + 1),
            ),
          ),
      ],
      parStation: await repartition('s.nom'),
      parCarburant: [
        for (final p in await repartition('b.type_carburant'))
          Part(TypeCarburant.depuis(p.libelle).libelle, p.valeur),
      ],
      consommations: _consommations(
        await bons(
          'b.vehicule_id, b.kilometrage, b.litres, v.marque, v.modele, v.immatriculation',
          condition: "AND b.statut = 'valide'",
        ),
      ),
    );
  }

  /// Consommation moyenne d'un véhicule sur tous ses pleins validés.
  Future<double?> consommationVehicule(String vehiculeId) async {
    final lignes = await db.query(
      'bons_carburant',
      columns: ['kilometrage', 'litres'],
      where: "vehicule_id = ? AND statut = 'valide' AND supprime_le IS NULL",
      whereArgs: [vehiculeId],
    );
    return consommationMoyenne(lignes.map(_plein).toList());
  }

  static PleinReleve _plein(Map<String, Object?> l) =>
      PleinReleve((l['kilometrage']! as num).toInt(), (l['litres']! as num).toDouble());

  Future<int> _compter(String table, String condition, bool demo) async {
    final lignes = await db.rawQuery(
      'SELECT COUNT(*) AS n FROM $table '
      'WHERE supprime_le IS NULL AND demo = ? AND $condition',
      [demo ? 1 : 0],
    );
    return lignes.first['n']! as int;
  }

  static List<ConsommationVehicule> _consommations(List<Map<String, Object?>> lignes) {
    final parVehicule = <String, List<Map<String, Object?>>>{};
    for (final ligne in lignes) {
      parVehicule.putIfAbsent(ligne['vehicule_id']! as String, () => []).add(ligne);
    }
    return [
      for (final MapEntry(key: id, value: groupe) in parVehicule.entries)
        ConsommationVehicule(
          vehiculeId: id,
          libelle: '${groupe.first['marque']} ${groupe.first['modele']}',
          immatriculation: groupe.first['immatriculation']! as String,
          litres: groupe.map(_plein).fold(0, (total, p) => total + p.litres),
          moyenne: consommationMoyenne(groupe.map(_plein).toList()),
        ),
    ]..sort((a, b) => b.litres.compareTo(a.litres));
  }
}
