import 'dart:math';

/// Crée un identifiant UUID version 4 sur le téléphone, sans réseau.
String nouvelIdentifiant() {
  final hasard = Random.secure();
  final octets = List<int>.generate(16, (_) => hasard.nextInt(256));
  octets[6] = (octets[6] & 0x0f) | 0x40;
  octets[8] = (octets[8] & 0x3f) | 0x80;
  final hexa = octets.map((o) => o.toRadixString(16).padLeft(2, '0')).join();
  return '${hexa.substring(0, 8)}-${hexa.substring(8, 12)}-'
      '${hexa.substring(12, 16)}-${hexa.substring(16, 20)}-${hexa.substring(20)}';
}
