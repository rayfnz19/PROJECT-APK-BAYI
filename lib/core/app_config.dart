/// Fill this in with your Supabase project credentials.
/// Get them from: Supabase Dashboard > Project Settings > API
class AppConfig {
  AppConfig._();

  static const String supabaseUrl = 'https://pgdsysatdoffkhygpabo.supabase.co';
  static const String supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InBnZHN5c2F0ZG9mZmtoeWdwYWJvIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODQ4NzUwMTEsImV4cCI6MjEwMDQ1MTAxMX0.p9bndD8qkpryqoYRiMzFRvJ3dgdgWI88f6WXIhRVX3c'; 

  // Table names
  static const String tableProfiles = 'profiles';
  static const String tableChildren = 'children';
  static const String tableReminders = 'reminders';
  static const String tableAnalysisJobs = 'analysis_jobs';

  // Storage bucket for recorded/uploaded audio
  static const String bucketCryAudio = 'cry-audio';

  // Edge Function name (called manually as a fallback if you haven't
  // set up a Database Webhook - see the README's "Setup AI Pipeline" section)
  static const String fnAnalyzeCry = 'analyze-cry';

  // Hive box (local cache, for offline viewing of previously fetched data)
  static const String boxChildren = 'children_box';
  static const String boxHistory = 'history_box';
  static const String boxMeta = 'meta_box';

  // NOTE: recording duration limits (free trial vs paid) are NOT hardcoded
  // here anymore - they're read dynamically from the `recording_limits`
  // row in app_settings (see CreditsRepository.getRecordingSession() and
  // RecordScreen), so they can change from Supabase without an app update.

  // Table for AI Credits balance (Part 1 monetization via RevenueCat)
  static const String tableCreditWallets = 'credit_wallets';
  static const String tableCreditTransactions = 'credit_transactions';

  // Legal documents (Terms of Use & Privacy Policy) - content lives in
  // Supabase (see supabase/legal_documents.sql) so it can be edited without
  // shipping an app update. Rendered in-app via LegalDocumentScreen using
  // an HTML viewer (flutter_html).
  static const String tableLegalDocuments = 'legal_documents';
  static const String docTypeTermsOfUse = 'terms_of_use';
  static const String docTypePrivacyPolicy = 'privacy_policy';

  // RevenueCat PUBLIC SDK keys - safe to embed client-side, these only
  // allow initiating purchases, not managing billing/account.
  // Get these from RevenueCat Dashboard > Project Settings > API Keys.
  static const String revenueCatApiKeyAndroid = 'goog_YOUR_ANDROID_KEY';
  static const String revenueCatApiKeyIOS = 'appl_YdzPyoWdYXGiYPfUMImzlZXmstH';

  // NOTE: the actual AI Credits cost per analysis is NOT hardcoded here -
  // it's calculated server-side from the `credit_pricing` row in the
  // `app_settings` table (see calculate_credit_cost() in schema.sql), so
  // it can change without an app update.
}
