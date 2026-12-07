/// The brand icon files that scripts/render_brand_icons_test.dart writes and
/// test/brand/app_icon_assets_test.dart checks. Paths are relative to the repo
/// root.
enum BrandIconKind {
  /// Full-bleed cobalt, the mark's sun and route, no transparency.
  opaque,

  /// As [opaque], with the mark scaled into the 80% safe zone of a maskable
  /// icon.
  maskable,

  /// The mark with its own rounded cobalt tile on a transparent background,
  /// for the iOS launch screen (the storyboard supplies the background).
  launchMark,
}

class BrandIconTarget {
  const BrandIconTarget(this.path, this.px, this.kind);

  final String path;
  final int px;
  final BrandIconKind kind;
}

const String _appIconSet = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
const String _launchSet = 'ios/Runner/Assets.xcassets/LaunchImage.imageset';

const List<BrandIconTarget> brandIconTargets = [
  // iOS app icon. App Store Connect requires the 1024 px marketing icon to be
  // opaque, so every size here is opaque.
  BrandIconTarget(
    '$_appIconSet/Icon-App-20x20@1x.png',
    20,
    BrandIconKind.opaque,
  ),
  BrandIconTarget(
    '$_appIconSet/Icon-App-20x20@2x.png',
    40,
    BrandIconKind.opaque,
  ),
  BrandIconTarget(
    '$_appIconSet/Icon-App-20x20@3x.png',
    60,
    BrandIconKind.opaque,
  ),
  BrandIconTarget(
    '$_appIconSet/Icon-App-29x29@1x.png',
    29,
    BrandIconKind.opaque,
  ),
  BrandIconTarget(
    '$_appIconSet/Icon-App-29x29@2x.png',
    58,
    BrandIconKind.opaque,
  ),
  BrandIconTarget(
    '$_appIconSet/Icon-App-29x29@3x.png',
    87,
    BrandIconKind.opaque,
  ),
  BrandIconTarget(
    '$_appIconSet/Icon-App-40x40@1x.png',
    40,
    BrandIconKind.opaque,
  ),
  BrandIconTarget(
    '$_appIconSet/Icon-App-40x40@2x.png',
    80,
    BrandIconKind.opaque,
  ),
  BrandIconTarget(
    '$_appIconSet/Icon-App-40x40@3x.png',
    120,
    BrandIconKind.opaque,
  ),
  BrandIconTarget(
    '$_appIconSet/Icon-App-60x60@2x.png',
    120,
    BrandIconKind.opaque,
  ),
  BrandIconTarget(
    '$_appIconSet/Icon-App-60x60@3x.png',
    180,
    BrandIconKind.opaque,
  ),
  BrandIconTarget(
    '$_appIconSet/Icon-App-76x76@1x.png',
    76,
    BrandIconKind.opaque,
  ),
  BrandIconTarget(
    '$_appIconSet/Icon-App-76x76@2x.png',
    152,
    BrandIconKind.opaque,
  ),
  BrandIconTarget(
    '$_appIconSet/Icon-App-83.5x83.5@2x.png',
    167,
    BrandIconKind.opaque,
  ),
  BrandIconTarget(
    '$_appIconSet/Icon-App-1024x1024@1x.png',
    1024,
    BrandIconKind.opaque,
  ),

  // iOS launch screen mark, 168 pt at 1x, 2x and 3x.
  BrandIconTarget('$_launchSet/LaunchImage.png', 168, BrandIconKind.launchMark),
  BrandIconTarget(
    '$_launchSet/LaunchImage@2x.png',
    336,
    BrandIconKind.launchMark,
  ),
  BrandIconTarget(
    '$_launchSet/LaunchImage@3x.png',
    504,
    BrandIconKind.launchMark,
  ),

  // Web favicon and manifest icons.
  BrandIconTarget('web/favicon.png', 32, BrandIconKind.opaque),
  BrandIconTarget('web/icons/Icon-192.png', 192, BrandIconKind.opaque),
  BrandIconTarget('web/icons/Icon-512.png', 512, BrandIconKind.opaque),
  BrandIconTarget(
    'web/icons/Icon-maskable-192.png',
    192,
    BrandIconKind.maskable,
  ),
  BrandIconTarget(
    'web/icons/Icon-maskable-512.png',
    512,
    BrandIconKind.maskable,
  ),
];
