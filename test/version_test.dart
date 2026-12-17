import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:masar_german/design.dart';

/// The About panel used to say "الإصدار 1.3.0" while the app shipped 1.8.0.
/// The version on screen is now checked against pubspec, so it cannot drift.
void main() {
  test('the version shown in the app matches the shipped version', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final match = RegExp(r'^version:\s*([0-9]+\.[0-9]+\.[0-9]+)\+([0-9]+)$', multiLine: true)
        .firstMatch(pubspec);
    expect(match, isNotNull, reason: 'pubspec has no version line');
    expect(appVersion, match!.group(1));
  });
}
