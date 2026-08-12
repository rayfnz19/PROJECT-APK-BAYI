import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/app_colors.dart';
import '../../core/app_config.dart';
import '../../providers/app_providers.dart';
import '../../widgets/decorative_background.dart';
import '../../widgets/responsive_center.dart';
import '../../widgets/safe_app_bar.dart';

/// Renders a legal document (Terms of Use / Privacy Policy) whose content
/// lives in the `legal_documents` Supabase table - see
/// supabase/legal_documents.sql. Content is plain HTML (`content_html`),
/// rendered here with the flutter_html viewer, so the copy can be edited
/// straight from Supabase without shipping an app update.
///
/// Opens on [initialDocType] but lets the user flip between both documents
/// with the pill switcher at the top, same idea as the tab switcher in the
/// standalone web version of this page.
class LegalDocumentScreen extends ConsumerStatefulWidget {
  const LegalDocumentScreen({super.key, required this.initialDocType});

  final String initialDocType;

  @override
  ConsumerState<LegalDocumentScreen> createState() => _LegalDocumentScreenState();
}

class _LegalDocumentScreenState extends ConsumerState<LegalDocumentScreen> {
  late String _docType = widget.initialDocType;

  @override
  Widget build(BuildContext context) {
    final asyncDoc = ref.watch(legalDocumentProvider(_docType));

    return Scaffold(
      appBar: SafeAppBar(
        title: Text(
          _docType == AppConfig.docTypeTermsOfUse ? 'Terms Of Use' : 'Privacy Policy',
        ),
      ),
      extendBodyBehindAppBar: true,
      body: DecorativeBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                child: ResponsiveCenter(maxWidth: 560, child: _DocSwitcher(
                  value: _docType,
                  onChanged: (docType) => setState(() => _docType = docType),
                )),
              ),
              Expanded(
                child: asyncDoc.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, _) => _ErrorState(
                    onRetry: () => ref.invalidate(legalDocumentProvider(_docType)),
                  ),
                  data: (doc) => ListView(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                    children: [
                      ResponsiveCenter(
                        maxWidth: 560,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Terakhir diperbarui: ${DateFormat('d MMM yyyy').format(doc.updatedAt.toLocal())} '
                              '(v${doc.version})',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 12),
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(18),
                                child: Html(
                                  data: doc.contentHtml,
                                  style: _htmlStyle(context),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Maps the document's HTML tags onto the app's own type scale/colors
  /// (AppTheme) instead of flutter_html's browser-ish defaults, so this
  /// reads like part of the app rather than a pasted-in web page.
  Map<String, Style> _htmlStyle(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return {
      'body': Style(margin: Margins.zero, fontSize: FontSize(14)),
      'h2': Style(
        fontSize: FontSize(16),
        fontWeight: FontWeight.w700,
        color: AppColors.primaryDark,
        margin: Margins.only(top: 18, bottom: 8),
      ),
      'p': Style(
        color: AppColors.textDark,
        lineHeight: const LineHeight(1.5),
        margin: Margins.only(bottom: 10),
      ),
      'li': Style(
        color: AppColors.textDark,
        lineHeight: const LineHeight(1.5),
        margin: Margins.only(bottom: 6),
      ),
      'b': Style(fontWeight: FontWeight.w700),
      'strong': Style(fontWeight: FontWeight.w700),
    };
  }
}

class _DocSwitcher extends StatelessWidget {
  const _DocSwitcher({required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.cardLight,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          _pill(context, 'Terms Of Use', AppConfig.docTypeTermsOfUse),
          _pill(context, 'Privacy Policy', AppConfig.docTypePrivacyPolicy),
        ],
      ),
    );
  }

  Widget _pill(BuildContext context, String label, String docType) {
    final selected = value == docType;
    return Expanded(
      child: GestureDetector(
        onTap: () => onChanged(docType),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: selected ? Colors.white : AppColors.primaryDark,
                  fontSize: 12.5,
                ),
          ),
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off_rounded, color: AppColors.mist, size: 40),
            const SizedBox(height: 12),
            Text(
              'Gagal memuat dokumen. Cek koneksi internet lalu coba lagi.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            OutlinedButton(onPressed: onRetry, child: const Text('Coba Lagi')),
          ],
        ),
      ),
    );
  }
}
