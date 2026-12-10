import 'package:audioplayers/audioplayers.dart';

abstract interface class ArrivalSoundPlayer {
  Future<void> play();

  Future<void> dispose();
}

class AssetArrivalSoundPlayer implements ArrivalSoundPlayer {
  AssetArrivalSoundPlayer({AudioPlayer? player}) : _player = player;

  static const assetPath = 'audio/arrival_confirmation.wav';

  AudioPlayer? _player;

  @override
  Future<void> play() async {
    try {
      final player = _player ??= AudioPlayer();
      await player.stop();
      await player.play(
        AssetSource(assetPath),
        volume: .85,
        mode: PlayerMode.lowLatency,
      );
    } on Object {
      // A sound failure must never block the arrival confirmation workflow.
    }
  }

  @override
  Future<void> dispose() async {
    final player = _player;
    _player = null;
    await player?.dispose();
  }
}
