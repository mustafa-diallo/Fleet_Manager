import 'dart:convert';
import 'dart:io';

/// Crée config/firebase.json à partir du fichier téléchargé dans la console :
///
///     dart run tool/configurer_firebase.dart chemin/google-services.json
void main(List<String> arguments) {
  if (arguments.length != 1) {
    stderr.writeln('Usage : dart run tool/configurer_firebase.dart google-services.json');
    exitCode = 64;
    return;
  }
  const paquet = 'sn.fleetmanager.app';
  final donnees = jsonDecode(File(arguments.single).readAsStringSync()) as Map<String, Object?>;
  final projet = donnees['project_info']! as Map<String, Object?>;
  final clients = (donnees['client']! as List<Object?>).cast<Map<String, Object?>>();

  String nomPaquet(Map<String, Object?> client) {
    final info = client['client_info']! as Map<String, Object?>;
    final android = info['android_client_info']! as Map<String, Object?>;
    return android['package_name']! as String;
  }

  final client = clients.where((c) => nomPaquet(c) == paquet).firstOrNull;
  if (client == null) {
    stderr.writeln("Ce fichier ne contient pas l'application $paquet.");
    exitCode = 65;
    return;
  }
  final cles = (client['api_key']! as List<Object?>).cast<Map<String, Object?>>();
  final info = client['client_info']! as Map<String, Object?>;
  final configuration = {
    'FIREBASE_API_KEY': cles.first['current_key'],
    'FIREBASE_APP_ID': info['mobilesdk_app_id'],
    'FIREBASE_PROJECT_ID': projet['project_id'],
    'FIREBASE_SENDER_ID': projet['project_number'],
  };
  File(
    'config/firebase.json',
  ).writeAsStringSync('${const JsonEncoder.withIndent('  ').convert(configuration)}\n');
  stdout.writeln('config/firebase.json créé pour le projet ${projet['project_id']}.');
}
