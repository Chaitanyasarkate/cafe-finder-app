/// Runtime configuration supplied via `--dart-define`.
abstract final class AppConfig {
  /// Google Maps / Places (New) / Routes API key.
  ///
  /// Supply via:
  /// `flutter run --dart-define=GOOGLE_MAPS_API_KEY=your_key_here`
  static const String googleMapsApiKey = String.fromEnvironment(
    'GOOGLE_MAPS_API_KEY',
    defaultValue: 'AIzaSyBetoJ8d_FD3uxEVocRxcdZn2I5Wkd7iyQ',
  );

  /// Gemini API key for review summarization & natural-language filter parsing.
  ///
  /// Supply via:
  /// `flutter run --dart-define=GEMINI_API_KEY=your_key_here`
  static const String geminiApiKey = String.fromEnvironment(
    'GEMINI_API_KEY',
    defaultValue: 'AQ.Ab8RN6Ic8PC-U4FmtQD9-fH8uO3H2ohzXDrnzlm15ggNmz8zsw',
  );

  static bool get hasGoogleMapsApiKey => googleMapsApiKey.trim().isNotEmpty;

  static bool get hasGeminiApiKey => geminiApiKey.trim().isNotEmpty;
}
