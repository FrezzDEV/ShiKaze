class AppConfig {
  const AppConfig({
    required this.apiBaseUrl,
    required this.mangaParserApiBaseUrl,
    required this.supabaseUrl,
    required this.supabasePublishableKey,
  });

  final String apiBaseUrl;
  final String mangaParserApiBaseUrl;
  final String supabaseUrl;
  final String supabasePublishableKey;

  factory AppConfig.fromEnvironment() {
    return const AppConfig(
      apiBaseUrl: String.fromEnvironment('API_BASE_URL'),
      mangaParserApiBaseUrl: String.fromEnvironment(
        'MANGA_PARSER_API_BASE_URL',
        defaultValue: String.fromEnvironment('API_BASE_URL'),
      ),
      supabaseUrl: String.fromEnvironment('SUPABASE_URL'),
      supabasePublishableKey: String.fromEnvironment(
        'SUPABASE_PUBLISHABLE_KEY',
      ),
    );
  }
}
