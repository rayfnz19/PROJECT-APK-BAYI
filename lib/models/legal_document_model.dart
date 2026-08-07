/// One row from the `legal_documents` table (Terms of Use / Privacy Policy).
/// `contentHtml` is rendered directly with an HTML viewer (flutter_html) -
/// see lib/screens/legal/legal_document_screen.dart.
class LegalDocumentModel {
  final String docType;
  final String title;
  final String contentHtml;
  final String version;
  final DateTime updatedAt;

  const LegalDocumentModel({
    required this.docType,
    required this.title,
    required this.contentHtml,
    required this.version,
    required this.updatedAt,
  });

  factory LegalDocumentModel.fromMap(Map<String, dynamic> map) {
    return LegalDocumentModel(
      docType: map['doc_type'] as String,
      title: map['title'] as String,
      contentHtml: map['content_html'] as String,
      version: map['version'] as String? ?? '1.0',
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }
}
