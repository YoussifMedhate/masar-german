import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

/// Records his voice and plays it back, for the speaking task. Everything here
/// can fail on a device that refuses the microphone, so each step reports a
/// plain result instead of throwing into the UI.
///
/// Playback goes through the app's own small native player (`masar/player`),
/// which uses Android's MediaPlayer, so no media library ships with the app.
class VoiceRecorder {
  VoiceRecorder();

  static const MethodChannel _player = MethodChannel('masar/player');

  final AudioRecorder _recorder = AudioRecorder();
  String? lastPath;

  /// True when the microphone is available and allowed.
  Future<bool> get canRecord async {
    try {
      return await _recorder.hasPermission();
    } catch (_) {
      return false;
    }
  }

  /// Starts a new recording, replacing any earlier one.
  Future<bool> start() async {
    try {
      if (!await _recorder.hasPermission()) return false;
      final dir = await getTemporaryDirectory();
      final path =
          '${dir.path}/masar-say-${DateTime.now().millisecondsSinceEpoch}.m4a';
      await _recorder.start(const RecordConfig(), path: path);
      lastPath = path;
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Stops recording and returns the file path, or null when nothing was saved.
  Future<String?> stop() async {
    try {
      final path = await _recorder.stop();
      if (path == null) return null;
      lastPath = path;
      return path;
    } catch (_) {
      return null;
    }
  }

  /// Plays the last recording. Returns false when there is nothing to play or
  /// the device refuses to play it.
  Future<bool> playLast() async {
    final path = lastPath;
    if (path == null || !File(path).existsSync()) return false;
    try {
      final played = await _player.invokeMethod<bool>('play', {'path': path});
      return played ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> stopPlayback() async {
    try {
      await _player.invokeMethod<bool>('stop');
    } catch (_) {
      // Nothing to stop.
    }
  }

  Future<void> dispose() async {
    try {
      await _recorder.dispose();
    } catch (_) {
      // Already gone.
    }
    await stopPlayback();
  }
}
