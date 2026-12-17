import 'dart:io';

import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

/// Records his voice and plays it back, for the speaking task. Everything here
/// can fail on a device that refuses the microphone, so each step reports a
/// plain result instead of throwing into the UI.
class VoiceRecorder {
  VoiceRecorder();

  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _player = AudioPlayer();
  String? lastPath;
  bool _playing = false;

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
      await _player.stop();
      await _player.setFilePath(path);
      _playing = true;
      await _player.play();
      _playing = false;
      return true;
    } catch (_) {
      _playing = false;
      return false;
    }
  }

  bool get isPlaying => _playing;

  Future<void> stopPlayback() async {
    try {
      await _player.stop();
    } catch (_) {
      // Nothing to stop.
    }
    _playing = false;
  }

  Future<void> dispose() async {
    try {
      await _recorder.dispose();
    } catch (_) {
      // Already gone.
    }
    try {
      await _player.dispose();
    } catch (_) {
      // Already gone.
    }
  }
}
