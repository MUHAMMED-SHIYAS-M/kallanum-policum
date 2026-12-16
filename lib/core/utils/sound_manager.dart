import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

/// Plays bundled offline WAV sound effects and haptic feedback safely.
class SoundManager {
  SoundManager._();
  static final SoundManager instance = SoundManager._();

  final AudioPlayer _player = AudioPlayer();
  bool enabled = true;

  Future<void> playTap() async {
    try {
      await HapticFeedback.selectionClick();
      if (!enabled) return;
      await _player.play(AssetSource('sounds/tap.wav'));
    } catch (_) {}
  }

  Future<void> playCardFlip() async {
    try {
      await HapticFeedback.mediumImpact();
      if (!enabled) return;
      await _player.play(AssetSource('sounds/card_flip.wav'));
    } catch (_) {}
  }

  Future<void> playRoundStart() async {
    try {
      await HapticFeedback.lightImpact();
      if (!enabled) return;
      await _player.play(AssetSource('sounds/round_start.wav'));
    } catch (_) {}
  }

  Future<void> playPoliceCorrect() async {
    try {
      await HapticFeedback.heavyImpact();
      if (!enabled) return;
      await _player.play(AssetSource('sounds/police_correct.wav'));
    } catch (_) {}
  }

  Future<void> playKallanEscape() async {
    try {
      await HapticFeedback.vibrate();
      if (!enabled) return;
      await _player.play(AssetSource('sounds/kallan_escape.wav'));
    } catch (_) {}
  }
}
