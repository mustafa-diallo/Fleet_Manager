import 'package:fleet_manager/services/ocr/ocr_service.dart';
import 'package:fleet_manager/services/preparation_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/donnees/valeurs_attendues.dart';
import 'images_tickets.dart';

/// Lit les trois images originales du sujet avec ML Kit, comme le fait
/// l'application. À lancer sur un téléphone ou un émulateur :
///
///     flutter test integration_test/ocr_tickets_test.dart
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  for (var i = 0; i < 3; i++) {
    testWidgets('ML Kit lit le ticket ${i + 1}', (tester) async {
      await tester.runAsync(() async {
        final image = await preparerImage(imagesTickets[i]);
        final lu = await ServiceOcrMlKit().lire(image);
        debugPrint('Ticket ${i + 1} :\n${lu.lignes.join('\n')}\n${lu.champs.join('\n')}');
        verifierTicket(lu, valeursAttendues[i]);
      });
    });
  }
}
