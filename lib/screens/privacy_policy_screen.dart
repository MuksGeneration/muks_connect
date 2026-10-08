import 'package:flutter/material.dart';
import '../constants/app_theme.dart';
import '../constants/privacy_policy.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  final bool showAcceptButton;
  final VoidCallback? onAccept;

  const PrivacyPolicyScreen({
    super.key,
    this.showAcceptButton = false,
    this.onAccept,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Privacy Policy',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.onSurface,
        elevation: 1,
        shadowColor: Colors.black12,
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Top Summary Bar
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              color: const Color(0xFF00875A).withValues(alpha: 0.08),
              child: Row(
                children: [
                  const Icon(Icons.privacy_tip_outlined, color: Color(0xFF00875A), size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Muks Connect Personal Data Protection',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF00875A)),
                        ),
                        Text(
                          'Data Protection and Privacy Act, 2019 • Effective: ${PrivacyPolicy.effectiveDate}',
                          style: TextStyle(fontSize: 11, color: const Color(0xFF00875A).withValues(alpha: 0.8)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Scrollable Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: SelectableText(
                  PrivacyPolicy.fullText,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.6,
                    color: Color(0xFF2D3748),
                    fontFamily: 'Inter',
                  ),
                ),
              ),
            ),

            // Accept button if presented during flow
            if (showAcceptButton)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00875A),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.defaultValue),
                      ),
                    ),
                    onPressed: () {
                      if (onAccept != null) {
                        onAccept!();
                      } else {
                        Navigator.pop(context, true);
                      }
                    },
                    child: const Text(
                      'I Understand & Accept the Privacy Policy',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
