/// Non-browser stand-in (tests and analysis on the VM).
String? readBrowserStorage(String key) => null;

/// Non-browser stand-in: no campaign console to read settings from.
Future<Map<String, String>> readConsoleConfig() async => const {};

/// Non-browser stand-in: assume a connection.
bool isOnline() => true;
