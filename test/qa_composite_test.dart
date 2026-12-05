import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

Future<ui.Image> _decode(File file) async {
  final codec = await ui.instantiateImageCodec(await file.readAsBytes());
  return (await codec.getNextFrame()).image;
}

Future<void> _compose(String fileName) async {
  final root = Directory(r'E:\MSI\Documents\9raya\master\ihm\application');
  final reference = await _decode(
    File('${root.path}/design_references/$fileName'),
  );
  final implementation = await _decode(
    File('${root.path}/test/goldens/$fileName'),
  );

  const panelWidth = 471.0;
  const panelHeight = 837.0;
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawColor(const ui.Color(0xFFF2F5FA), ui.BlendMode.src);
  canvas.drawImageRect(
    reference,
    ui.Rect.fromLTWH(
      0,
      0,
      reference.width.toDouble(),
      reference.height.toDouble(),
    ),
    const ui.Rect.fromLTWH(0, 0, panelWidth, panelHeight),
    ui.Paint()..filterQuality = ui.FilterQuality.high,
  );
  canvas.drawImageRect(
    implementation,
    ui.Rect.fromLTWH(
      0,
      0,
      implementation.width.toDouble(),
      implementation.height.toDouble(),
    ),
    const ui.Rect.fromLTWH(panelWidth, 0, panelWidth, panelHeight),
    ui.Paint()..filterQuality = ui.FilterQuality.high,
  );

  final output = await recorder.endRecording().toImage(942, 837);
  final png = await output.toByteData(format: ui.ImageByteFormat.png);
  final outputDirectory = Directory('${root.path}/artifacts/design_qa')
    ..createSync(recursive: true);
  await File(
    '${outputDirectory.path}/$fileName',
  ).writeAsBytes(png!.buffer.asUint8List());
  reference.dispose();
  implementation.dispose();
  output.dispose();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('builds side-by-side design QA comparisons', () async {
    const files = <String>[
      '01_home.png',
      '02_available_parking.png',
      '03_parking_details.png',
      '04_booking_confirmation.png',
      '05_navigation.png',
      '06_profile_settings.png',
    ];

    for (final fileName in files) {
      await _compose(fileName);
    }
  });
}
