import 'package:flutter/foundation.dart';

/// Registro en memoria para fotos subidas desde la galería del dispositivo.
/// Usa referencias con prefijo `mem://` para integrarse sin cambios en modelos de URL.
abstract final class LocalImageStore {
  static const String schemePrefix = 'mem://';
  static final Map<String, Uint8List> _bytesByKey = {};
  static int _sequence = 0;

  static String saveBytes(Uint8List bytes) {
    _sequence++;
    final String key =
        '$schemePrefix${DateTime.now().millisecondsSinceEpoch}_$_sequence';
    _bytesByKey[key] = bytes;
    return key;
  }

  static bool isLocalKey(String source) => source.startsWith(schemePrefix);

  static Uint8List? getBytes(String key) => _bytesByKey[key];
}
