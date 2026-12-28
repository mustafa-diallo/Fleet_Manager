import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'services/app_services.dart';
import 'services/auth_service.dart';
import 'services/configuration_firebase.dart';
import 'services/distant/source_firestore.dart';
import 'services/ocr/ocr_service.dart';
import 'services/reseau.dart';
import 'services/selecteur_image.dart';
import 'services/stockage_images.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!ConfigurationFirebase.estComplete) {
    runApp(const ApplicationNonConfiguree());
    return;
  }

  await Firebase.initializeApp(options: ConfigurationFirebase.options);
  final firestore = FirebaseFirestore.instance;
  // SQLite est la seule base locale : pas de second cache à côté.
  firestore.settings = const Settings(persistenceEnabled: false);

  runApp(
    FleetManagerApp(
      services: AppServices(
        auth: ServiceAuthFirebase(FirebaseAuth.instance, firestore),
        distant: SourceFirestore(firestore),
        reseau: ReseauAndroid(),
        ocr: ServiceOcrMlKit(),
        selecteur: SelecteurImageAndroid(),
        images: StockageImagesFichiers(),
      ),
    ),
  );
}
