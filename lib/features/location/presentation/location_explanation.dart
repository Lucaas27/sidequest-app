import 'package:material_ui/material_ui.dart';

import '../../../core/market/launch_cities.dart';
import '../../../core/theme/app_spacing.dart';

/// The words shown before the phone asks for location. One copy, used on first
/// launch and when location is turned back on in Profile. It matches the
/// location rows in docs/PRIVACY.md.
const String locationExplanationTitle = 'Find activities near you';

const String locationExplanationBody =
    'Sidequest uses your location to find things to do nearby and to show how '
    'far they are. To run the search, your position is rounded to about 110 '
    'metres and sent to our server and the listing providers. It is not saved '
    'to your account.';

const String locationExplanationCityLine =
    'Prefer not to share it? Choose a city and we will show things near the '
    'middle of it instead. You can change this in Profile at any time.';

/// Asks which way the person wants to go. True: use my location. False: choose
/// a city. Both buttons are the same size and style. Closing is not possible
/// without choosing, so the answer is never guessed.
Future<bool> showLocationExplanation(BuildContext context) async {
  final answer = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) => const _LocationExplanationDialog(),
  );
  return answer ?? false;
}

class _LocationExplanationDialog extends StatelessWidget {
  const _LocationExplanationDialog();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      key: const Key('locationExplanation'),
      title: const Text(locationExplanationTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text(locationExplanationBody),
            SizedBox(height: AppSpacing.x4),
            Text(locationExplanationCityLine),
          ],
        ),
      ),
      actionsOverflowButtonSpacing: AppSpacing.x2,
      actionsOverflowDirection: VerticalDirection.down,
      actionsOverflowAlignment: OverflowBarAlignment.center,
      actions: [
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Use my location'),
          ),
        ),
        const SizedBox(height: AppSpacing.x2),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Choose a city'),
          ),
        ),
      ],
    );
  }
}

/// The city list. Returns the chosen city, or null when closed.
Future<String?> showCityPicker(BuildContext context) {
  return showDialog<String>(
    context: context,
    builder: (context) => SimpleDialog(
      title: const Text('Choose your city'),
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(24, 0, 24, 12),
          child: Text(
            'The feed will be centred on the city you pick. Results are '
            'shown near its middle, not near you.',
          ),
        ),
        for (final city in launchCities.keys)
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, city),
            child: Text(city),
          ),
      ],
    ),
  );
}
