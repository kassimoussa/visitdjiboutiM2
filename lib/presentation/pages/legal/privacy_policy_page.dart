import 'package:flutter/material.dart';
import '../../../core/utils/responsive.dart';
import '../../../generated/l10n/app_localizations.dart';

class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.authPrivacyPolicy),
        backgroundColor: const Color(0xFF3860F8),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: Responsive.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // En-tête
            Center(
              child: Column(
                children: [
                  Container(
                    width: 80.w,
                    height: 80.h,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16.r),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    padding: Responsive.all(12),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8.r),
                      child: Image.asset(
                        'assets/images/logo_visitdjibouti.png',
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) => const Icon(
                          Icons.privacy_tip,
                          color: Color(0xFF3860F8),
                          size: 40,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 16.h),
                  Text(
                    AppLocalizations.of(context)!.authPrivacyPolicy,
                    style: TextStyle(
                      fontSize: 24.sp,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1D2233),
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    AppLocalizations.of(context)!.privacyLastUpdated,
                    style: TextStyle(
                      fontSize: 14.sp,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 32.h),

            // Introduction
            _buildSection(
              title: AppLocalizations.of(context)!.privacySection1Title,
              content: AppLocalizations.of(context)!.privacySection1Content,
            ),

            // Informations collectées
            _buildSection(
              title: AppLocalizations.of(context)!.privacySection2Title,
              content: AppLocalizations.of(context)!.privacySection2Content,
            ),

            // Utilisation des données
            _buildSection(
              title: AppLocalizations.of(context)!.privacySection3Title,
              content: AppLocalizations.of(context)!.privacySection3Content,
            ),

            // Partage des données
            _buildSection(
              title: AppLocalizations.of(context)!.privacySection4Title,
              content: AppLocalizations.of(context)!.privacySection4Content,
            ),

            // Sécurité
            _buildSection(
              title: AppLocalizations.of(context)!.privacySection5Title,
              content: AppLocalizations.of(context)!.privacySection5Content,
            ),

            // Droits des utilisateurs
            _buildSection(
              title: AppLocalizations.of(context)!.privacySection6Title,
              content: AppLocalizations.of(context)!.privacySection6Content,
            ),

            // Cookies et technologies
            _buildSection(
              title: AppLocalizations.of(context)!.privacySection7Title,
              content: AppLocalizations.of(context)!.privacySection7Content,
            ),

            // Conservation des données
            _buildSection(
              title: AppLocalizations.of(context)!.privacySection8Title,
              content: AppLocalizations.of(context)!.privacySection8Content,
            ),

            // Modifications
            _buildSection(
              title: AppLocalizations.of(context)!.privacySection9Title,
              content: AppLocalizations.of(context)!.privacySection9Content,
            ),

            // Contact
            _buildSection(
              title: AppLocalizations.of(context)!.privacySection10Title,
              content: AppLocalizations.of(context)!.privacySection10Content,
            ),

            SizedBox(height: 32.h),
          ],
        ),
      ),
    );
  }

  Widget _buildSection({required String title, required String content}) {
    return Padding(
      padding: Responsive.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 18.sp,
              fontWeight: FontWeight.bold,
              color: Color(0xFF3860F8),
            ),
          ),
          SizedBox(height: 12.h),
          Text(
            content,
            style: TextStyle(
              fontSize: 15.sp,
              color: Colors.grey[800],
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}
