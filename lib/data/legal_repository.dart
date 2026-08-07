import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/app_config.dart';
import '../models/legal_document_model.dart';

class LegalRepository {
  final SupabaseClient _client;
  LegalRepository(this._client);

  /// Fetch one legal document by its doc_type (see AppConfig.docTypeTermsOfUse
  /// / AppConfig.docTypePrivacyPolicy). Table has an open (public) select
  /// policy, so this works even for a signed-out user.
  Future<LegalDocumentModel> getDocument(String docType) async {
    final response = await _client
        .from(AppConfig.tableLegalDocuments)
        .select()
        .eq('doc_type', docType)
        .single();
    return LegalDocumentModel.fromMap(response);
  }
}
