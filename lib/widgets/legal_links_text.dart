import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/app_colors.dart';
import '../core/app_config.dart';

/// Small inline notice with tappable links to the Terms of Use / Privacy
/// Policy screens (see lib/screens/legal/legal_document_screen.dart,
/// route '/legal/:docType'). Reused wherever a user is implicitly agreeing
/// to something - creating an account (login/register) or making a
/// purchase (buy credits) - so the two documents stay just a tap away
/// instead of being buried only in Settings.
///
/// A [StatefulWidget] (not a plain build-time TextSpan) purely so the two
/// [TapGestureRecognizer]s can be created once in [initState] and disposed
/// properly, instead of being recreated - and leaked - on every rebuild.
class LegalLinksText extends StatefulWidget {
  const LegalLinksText({
    super.key,
    this.prefix = 'By continuing, you agree to our',
    this.textAlign = TextAlign.center,
  });

  /// Leading phrase before the two links, e.g. "By continuing, you agree
  /// to our" or "By purchasing AI Credits, you agree to our".
  final String prefix;
  final TextAlign textAlign;

  @override
  State<LegalLinksText> createState() => _LegalLinksTextState();
}

class _LegalLinksTextState extends State<LegalLinksText> {
  late final TapGestureRecognizer _termsTap;
  late final TapGestureRecognizer _privacyTap;

  @override
  void initState() {
    super.initState();
    _termsTap = TapGestureRecognizer()
      ..onTap = () => context.push('/legal/${AppConfig.docTypeTermsOfUse}');
    _privacyTap = TapGestureRecognizer()
      ..onTap = () => context.push('/legal/${AppConfig.docTypePrivacyPolicy}');
  }

  @override
  void dispose() {
    _termsTap.dispose();
    _privacyTap.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const baseStyle = TextStyle(color: AppColors.mist, fontSize: 12, height: 1.5);
    const linkStyle = TextStyle(
      color: AppColors.primaryDark,
      fontSize: 12,
      fontWeight: FontWeight.w700,
      decoration: TextDecoration.underline,
    );

    return Text.rich(
      TextSpan(
        style: baseStyle,
        children: [
          TextSpan(text: '${widget.prefix} '),
          TextSpan(text: 'Terms of Use', style: linkStyle, recognizer: _termsTap),
          const TextSpan(text: ' and '),
          TextSpan(text: 'Privacy Policy', style: linkStyle, recognizer: _privacyTap),
          const TextSpan(text: '.'),
        ],
      ),
      textAlign: widget.textAlign,
    );
  }
}
