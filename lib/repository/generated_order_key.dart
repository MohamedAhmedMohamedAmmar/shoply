import 'dart:math';

import 'package:flutter/foundation.dart' show visibleForTesting;

@visibleForTesting
String generatedOrderKey() {
  const chars =
      'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-';
  final random = Random.secure();
  return List.generate(32, (_) => chars[random.nextInt(chars.length)]).join();
}
