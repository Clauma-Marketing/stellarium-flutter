import 'dart:async';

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
      _player = AudioPlayer();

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
