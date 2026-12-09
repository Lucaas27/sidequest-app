import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../activities/domain/activity.dart';

/// The activity photo: [Activity.imageUrl] when there is one, else the
/// bundled asset, else a placeholder block. A URL that fails to load falls
/// back the same way.
class ActivityImage extends StatelessWidget {
  const ActivityImage({required this.activity, super.key});

  final Activity activity;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final placeholder = ColoredBox(
      color: scheme.surfaceContainer,
      child: Center(
        child: Icon(LucideIcons.image, color: scheme.onSurfaceVariant),
      ),
    );
    final asset = activity.imageAsset;
    Widget fromAsset() => asset == null
        ? placeholder
        : Image.asset(
            asset,
            width: double.infinity,
            fit: BoxFit.cover,
            excludeFromSemantics: true,
            errorBuilder: (_, _, _) => placeholder,
          );
    final url = activity.imageUrl;
    if (url == null) return fromAsset();
    // Ask for a decode near the displayed size, not the full photo.
    return LayoutBuilder(
      builder: (context, constraints) {
        final dpr = MediaQuery.devicePixelRatioOf(context);
        final width = constraints.maxWidth;
        return Image.network(
          url,
          width: double.infinity,
          fit: BoxFit.cover,
          cacheWidth: width.isFinite ? (width * dpr).ceil() : null,
          excludeFromSemantics: true,
          frameBuilder: (context, child, frame, sync) => Stack(
            fit: StackFit.passthrough,
            children: [
              if (!sync && frame == null) Positioned.fill(child: placeholder),
              AnimatedOpacity(
                opacity: sync || frame != null ? 1 : 0,
                duration: const Duration(milliseconds: 250),
                child: child,
              ),
            ],
          ),
          // A failed remote request stays a neutral placeholder. A bundled
          // photo would hide the failure and suggest it belonged to this item.
          errorBuilder: (_, _, _) => placeholder,
        );
      },
    );
  }
}
