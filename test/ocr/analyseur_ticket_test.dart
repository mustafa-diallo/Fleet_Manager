import 'package:fleet_manager/models/enums.dart';
import 'package:fleet_manager/services/ocr/analyseur_ticket.dart';
import 'package:fleet_manager/services/ocr/element_texte.dart';
import 'package:fleet_manager/services/ocr/nombres_ticket.dart';
import 'package:fleet_manager/services/ocr/ticket_lu.dart';
import 'package:flutter_test/flutter_test.dart';

import '../donnees/captures_ocr.dart';
import '../donnees/valeurs_attendues.dart';

void main() {
  group('Nombres', () {
    test('séparateurs de milliers et unités', () {
      expect(lireEntier('64 175 FCFA'), 64175);
      expect(lireEntier('64.175 F CFA'), 64175);
      expect(lireEntier('184 320 km'), 184320);
      expect(lireEntier('755,00 FCFA/L'), 755);
      expect(lireEntier('FCFA'), isNull);
    });
    test('litres avec point ou virgule', () {
      expect(lireDecimal('85.00 L'), 85);
      expect(lireDecimal('42,30 l'), 42.3);
      expect(lireDecimal('120 L'), 120);
    });
    test('lettres confondues avec des chiffres', () {
      expect(lireEntier('9O 6OO FCFA'), 90600);
      expect(lireEntier('l84 32O km'), 184320);
    });
  });

  for (final (nom, captures) in [
    ('image originale', captureOriginal),
    ('photo inclinée et bruitée', capturePhoto),
  ]) {
    group('Tickets du sujet, $nom', () {
      for (var i = 0; i < 3; i++) {
        test('ticket ${i + 1}', () {
          final lu = AnalyseurTicket.depuisElements(captures[i]).analyser();
          verifierTicket(lu, valeursAttendues[i]);
        });
      }
    });
  }

  group('Autres formats de ticket', () {
    TicketLu lire(List<String> lignes) => AnalyseurTicket.depuisLignes(lignes).analyser();

    test('libellés différents, sans deux-points', () {
      final lu = lire([
        'STATION BAOBAB KAOLACK',
        'Date 03.11.2026  Heure 9h05',
        'N° BON  BC-2026-0099',
        'Immat. AA 123 BB',
        'Chauffeur Fatou NDIAYE',
        'Compteur 45 210 km',
        'Carburant Diesel',
        'Volume 30,5 litres',
        'P.U. 755 F/L',
        'NET A PAYER 23 028 F CFA',
      ]);
      expect(lu.numeroBon.valeur, 'BC-2026-0099');
      expect(lu.dateHeure.valeur, DateTime(2026, 11, 3, 9, 5));
      expect(lu.immatriculation.valeur, 'AA-123-BB');
      expect(lu.conducteur.valeur, 'Fatou NDIAYE');
      expect(lu.kilometrage.valeur, 45210);
      expect(lu.carburant.valeur, TypeCarburant.gasoil);
      expect(lu.litres.valeur, 30.5);
      expect(lu.prixUnitaire.valeur, 755);
      expect(lu.montant.valeur, 23028);
    });

    test('fautes de lecture dans les libellés', () {
      final lu = lire([
        'Kilornetrage: 96 750 krn',
        'Quantlte : 42.30 L',
        'P1aque : DK-883O-CD',
        'Prodult : GAS0IL',
      ]);
      expect(lu.kilometrage.valeur, 96750);
      expect(lu.litres.valeur, 42.3);
      expect(lu.immatriculation.valeur, 'DK-8830-CD');
      expect(lu.carburant.valeur, TypeCarburant.gasoil);
    });

    test('un montant incohérent rend les trois valeurs incertaines', () {
      final lu = lire(['Quantite : 85.00 L', 'Prix unit. : 755 FCFA/L', 'TOTAL : 84 175 FCFA']);
      expect(lu.litres.confiance, Confiance.incertain);
      expect(lu.prixUnitaire.confiance, Confiance.incertain);
      expect(lu.montant.confiance, Confiance.incertain);
    });

    test('une valeur manquante est déduite, mais reste à vérifier', () {
      final lu = lire(['Quantite : 85.00 L', 'Prix unit. : 755 FCFA/L']);
      expect(lu.montant.valeur, 64175);
      expect(lu.montant.confiance, Confiance.incertain);
    });

    test("le mode de paiement n'est jamais pris pour un numéro de bon", () {
      final lu = lire(['TICKET DE CAISSE N° 017394', 'Paiement : Bon de carburant']);
      expect(lu.numeroBon.valeur, isNull);
    });

    test('une image sans ticket est déclarée illisible', () {
      expect(lire(['Bonjour', 'à demain']).illisible, isTrue);
      expect(AnalyseurTicket.depuisElements(const []).analyser().illisible, isTrue);
    });
  });

  test('une forte inclinaison connue est redressée', () {
    // Même ticket, tourné de 12 degrés, angle fourni par le moteur OCR.
    final tournes = [for (final e in captureOriginal[0]) tourner(e, 12)];
    verifierTicket(AnalyseurTicket.depuisElements(tournes).analyser(), valeursAttendues[0]);
  });
}

ElementTexte tourner(ElementTexte e, double degres) {
  const sinus = 0.20791169;
  const cosinus = 0.97814760;
  assert(degres == 12, 'Sinus et cosinus calculés pour 12 degrés.');
  return ElementTexte(
    texte: e.texte,
    centreX: e.centreX * cosinus - e.centreY * sinus,
    centreY: e.centreX * sinus + e.centreY * cosinus,
    hauteur: e.hauteur,
    angle: degres,
  );
}
