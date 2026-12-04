import 'package:flutter/foundation.dart';

import '../../activities/domain/activity.dart';

/// The activities the user saved, oldest first. Held in memory only.
class SavedController extends ChangeNotifier {
  final List<Activity> _saved = [];

  List<Activity> get saved => List.unmodifiable(_saved);

  bool isSaved(String id) => _saved.any((a) => a.id == id);

  void toggle(Activity activity) {
    if (isSaved(activity.id)) {
      _saved.removeWhere((a) => a.id == activity.id);
    } else {
      _saved.add(activity);
    }
    notifyListeners();
  }

  void remove(String id) {
    final before = _saved.length;
    _saved.removeWhere((a) => a.id == id);
    if (_saved.length != before) notifyListeners();
  }
}
