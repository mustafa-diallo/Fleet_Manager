import 'package:firebase_core/firebase_core.dart';

/// Paramètres Firebase, fournis à la compilation et jamais écrits dans le code
/// publié : `flutter run --dart-define-from-file=config/firebase.json`.
abstract final class ConfigurationFirebase {
  static const String _apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const String _appId = String.fromEnvironment('FIREBASE_APP_ID');
  static const String _projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const String _senderId = String.fromEnvironment('FIREBASE_SENDER_ID');

  static bool get estComplete =>
      _apiKey.isNotEmpty && _appId.isNotEmpty && _projectId.isNotEmpty && _senderId.isNotEmpty;

  static FirebaseOptions get options => const FirebaseOptions(
    apiKey: _apiKey,
    appId: _appId,
    messagingSenderId: _senderId,
    projectId: _projectId,
  );
}
