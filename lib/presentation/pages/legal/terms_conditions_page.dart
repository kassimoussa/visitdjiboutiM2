import 'package:flutter/material.dart';
import '../../../core/utils/responsive.dart';
import '../../../generated/l10n/app_localizations.dart';

class TermsConditionsPage extends StatelessWidget {
  const TermsConditionsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.authTermsAndConditions),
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
                          Icons.description,
                          color: Color(0xFF3860F8),
                          size: 40,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 16.h),
                  Text(
                    AppLocalizations.of(context)!.authTermsAndConditions,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 24.sp,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1D2233),
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    AppLocalizations.of(context)!.termsLastUpdated,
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
              title: AppLocalizations.of(context)!.termsSection1Title,
              content: AppLocalizations.of(context)!.termsSection1Content,
            ),

            // Services
            _buildSection(
              title: AppLocalizations.of(context)!.termsSection2Title,
              content: AppLocalizations.of(context)!.termsSection2Content,
            ),

            // Compte utilisateur
            _buildSection(
              title: AppLocalizations.of(context)!.termsSection3Title,
              content: AppLocalizations.of(context)!.termsSection3Content,
            ),

            // Utilisation acceptable
            _buildSection(
              title: AppLocalizations.of(context)!.termsSection4Title,
              content: AppLocalizations.of(context)!.termsSection4Content,
            ),

            // Propriété intellectuelle
            _buildSection(
              title: AppLocalizations.of(context)!.termsSection5Title,
              content: AppLocalizations.of(context)!.termsSection5Content,
            ),

            // Réservations
            _buildSection(
              title: AppLocalizations.of(context)!.termsSection6Title,
              content: AppLocalizations.of(context)!.termsSection6Content,
            ),

            // Responsabilité
            _buildSection(
              title: AppLocalizations.of(context)!.termsSection7Title,
              content: AppLocalizations.of(context)!.termsSection7Content,
            ),

            // Contenu utilisateur
            _buildSection(
              title: AppLocalizations.of(context)!.termsSection8Title,
              content: AppLocalizations.of(context)!.termsSection8Content,
            ),

            // Liens externes
            _buildSection(
              title: AppLocalizations.of(context)!.termsSection9Title,
              content: AppLocalizations.of(context)!.termsSection9Content,
            ),

            // Modifications
            _buildSection(
              title: AppLocalizations.of(context)!.termsSection10Title,
              content: AppLocalizations.of(context)!.termsSection10Content,
            ),

            // Résiliation
            _buildSection(
              title: AppLocalizations.of(context)!.termsSection11Title,
              content: AppLocalizations.of(context)!.termsSection11Content,
            ),

            // Droit applicable
            _buildSection(
              title: AppLocalizations.of(context)!.termsSection12Title,
              content: AppLocalizations.of(context)!.termsSection12Content,
            ),

            // Modifications des conditions
            _buildSection(
              title: AppLocalizations.of(context)!.termsSection13Title,
              content: AppLocalizations.of(context)!.termsSection13Content,
            ),

            // Contact
            _buildSection(
              title: AppLocalizations.of(context)!.termsSection14Title,
              content: AppLocalizations.of(context)!.termsSection14Content,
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
