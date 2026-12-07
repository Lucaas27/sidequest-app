// Renders the Sidequest brand icons from the Loop mark (lib/features/shell/
// presentation/loop_mark.dart). Run it with scripts/render_brand_icons.sh, not
// with `flutter test`: it writes files into ios/ and web/.
//
// PNG encoding is done here (dart:io's zlib plus a small chunk writer), so no
// image package is needed.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:sidequest/features/shell/presentation/loop_mark.dart';

import 'brand_icon_specs.dart';

/// The brand background of the app icon (the Loop mark's tile colour).
const ui.Color _iconBackground = ui.Color(0xFF3548EB);

/// Maskable icons keep the mark inside the central 80% safe zone.
const double _maskableScale = 0.8;

void main() {
  testWidgets('render brand icons', (tester) async {
    await tester.runAsync(() async {
      for (final target in brandIconTargets) {
        final rgba = await _render(target);
        final alpha = target.kind == BrandIconKind.launchMark;
        final png = _encodePng(rgba, target.px, target.px, alpha: alpha);
        File(target.path).writeAsBytesSync(png);
        // ignore: avoid_print
        print('wrote ${target.path} (${target.px} px)');
      }
    });
  }, timeout: const Timeout(Duration(minutes: 5)));
}

Future<Uint8List> _render(BrandIconTarget target) async {
  final px = target.px.toDouble();
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder, ui.Rect.fromLTWH(0, 0, px, px));
  switch (target.kind) {
    case BrandIconKind.opaque:
      canvas.drawRect(
        ui.Rect.fromLTWH(0, 0, px, px),
        ui.Paint()..color = _iconBackground,
      );
      LoopMarkPainter(tile: false).paint(canvas, ui.Size(px, px));
    case BrandIconKind.maskable:
      canvas.drawRect(
        ui.Rect.fromLTWH(0, 0, px, px),
        ui.Paint()..color = _iconBackground,
      );
      canvas.translate(px / 2, px / 2);
      canvas.scale(_maskableScale);
      canvas.translate(-px / 2, -px / 2);
      LoopMarkPainter(tile: false).paint(canvas, ui.Size(px, px));
    case BrandIconKind.launchMark:
      LoopMarkPainter().paint(canvas, ui.Size(px, px));
  }
  final image = await recorder.endRecording().toImage(target.px, target.px);
  final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  image.dispose();
  return data!.buffer.asUint8List();
}

/// Encodes RGBA pixels as a non-interlaced 8-bit PNG. With [alpha] false the
/// alpha channel is dropped, so the file is RGB and has no transparency.
Uint8List _encodePng(
  Uint8List rgba,
  int width,
  int height, {
  required bool alpha,
}) {
  final raw = BytesBuilder();
  for (var y = 0; y < height; y++) {
    raw.addByte(0); // filter type: none
    final row = y * width * 4;
    for (var x = 0; x < width; x++) {
      final i = row + x * 4;
      raw.addByte(rgba[i]);
      raw.addByte(rgba[i + 1]);
      raw.addByte(rgba[i + 2]);
      if (alpha) raw.addByte(rgba[i + 3]);
    }
  }
  final out = BytesBuilder()..add(const [137, 80, 78, 71, 13, 10, 26, 10]);

  void chunk(String type, List<int> data) {
    final body = <int>[...type.codeUnits, ...data];
    out.add(_uint32(data.length));
    out.add(body);
    out.add(_uint32(_crc32(body)));
  }

  final header = BytesBuilder()
    ..add(_uint32(width))
    ..add(_uint32(height))
    ..add(const [
      8,
      0,
      0,
      0,
      0,
    ]); // 8-bit depth, colour type, compression, filter, interlace
  // Colour type 6 is RGBA, 2 is RGB.
  final ihdr = header.toBytes();
  ihdr[9] = alpha ? 6 : 2;
  chunk('IHDR', ihdr);
  chunk('IDAT', ZLibCodec().encode(raw.toBytes()));
  chunk('IEND', const []);
  return out.toBytes();
}

Uint8List _uint32(int value) =>
    Uint8List(4)..buffer.asByteData().setUint32(0, value);

final List<int> _crcTable = List<int>.generate(256, (n) {
  var c = n;
  for (var k = 0; k < 8; k++) {
    c = (c & 1) != 0 ? 0xEDB88320 ^ (c >> 1) : c >> 1;
  }
  return c;
});

int _crc32(List<int> bytes) {
  var crc = 0xFFFFFFFF;
  for (final b in bytes) {
    crc = _crcTable[(crc ^ b) & 0xFF] ^ (crc >> 8);
  }
  return crc ^ 0xFFFFFFFF;
}
