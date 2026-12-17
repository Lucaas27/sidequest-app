/// Words for the Feedback row on Profile and the email draft it opens. The
/// draft holds no device, location or account details.
abstract final class FeedbackWording {
  static const rowLabel = 'Feedback';
  static const subject = 'Sidequest feedback';
  static const body =
      'What happened?\n\n\nWhat did you expect?\n\n\nAnything else?\n';
  static const couldNotOpen =
      'Could not open your email app. Check that one is set up.';
}
