import 'dart:async';

import 'package:flutter_tts/flutter_tts.dart';

abstract interface class NavigationSpeechEngine {
  Future<void> configure(String languageCode);

  Future<void> speak(String message);

  Future<void> stop();

  Future<void> dispose();
}

class FlutterTtsNavigationSpeechEngine implements NavigationSpeechEngine {
  FlutterTts? _tts;
  String? _configuredLanguage;

  FlutterTts get _engine => _tts ??= FlutterTts();

  @override
  Future<void> configure(String languageCode) async {
    try {
      final engine = _engine;
      if (_configuredLanguage != languageCode) {
        await engine.setLanguage(languageCode);
        _configuredLanguage = languageCode;
      }
      await engine.setSpeechRate(.46);
      await engine.setVolume(1);
      await engine.setPitch(1);
      await engine.awaitSpeakCompletion(true);
    } on Object {
      // Voice guidance must never interrupt GPS navigation when the device has
      // no compatible offline TTS engine installed.
    }
  }

  @override
  Future<void> speak(String message) async {
    try {
      await _engine.stop();
      await _engine.speak(message);
    } on Object {
      // Keep the visual guidance available if speech synthesis fails.
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _tts?.stop();
    } on Object {
      // Stopping an unavailable platform engine is harmless.
    }
  }

  @override
  Future<void> dispose() async {
    await stop();
    _tts = null;
    _configuredLanguage = null;
  }
}

class SilentNavigationSpeechEngine implements NavigationSpeechEngine {
  const SilentNavigationSpeechEngine();

  @override
  Future<void> configure(String languageCode) async {}

  @override
  Future<void> dispose() async {}

  @override
  Future<void> speak(String message) async {}

  @override
  Future<void> stop() async {}
}

typedef VoiceAheadMessageBuilder =
    String Function(String instruction, int distanceMeters);
typedef VoiceNowMessageBuilder = String Function(String instruction);

/// Owns speech synthesis and the anti-repetition rules for a navigation trip.
/// Route progress itself remains owned by [NavigationProgressService].
class NavigationVoiceGuidanceService {
  NavigationVoiceGuidanceService({NavigationSpeechEngine? engine})
    : _engine = engine ?? FlutterTtsNavigationSpeechEngine();

  final NavigationSpeechEngine _engine;

  bool _active = false;
  bool _enabled = true;
  String _languageCode = 'en-US';
  String? _lastMessage;
  String? _lastInstructionKey;
  String? _lastStatusKey;
  int _speechGeneration = 0;

  bool get active => _active;
  bool get enabled => _enabled;
  bool get hasLastMessage => _lastMessage != null;

  Future<void> updateConfiguration({
    required bool active,
    required bool enabled,
    required String languageCode,
  }) async {
    final becameAvailable = active && enabled && (!_active || !_enabled);
    final shouldStop = _active && _enabled && (!active || !enabled);
    final languageChanged = _languageCode != languageCode;
    _active = active;
    _enabled = enabled;
    _languageCode = languageCode;
    if (becameAvailable || languageChanged) {
      _lastInstructionKey = null;
      _lastStatusKey = null;
    }
    if (shouldStop) {
      _speechGeneration++;
      await _engine.stop();
    }
  }

  void announceInstruction({
    required int? instructionIndex,
    required String instruction,
    required double distanceMeters,
    required VoiceAheadMessageBuilder aheadMessage,
    required VoiceNowMessageBuilder nowMessage,
  }) {
    if (!_canSpeak || instruction.trim().isEmpty) return;
    final promptedDistance = _promptDistance(distanceMeters);
    final key = '${instructionIndex ?? instruction}:$promptedDistance';
    if (_lastInstructionKey == key) return;
    _lastInstructionKey = key;
    _lastStatusKey = null;
    final message = promptedDistance == 0
        ? nowMessage(instruction)
        : aheadMessage(instruction, promptedDistance);
    _announce(message);
  }

  void announceStatus({required String statusKey, required String message}) {
    if (!_canSpeak || message.trim().isEmpty || _lastStatusKey == statusKey) {
      return;
    }
    _lastStatusKey = statusKey;
    _announce(message);
  }

  Future<void> announceArrival(String message) {
    if (!_canSpeak || message.trim().isEmpty) return Future.value();
    _lastInstructionKey = 'arrival';
    _lastStatusKey = 'arrival';
    return _announce(message);
  }

  Future<bool> repeatLast() async {
    final message = _lastMessage;
    if (!_canSpeak || message == null) return false;
    await _deliver(message);
    return true;
  }

  Future<void> stop() async {
    _speechGeneration++;
    await _engine.stop();
  }

  Future<void> dispose() async {
    _active = false;
    _enabled = false;
    _speechGeneration++;
    await _engine.dispose();
  }

  bool get _canSpeak => _active && _enabled;

  Future<void> _announce(String message) {
    _lastMessage = message;
    final delivery = _deliver(message);
    unawaited(delivery);
    return delivery;
  }

  Future<void> _deliver(String message) async {
    final generation = ++_speechGeneration;
    await _engine.configure(_languageCode);
    if (!_canSpeak || generation != _speechGeneration) return;
    await _engine.speak(message);
  }

  static int _promptDistance(double distanceMeters) {
    if (distanceMeters <= 25) return 0;
    if (distanceMeters <= 75) return 50;
    if (distanceMeters <= 150) return 100;
    if (distanceMeters <= 250) return 200;
    if (distanceMeters <= 400) return 300;
    return ((distanceMeters / 100).ceil() * 100).clamp(500, 5000);
  }
}
