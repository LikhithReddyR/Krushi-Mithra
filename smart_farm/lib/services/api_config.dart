class ApiConfig {
  static const String geminiApiKey = 'AIzaSyBA2LZdMYJ3jfWbpSM6O-R1Cs9Fwp86fqM';
  static const String dataGovApiKey = '579b464db66ec23bdd0000010df5a24142f0465c7dd424d7f0067f23';
  static const String mandiPricesResourceId = '9ef84268-d588-465a-a308-a864a43d0070';

  /// Official Karnataka Cadastral & Land Records Backend API Gateway
  /// In production, points to Krushi Mitra backend which connects to Karnataka KGIS / Bhoomi WFS/WMS
  static const String karnatakaCadastralApiUrl = String.fromEnvironment(
    'KRUSHI_CADASTRAL_API_URL',
    defaultValue: '', // When blank, gracefully uses local high-fidelity Cadastral Mock Engine
  );
  static const String karnatakaCadastralApiKey = String.fromEnvironment(
    'KRUSHI_CADASTRAL_API_KEY',
    defaultValue: '',
  );
}
