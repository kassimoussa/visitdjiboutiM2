import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../../core/utils/responsive.dart';
import '../../core/services/image_preloader_service.dart';
import '../../core/utils/retry_helper.dart';
import 'offline_settings_page.dart';
import '../../generated/l10n/app_localizations.dart';

/// Réglages : uniquement des options réellement fonctionnelles.
///
/// Les anciennes options factices (mode sombre, notifications, zoom,
/// région préférée, cartes hors ligne, sauvegarde cloud, restauration),
/// qui n'enregistraient ni n'appliquaient rien, ont été retirées le
/// 01/12/2026. La langue se change depuis le menu latéral.
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final ImagePreloaderService _imagePreloader = ImagePreloaderService();
  String? _cacheSize;
  String _version = '';

  @override
  void initState() {
    super.initState();
    _loadCacheInfo();
    _loadVersion();
  }

  Future<void> _loadCacheInfo() async {
    final size = await _imagePreloader.getCacheSize();
    if (mounted) {
      setState(() {
        _cacheSize = size;
      });
    }
  }

  Future<void> _loadVersion() async {
    final info = await PackageInfo.fromPlatform();
    if (mounted) {
      setState(() {
        _version = '${info.version} (${info.buildNumber})';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cacheSize = _cacheSize ?? l10n.settingsCacheSizeCalculating;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.drawerSettings),
        backgroundColor: const Color(0xFF3860F8),
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: ListView(
        padding: Responsive.all(16),
        children: [
          // Section Données
          _buildSectionTitle(l10n.settingsDataStorage),

          _buildSettingItem(
            icon: Icons.offline_pin,
            title: l10n.drawerOfflineMode,
            subtitle: l10n.settingsOfflineModeSubtitle,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => const OfflineSettingsPage(),
              ),
            ),
          ),

          _buildSettingItem(
            icon: Icons.storage,
            title: l10n.settingsManageCache,
            subtitle: l10n.settingsImageCache(cacheSize),
            onTap: () => _showClearCacheDialog(cacheSize),
          ),

          SizedBox(height: 24.h),

          // Section Sécurité : renvoie vers les vraies pages légales
          _buildSectionTitle(l10n.settingsSecurityPrivacy),

          _buildSettingItem(
            icon: Icons.security,
            title: l10n.settingsPrivacy,
            subtitle: l10n.settingsPrivacySubtitle,
            onTap: () => Navigator.of(context).pushNamed('/privacy-policy'),
          ),

          _buildSettingItem(
            icon: Icons.lock,
            title: l10n.authTermsAndConditions,
            subtitle: l10n.settingsTermsSubtitle,
            onTap: () => Navigator.of(context).pushNamed('/terms-conditions'),
          ),

          SizedBox(height: 32.h),

          // Informations app
          Center(
            child: Column(
              children: [
                Text(
                  l10n.appTitle,
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[700],
                  ),
                ),
                if (_version.isNotEmpty) ...[
                  SizedBox(height: 4.h),
                  Text(
                    l10n.aboutVersion(_version),
                    style: TextStyle(
                      fontSize: 14.sp,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
                SizedBox(height: 8.h),
                Text(
                  l10n.aboutCopyright(DateTime.now().year.toString()),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.sp,
                    color: Colors.grey[500],
                  ),
                ),
              ],
            ),
          ),

          SizedBox(height: 24.h),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 16, 0, 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 14.sp,
          fontWeight: FontWeight.w600,
          color: const Color(0xFF3860F8),
          letterSpacing: 1.1,
        ),
      ),
    );
  }

  Widget _buildSettingItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      margin: Responsive.only(bottom: 8),
      child: ListTile(
        leading: Icon(icon, color: const Color(0xFF3860F8)),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        subtitle: Text(subtitle),
        trailing: Icon(
          Icons.arrow_forward_ios,
          size: 16,
          color: Colors.grey[400],
        ),
        onTap: onTap,
      ),
    );
  }

  void _showClearCacheDialog(String cacheSize) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        final l10n = AppLocalizations.of(dialogContext)!;
        return AlertDialog(
          title: Text(l10n.settingsClearCacheTitle),
          content: Text(l10n.settingsClearCacheMessage(cacheSize)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(l10n.commonCancel),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(dialogContext);
                final messenger = ScaffoldMessenger.of(context);
                final pageL10n = AppLocalizations.of(context)!;

                try {
                  await _imagePreloader.clearImageCache();
                  await _loadCacheInfo();
                  if (!mounted) return;
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(pageL10n.settingsCacheCleared),
                      backgroundColor: const Color(0xFF10B981),
                    ),
                  );
                } catch (e) {
                  if (!mounted) return;
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(RetryHelper.getErrorMessage(e)),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFEF4444),
                foregroundColor: Colors.white,
              ),
              child: Text(l10n.settingsClear),
            ),
          ],
        );
      },
    );
  }
}
