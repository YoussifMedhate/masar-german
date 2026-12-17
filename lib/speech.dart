import 'package:flutter_tts/flutter_tts.dart';

/// Speaks German with the phone's own text-to-speech voice, so pronunciation
/// works offline and costs nothing.
class Speech {
  Speech._();

  static final FlutterTts _tts = FlutterTts();
  static bool _ready = false;

  /// Speaks [text] in German. Returns false when the device has no German
  /// voice or no speech engine, so the caller can say so instead of failing
  /// silently.
  static Future<bool> say(String text) async {
    if (text.trim().isEmpty) return false;
    try {
      if (!_ready) {
        await _tts.setSpeechRate(0.45);
        await _tts.setPitch(1);
        await _tts.awaitSpeakCompletion(true);
        _ready = true;
      }
      final language = await _tts.setLanguage('de-DE');
      if (language == 0) return false;
      await _tts.stop();
      await _tts.speak(text);
      return true;
    } catch (_) {
      return false;
    }
  }
}
