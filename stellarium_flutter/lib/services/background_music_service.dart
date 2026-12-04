import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Service that manages background music playback across the app.
/// Uses singleton pattern to ensure music persists across all screens.
class BackgroundMusicService {
  BackgroundMusicService._();

  static final BackgroundMusicService instance = BackgroundMusicService._();

  static const String _enabledKey = 'background_music_enabled';

  AudioPlayer? _player;
  bool _isInitialized = false;

  /// Whether the user wants background music. Persisted across launches;
  /// listen to this to keep a toggle in sync.
  final ValueNotifier<bool> enabled = ValueNotifier<bool>(true);

  /// Background music is not played on web, so there is nothing to toggle.
  bool get isSupported => !kIsWeb;

  /// Turn the music on or off, right away, and remember the choice.
  Future<void> setEnabled(bool value) async {
    if (enabled.value == value) return;
    enabled.value = value;
    if (value) {
      // The user asked for the music, so play it even over other audio.
      unawaited(resume());
    } else {
      unawaited(pause());
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_enabledKey, value);
    } catch (e) {
      debugPrint('Error saving background music preference: $e');
    }
  }

  /// Initialize and start playing background music.
  /// Music will loop continuously until stopped.
  Future<void> initialize() async {
    if (_isInitialized) return;

    // Skip audio on web platform (not well supported)
    if (kIsWeb) return;

    debugPrint('BackgroundMusicService: Starting initialization...');

    try {
      final prefs = await SharedPreferences.getInstance();
      enabled.value = prefs.getBool(_enabledKey) ?? true;
    } catch (e) {
      debugPrint('Error loading background music preference: $e');
    }

    try {
      // Play as ambient sound so the app never stops or ducks music, podcasts
      // or calls from other apps. On iOS this also follows the silent switch.
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration(
        avAudioSessionCategory: AVAudioSessionCategory.ambient,
        avAudioSessionMode: AVAudioSessionMode.defaultMode,
        androidAudioAttributes: AndroidAudioAttributes(
          contentType: AndroidAudioContentType.music,
          usage: AndroidAudioUsage.game,
        ),
        androidWillPauseWhenDucked: false,
      ));

      // On Android, taking audio focus is what pauses other apps, so play
      // without requesting it.
      _player = AudioPlayer(
        handleAudioSessionActivation:
            defaultTargetPlatform != TargetPlatform.android,
      );

      debugPrint('BackgroundMusicService: Loading asset...');
      // Load the music from assets with timeout to prevent blocking
      await _player!
          .setAsset('assets/meditation-music-322801.mp3')
          .timeout(const Duration(seconds: 10));

      debugPrint('BackgroundMusicService: Asset loaded, configuring...');

      // Set to loop continuously
      await _player!.setLoopMode(LoopMode.one);

      // Set to maximum volume
      await _player!.setVolume(1.0);

      _isInitialized = true;

      // The user may have muted the music (now or in an earlier launch).
      if (!enabled.value) return;

      // Stay quiet if the user is already listening to something else; they
      // can still start the music with the toggle.
      if (await _isOtherAudioPlaying()) {
        debugPrint('BackgroundMusicService: Other audio playing, not starting');
        return;
      }

      debugPrint('BackgroundMusicService: Starting playback...');
      // play() only completes once playback stops, so don't await it.
      unawaited(_player!.play());
    } catch (e, stack) {
      debugPrint('BackgroundMusicService ERROR: $e');
      debugPrint('BackgroundMusicService STACK: $stack');
      // Clean up on failure
      _player?.dispose();
      _player = null;
    }
  }

  /// Whether another app is playing audio right now.
  Future<bool> _isOtherAudioPlaying() async {
    try {
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        return await AVAudioSession().isOtherAudioPlaying;
      }
      if (defaultTargetPlatform == TargetPlatform.android) {
        return await AndroidAudioManager().isMusicActive();
      }
    } catch (e) {
      debugPrint('Error checking for other audio: $e');
    }
    return false;
  }

  /// Stop the background music.
  Future<void> stop() async {
    try {
      await _player?.stop();
    } catch (e) {
      debugPrint('Error stopping background music: $e');
    }
  }

  /// Pause the background music.
  Future<void> pause() async {
    try {
      await _player?.pause();
    } catch (e) {
      debugPrint('Error pausing background music: $e');
    }
  }

  /// Resume the background music (no-op while the user has it turned off).
  Future<void> resume() async {
    if (!enabled.value || !_isInitialized) return;
    try {
      await _player?.play();
    } catch (e) {
      debugPrint('Error resuming background music: $e');
    }
  }

  /// Set the volume (0.0 to 1.0).
  Future<void> setVolume(double volume) async {
    try {
      await _player?.setVolume(volume.clamp(0.0, 1.0));
    } catch (e) {
      debugPrint('Error setting volume: $e');
    }
  }

  /// Check if music is currently playing.
  bool get isPlaying => _player?.playing ?? false;

  /// Dispose of the audio player resources.
  Future<void> dispose() async {
    await _player?.dispose();
    _player = null;
    _isInitialized = false;
  }
}
