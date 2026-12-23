import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants/app_constants.dart';

/// Bundled sound asset paths (declared under `assets/sounds/`).
abstract final class SoundAssets {
  static const String ping = 'sounds/ping.wav';
  static const String chime = 'sounds/chime.wav';
  static const String adhanShort = 'sounds/adhan_short.mp3';
  static const String adhanFull = 'sounds/adhan_full.mp3';
}

/// In-app sound playback boundary: the Qibla-aligned ping, the dhikr chime and
/// previews of the prayer alert sounds. Replaced by a fake in tests.
abstract interface class SoundService {
  Future<void> playPing();
  Future<void> playChime();

  /// Plays the opening-takbir clip in [voice] (classic by default).
  Future<void> playAdhanShort({AdhanVoice voice = AdhanVoice.classic});

  /// Plays the complete adhan in [voice] (classic by default).
  Future<void> playAdhanFull({AdhanVoice voice = AdhanVoice.classic});

  /// Stops any adhan preview that is currently playing.
  Future<void> stopAdhan();

  Future<void> dispose();
}

/// [SoundService] backed by `audioplayers` and bundled assets (no streaming).
/// Playback failures are swallowed — sound is a nice-to-have, never a crash.
class AudioPlayersSoundService implements SoundService {
  AudioPlayer? _pingPlayer;
  AudioPlayer? _chimePlayer;
  AudioPlayer? _adhanPlayer;

  Future<void> _play(AudioPlayer player, String asset) async {
    try {
      await player.stop();
      await player.play(AssetSource(asset));
    } catch (_) {
      // Audio unavailable (e.g. emulator without an audio device): stay quiet.
    }
  }

  @override
  Future<void> playPing() {
    final player = _pingPlayer ??= AudioPlayer();
    return _play(player, SoundAssets.ping);
  }

  @override
  Future<void> playChime() {
    final player = _chimePlayer ??= AudioPlayer();
    return _play(player, SoundAssets.chime);
  }

  @override
  Future<void> playAdhanShort({AdhanVoice voice = AdhanVoice.classic}) {
    final player = _adhanPlayer ??= AudioPlayer();
    return _play(player, voice.shortAsset);
  }

  @override
  Future<void> playAdhanFull({AdhanVoice voice = AdhanVoice.classic}) {
    final player = _adhanPlayer ??= AudioPlayer();
    return _play(player, voice.fullAsset);
  }

  @override
  Future<void> stopAdhan() async {
    try {
      await _adhanPlayer?.stop();
    } catch (_) {
      // Ignore: nothing to stop.
    }
  }

  @override
  Future<void> dispose() async {
    for (final player in [_pingPlayer, _chimePlayer, _adhanPlayer]) {
      try {
        await player?.dispose();
      } catch (_) {
        // Ignore disposal failures.
      }
    }
    _pingPlayer = null;
    _chimePlayer = null;
    _adhanPlayer = null;
  }
}

/// App-wide sound player. Overridden with a fake in widget tests.
final soundServiceProvider = Provider<SoundService>((ref) {
  final service = AudioPlayersSoundService();
  ref.onDispose(service.dispose);
  return service;
});
