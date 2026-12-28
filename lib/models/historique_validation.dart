import 'dart:convert';

import 'enums.dart';
import 'suivi.dart';

/// Valeur d'un champ avant et après une modification.
class Changement {
  const Changement(this.champ, this.avant, this.apres);

  final String champ;
  final String avant;
  final String apres;
}

/// Trace d'une décision ou d'une modification sur un bon.
class HistoriqueValidation {
  const HistoriqueValidation({
    required this.id,
    required this.bonId,
    required this.auteurId,
    required this.auteurNom,
    required this.action,
    required this.dateAction,
    required this.suivi,
    this.commentaire,
    this.changements = const [],
  });

  factory HistoriqueValidation.depuisLigne(Map<String, Object?> l) {
    final brut = (l['changements'] as String?) ?? '[]';
    return HistoriqueValidation(
      id: l['id']! as String,
      bonId: l['bon_id']! as String,
      auteurId: l['auteur_id']! as String,
      auteurNom: l['auteur_nom']! as String,
      action: ActionHistorique.depuis(l['action']! as String),
      commentaire: l['commentaire'] as String?,
      changements: [
        for (final c in jsonDecode(brut) as List<Object?>)
          if (c is List<Object?>) Changement(c[0]! as String, c[1]! as String, c[2]! as String),
      ],
      dateAction: dateDepuis(l['date_action']),
      suivi: Suivi.depuisLigne(l),
    );
  }

  final String id;
  final String bonId;
  final String auteurId;
  final String auteurNom;
  final ActionHistorique action;
  final String? commentaire;
  final List<Changement> changements;
  final DateTime dateAction;
  final Suivi suivi;

  Map<String, Object?> versLigne() => {
    'id': id,
    'bon_id': bonId,
    'auteur_id': auteurId,
    'auteur_nom': auteurNom,
    'action': action.code,
    'commentaire': commentaire,
    'changements': jsonEncode([
      for (final c in changements) [c.champ, c.avant, c.apres],
    ]),
    'date_action': dateAction.millisecondsSinceEpoch,
    ...suivi.versLigne(),
  };
}
