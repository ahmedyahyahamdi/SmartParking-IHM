import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

const _sampleRate = 44100;
const _durationSeconds = 2.5;

void main() {
  final sampleCount = (_sampleRate * _durationSeconds).round();
  final dataLength = sampleCount * 2;
  final bytes = ByteData(44 + dataLength);

  void writeAscii(int offset, String value) {
    for (var index = 0; index < value.length; index++) {
      bytes.setUint8(offset + index, value.codeUnitAt(index));
    }
  }

  writeAscii(0, 'RIFF');
  bytes.setUint32(4, 36 + dataLength, Endian.little);
  writeAscii(8, 'WAVE');
  writeAscii(12, 'fmt ');
  bytes.setUint32(16, 16, Endian.little);
  bytes.setUint16(20, 1, Endian.little);
  bytes.setUint16(22, 1, Endian.little);
  bytes.setUint32(24, _sampleRate, Endian.little);
  bytes.setUint32(28, _sampleRate * 2, Endian.little);
  bytes.setUint16(32, 2, Endian.little);
  bytes.setUint16(34, 16, Endian.little);
  writeAscii(36, 'data');
  bytes.setUint32(40, dataLength, Endian.little);

  const notes = <({double start, double frequency})>[
    (start: 0, frequency: 523.25),
    (start: .28, frequency: 659.25),
    (start: .56, frequency: 783.99),
  ];
  for (var index = 0; index < sampleCount; index++) {
    final time = index / _sampleRate;
    var sample = 0.0;
    for (final note in notes) {
      final elapsed = time - note.start;
      if (elapsed < 0) continue;
      final attack = math.min(1.0, elapsed / .025);
      final decay = math.exp(-2.25 * elapsed);
      final fundamental = math.sin(2 * math.pi * note.frequency * elapsed);
      final shimmer =
          .24 * math.sin(2 * math.pi * note.frequency * 2 * elapsed);
      sample += attack * decay * (fundamental + shimmer);
    }
    final fadeOut = time < 1.9
        ? 1.0
        : math.max(0.0, (_durationSeconds - time) / .6);
    final normalized = (sample * fadeOut * .19).clamp(-.95, .95);
    bytes.setInt16(44 + index * 2, (normalized * 32767).round(), Endian.little);
  }

  final projectRoot = File.fromUri(Platform.script).parent.parent;
  final output = File(
    '${projectRoot.path}${Platform.pathSeparator}assets'
    '${Platform.pathSeparator}audio${Platform.pathSeparator}'
    'arrival_confirmation.wav',
  );
  output.parent.createSync(recursive: true);
  output.writeAsBytesSync(bytes.buffer.asUint8List(), flush: true);
}
