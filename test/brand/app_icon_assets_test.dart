import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import '../../scripts/brand_icon_specs.dart';

/// Checks the generated brand icons without regenerating them. Regenerate with
/// scripts/render_brand_icons.sh.
void main() {
  for (final target in brandIconTargets) {
    test('${target.path} is ${target.px} px', () {
      final file = File(target.path);
      expect(file.existsSync(), isTrue, reason: 'missing ${target.path}');
      final header = _pngHeader(file.readAsBytesSync());
      expect(header.width, target.px);
      expect(header.height, target.px);
    });
  }

  test('iOS app icons have no alpha channel (App Store Connect)', () {
    for (final target in brandIconTargets) {
      if (target.kind == BrandIconKind.launchMark) continue;
      final header = _pngHeader(File(target.path).readAsBytesSync());
      // Colour type 2 is RGB; 4 and 6 include alpha.
      expect(
        header.colourType,
        2,
        reason: '${target.path} must be RGB with no alpha',
      );
    }
  });

  test('launch screen assets exist', () {
    for (final path in [
      'ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage.png',
      'ios/Runner/Assets.xcassets/LaunchBackground.colorset/Contents.json',
    ]) {
      expect(File(path).existsSync(), isTrue, reason: 'missing $path');
    }
  });
}

class _PngHeader {
  const _PngHeader(this.width, this.height, this.colourType);

  final int width;
  final int height;
  final int colourType;
}

_PngHeader _pngHeader(Uint8List bytes) {
  const signature = [137, 80, 78, 71, 13, 10, 26, 10];
  expect(bytes.length, greaterThan(33));
  expect(bytes.sublist(0, 8), signature, reason: 'not a PNG');
  final data = ByteData.sublistView(bytes);
  // The IHDR chunk follows the signature: length (4), type (4), then data.
  expect(String.fromCharCodes(bytes.sublist(12, 16)), 'IHDR');
  return _PngHeader(data.getUint32(16), data.getUint32(20), bytes[25]);
}
