class SupabaseConfig {
  /// Supabase Project URL.
  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://lzbxiqufmcpfubsdlzqp.supabase.co',
  );

  /// Supabase Publishable / Anon Public Key.
  static const String publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: String.fromEnvironment(
      'SUPABASE_ANON_KEY',
      defaultValue:
          'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imx6YnhpcXVmbWNwZnVic2RsenFwIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODYzNzEzOTAsImV4cCI6MjEwMTk0NzM5MH0.l_C4_BICI5aEDUScEDhqS_yeKo0INCE4m6_hs3hgHPw',
    ),
  );

  static const String anonKey = publishableKey;

  static bool get isConfigured =>
      url != 'https://your-project.supabase.co' &&
      publishableKey != 'replace-with-project-publishable-key';
}

