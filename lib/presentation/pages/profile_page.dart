import 'package:flutter/material.dart';
import 'package:vd_gem/presentation/pages/auth/signup_page.dart';
import 'package:vd_gem/presentation/pages/auth/login_page.dart';
import 'package:vd_gem/core/services/anonymous_auth_service.dart';
import 'package:vd_gem/core/services/localization_service.dart';
import 'package:vd_gem/core/models/anonymous_user.dart';
import 'package:vd_gem/core/utils/responsive.dart';
import 'package:vd_gem/presentation/pages/profile/personal_info_page.dart';
import 'package:vd_gem/presentation/pages/profile/security_page.dart';
import '../../generated/l10n/app_localizations.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final AnonymousAuthService _authService = AnonymousAuthService();
  final LocalizationService _localizationService = LocalizationService();
  
  bool _isLoading = false;
  User? _user;
  
  @override
  void initState() {
    super.initState();
    _loadUserData();
  }
  
  // Supprimer didChangeDependencies qui cause des appels multiples

  Future<void> _loadUserData() async {
    setState(() => _isLoading = true);

    if (_authService.isLoggedIn) {
      // Utiliser d'abord les données en cache
      if (_authService.currentUser != null) {
        setState(() => _user = _authService.currentUser);
      }

      final profileResponse = await _authService.getProfile();
      if (!mounted) return;
      if (profileResponse.isSuccess && profileResponse.data != null) {
        setState(() => _user = profileResponse.data);
      }
    }

    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    Responsive.init(context);
    return Scaffold(
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _authService.isLoggedIn
              ? _buildLoggedInProfile()
              : _buildAnonymousProfile(),
    );
  }

  Widget _buildLoggedInProfile() {
    return CustomScrollView(
      slivers: [
        _buildProfileHeader(),
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.only(bottom: ResponsiveConstants.extraLargeSpace),
            child: Column(
              children: [
                SizedBox(height: ResponsiveConstants.largeSpace),
                // _buildStatsCards(), // TODO: Temporairement masqué
                // SizedBox(height: ResponsiveConstants.extraLargeSpace),
                _buildProfileSections(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAnonymousProfile() {
    return CustomScrollView(
      slivers: [
        _buildAnonymousHeader(),
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.all(ResponsiveConstants.largeSpace),
            child: Column(
              children: [
                SizedBox(height: ResponsiveConstants.mediumSpace),
                _buildConversionCard(),
                SizedBox(height: ResponsiveConstants.largeSpace),
                _buildAnonymousActions(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProfileHeader() {
    return SliverAppBar(
      expandedHeight: 220,
      pinned: true,
      backgroundColor: const Color(0xFF3860F8),
      foregroundColor: Colors.white,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF3860F8),
                Color(0xFF1D2233),
              ],
            ),
          ),
          child: SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(height: 30.h),
                Container(
                  width: 90.w,
                  height: 90.h,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20.r),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  padding: Responsive.all(10),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12.r),
                    child: Image.asset(
                      'assets/images/logo_visitdjibouti.png',
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.travel_explore,
                        color: Color(0xFF3860F8),
                        size: 45,
                      ),
                    ),
                  ),
                ),
                SizedBox(height: ResponsiveConstants.smallSpace),
                Text(
                  _user?.name ?? AppLocalizations.of(context)!.profileUser,
                  style: TextStyle(
                    fontSize: ResponsiveConstants.headline6,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 2.h),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: ResponsiveConstants.mediumSpace),
                  child: Text(
                    _user?.email ?? '',
                    style: TextStyle(
                      fontSize: ResponsiveConstants.body2,
                      color: Colors.white70,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAnonymousHeader() {
    return SliverAppBar(
      expandedHeight: 220,
      pinned: true,
      backgroundColor: const Color(0xFF3860F8),
      foregroundColor: Colors.white,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF3860F8),
                Color(0xFF1D2233),
              ],
            ),
          ),
          child: SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(height: 30.h),
                Container(
                  width: 90.w,
                  height: 90.h,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20.r),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  padding: Responsive.all(10),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12.r),
                    child: Image.asset(
                      'assets/images/logo_visitdjibouti.png',
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.travel_explore,
                        color: Color(0xFF3860F8),
                        size: 45,
                      ),
                    ),
                  ),
                ),
                SizedBox(height: ResponsiveConstants.smallSpace),
                Text(
                  AppLocalizations.of(context)!.authWelcomeToApp,
                  style: TextStyle(
                    fontSize: ResponsiveConstants.headline6,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 2.h),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: ResponsiveConstants.mediumSpace),
                  child: Text(
                    AppLocalizations.of(context)!.profileDiscoverDjibouti,
                    style: TextStyle(
                      fontSize: ResponsiveConstants.body2,
                      color: Colors.white70,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildConversionCard() {
    return Container(
      width: double.infinity,
      padding: Responsive.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            spreadRadius: 1,
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            AppLocalizations.of(context)!.profileCreateAccountBenefits,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: ResponsiveConstants.body1,
              color: Colors.grey[700],
              height: 1.4,
            ),
          ),
          SizedBox(height: ResponsiveConstants.mediumSpace),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const SignUpPage(),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF3860F8),
                foregroundColor: Colors.white,
                padding: Responsive.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8.r),
                ),
                elevation: 0,
              ),
              child: Text(
                AppLocalizations.of(context)!.authCreateAccount,
                style:  TextStyle(
                  fontSize: ResponsiveConstants.body1,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          SizedBox(height: ResponsiveConstants.smallSpace),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const LoginPage(),
                  ),
                );
              },
              style: OutlinedButton.styleFrom(
                padding: Responsive.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8.r),
                ),
                side: const BorderSide(color: Color(0xFF3860F8), width: 1.5),
              ),
              child: Text(
                AppLocalizations.of(context)!.authLogin,
                style:  TextStyle(
                  color: Color(0xFF3860F8),
                  fontSize: ResponsiveConstants.body1,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileSections() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: ResponsiveConstants.largeSpace),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildSectionItem(
            icon: Icons.person,
            title: AppLocalizations.of(context)!.profilePersonalInfo,
            subtitle: AppLocalizations.of(context)!.profilePersonalInfoSubtitle,
            onTap: () => _navigateToPersonalInfo(),
          ),
          _buildSectionItem(
            icon: Icons.security,
            title: AppLocalizations.of(context)!.profileSecurity,
            subtitle: AppLocalizations.of(context)!.profileSecuritySubtitle,
            onTap: () => _navigateToSecurity(),
          ),
          _buildSectionItem(
            icon: Icons.notifications,
            title: AppLocalizations.of(context)!.profileNotifications,
            subtitle: AppLocalizations.of(context)!.profileNotificationsSubtitle,
            onTap: () => _showComingSoonDialog(AppLocalizations.of(context)!.profileNotifications),
          ),
          _buildSectionItem(
            icon: Icons.language,
            title: AppLocalizations.of(context)!.profileLanguage,
            subtitle: _localizationService.currentLanguageName,
            onTap: () => _showLanguageDialog(),
          ),
          SizedBox(height: ResponsiveConstants.extraLargeSpace * 2.5),
          _buildSectionItem(
            icon: Icons.logout,
            title: AppLocalizations.of(context)!.authLogout,
            subtitle: AppLocalizations.of(context)!.profileLogoutSubtitle,
            onTap: _handleLogout,
            isDestructive: true,
          ),
        ],
      ),
    );
  }

  Widget _buildAnonymousActions() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildSectionItem(
          icon: Icons.settings,
          title: AppLocalizations.of(context)!.profileSettings,
          subtitle: AppLocalizations.of(context)!.profileSettingsSubtitle,
          onTap: () {
            // Navigation vers les paramètres
          },
        ),
        _buildSectionItem(
          icon: Icons.language,
          title: AppLocalizations.of(context)!.profileLanguage,
          subtitle: _localizationService.currentLanguageName,
          onTap: () => _showLanguageDialog(),
        ),
        _buildSectionItem(
          icon: Icons.help,
          title: AppLocalizations.of(context)!.profileHelp,
          subtitle: AppLocalizations.of(context)!.profileHelpSubtitle,
          onTap: () {
            // Page d'aide
          },
        ),
      ],
    );
  }

  Widget _buildSectionItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool isDestructive = false,
  }) {
    return Container(
      margin: Responsive.only(bottom: 8),
      child: ListTile(
        leading: Icon(
          icon,
          color: isDestructive ? Colors.red : const Color(0xFF3860F8),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: isDestructive ? Colors.red : null,
          ),
        ),
        subtitle: Text(subtitle),
        trailing: Icon(
          Icons.chevron_right,
          color: isDestructive ? Colors.red : Colors.grey,
        ),
        onTap: onTap,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8.r),
        ),
      ),
    );
  }

  Future<void> _handleLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.profileLogoutTitle),
        content: Text(
          AppLocalizations.of(context)!.profileLogoutConfirm,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(AppLocalizations.of(context)!.commonCancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: Text(AppLocalizations.of(context)!.authLogout),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      setState(() => _isLoading = true);
      
      final success = await _authService.logout();
      
      if (success) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(AppLocalizations.of(context)!.drawerLogoutSuccess),
              backgroundColor: const Color(0xFF009639),
            ),
          );
        }
      }
      
      setState(() => _isLoading = false);
    }
  }

  void _navigateToPersonalInfo() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const PersonalInfoPage(),
      ),
    ).then((_) {
      // Recharger les données utilisateur au retour
      _loadUserData();
    });
  }

  void _navigateToSecurity() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const SecurityPage(),
      ),
    );
  }

  void _showLanguageDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.drawerChooseLanguage),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildLanguageOption('🇫🇷', 'Français', 'fr'),
            _buildLanguageOption('🇺🇸', 'English', 'en'),
            // _buildLanguageOption('🇸🇦', 'العربية', 'ar'), // Hidden as per request
          ],
        ),
      ),
    );
  }

  Widget _buildLanguageOption(String flag, String name, String code) {
    final isSelected = _localizationService.currentLocale.languageCode == code;

    return InkWell(
      onTap: () async {
        await _localizationService.setLanguage(code);
        if (mounted) {
          Navigator.pop(context);
          setState(() {}); // Refresh pour mettre à jour l'UI

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(AppLocalizations.of(context)!.profileLanguageChanged(name)),
              backgroundColor: const Color(0xFF009639),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(ResponsiveConstants.smallRadius),
              ),
            ),
          );
        }
      },
      child: Padding(
        padding: EdgeInsets.symmetric(
          vertical: ResponsiveConstants.smallSpace,
          horizontal: ResponsiveConstants.mediumSpace,
        ),
        child: Row(
          children: [
            Text(flag, style: TextStyle(fontSize: ResponsiveConstants.mediumIcon)),
            SizedBox(width: ResponsiveConstants.mediumSpace),
            Expanded(
              child: Text(
                name,
                style: TextStyle(
                  fontSize: ResponsiveConstants.body1,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ),
            if (isSelected)
              const Icon(Icons.check, color: Color(0xFF3860F8)),
          ],
        ),
      ),
    );
  }

  void _showComingSoonDialog(String feature) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(feature),
        content: Text(
          '$feature ${AppLocalizations.of(context)!.profileComingSoon}\n\n'
          '${AppLocalizations.of(context)!.profileComingSoonMessage}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}