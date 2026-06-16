/// Predefined quick-reply templates shown as chips.
/// Inspired by inDrive / Rapido style.

class ChatTemplates {
  ChatTemplates._();

  /// Templates shown to the PASSENGER (user)
  static const List<String> userTemplates = [
    "On my way 🚶",
    "I'm at the pickup",
    "Please hurry",
    "Wait 2 minutes",
    "Can't find you",
    "Which entrance?",
    "OK 👍",
  ];

  /// Templates shown to the DRIVER
  static const List<String> driverTemplates = [
    "On my way 🚗",
    "Almost there",
    "I've arrived",
    "Wait a moment",
    "Call me please",
    "I'm outside",
    "OK 👍",
  ];
}
