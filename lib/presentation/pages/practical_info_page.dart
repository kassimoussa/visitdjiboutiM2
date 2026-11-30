import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/models/api_response.dart';
import '../../core/models/practical_info.dart';
import '../../core/services/localization_service.dart';
import '../../core/services/practical_info_service.dart';
import '../../core/utils/responsive.dart';
import '../../generated/l10n/app_localizations.dart';
import '../widgets/error_state_widget.dart';

/// Écran « Infos pratiques » : visa, argent, numéros utiles, santé, transports…
///
/// Le contenu (textes traduits, numéros, sections) vient de l'API
/// (`GET /practical-info`) et est administrable côté back-end.
class PracticalInfoPage extends StatefulWidget {
  const PracticalInfoPage({super.key, this.loader});

  /// Source du contenu. Par défaut : [PracticalInfoService] (API + cache).
  /// Injectable pour les tests.
  final Future<ApiResponse<PracticalInfo>> Function()? loader;

  @override
  State<PracticalInfoPage> createState() => _PracticalInfoPageState();
}

class _PracticalInfoPageState extends State<PracticalInfoPage> {
  static const Color _primary = Color(0xFF3860F8);
  static const Color _danger = Color(0xFFDC3545);

  final LocalizationService _localizationService = LocalizationService();

  PracticalInfo? _info;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _localizationService.addListener(_onLanguageChanged);
    _load();
  }

  @override
  void dispose() {
    _localizationService.removeListener(_onLanguageChanged);
    super.dispose();
  }

  void _onLanguageChanged() {
    // Laisse le temps au client API de mettre à jour son en-tête Accept-Language.
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) _load();
    });
  }

  /// Charge le contenu. Avec [silent], l'écran garde son contenu actuel pendant
  /// le chargement (pull-to-refresh).
  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() => _isLoading = true);
    }

    final response = await (widget.loader ?? PracticalInfoService().getPracticalInfo)();
    if (!mounted) return;

    if (response.isSuccess && response.data != null) {
      setState(() {
        _info = response.data;
        _isLoading = false;
      });
    } else if (silent && _info != null) {
      // Rafraîchissement échoué : on conserve le contenu affiché.
      setState(() => _isLoading = false);
      ErrorSnackBar.show(
        context,
        message: response.message ??
            AppLocalizations.of(context)!.practicalLoadErrorMessage,
        onRetry: () => _load(silent: true),
      );
    } else {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    Responsive.init(context);
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text(l10n.practicalPageTitle),
        backgroundColor: _primary,
        foregroundColor: Colors.white,
        centerTitle: true,
        elevation: 0,
      ),
      body: _buildBody(context, l10n),
    );
  }

  Widget _buildBody(BuildContext context, AppLocalizations l10n) {
    final info = _info;

    if (info == null) {
      if (_isLoading) {
        return const Center(child: CircularProgressIndicator(color: _primary));
      }
      return ErrorStateWidget(
        title: l10n.practicalLoadErrorTitle,
        message: l10n.practicalLoadErrorMessage,
        icon: Icons.cloud_off,
        iconColor: Colors.orange,
        retryButtonText: l10n.commonRetry,
        onRetry: _load,
      );
    }

    return RefreshIndicator(
      color: _primary,
      onRefresh: () => _load(silent: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.all(ResponsiveConstants.mediumSpace),
        children: [
          if (info.intro.isNotEmpty) ...[
            Text(
              info.intro,
              style: TextStyle(
                fontSize: ResponsiveConstants.body1,
                color: Colors.grey[700],
                height: 1.4,
              ),
            ),
            SizedBox(height: ResponsiveConstants.mediumSpace),
          ],
          if (info.emergencyNumbers.isNotEmpty) ...[
            _buildEmergencyCard(context, l10n, info.emergencyNumbers),
            SizedBox(height: ResponsiveConstants.mediumSpace),
          ],
          for (var i = 0; i < info.sections.length; i++)
            _buildSectionCard(context, info.sections[i], initiallyExpanded: i == 0),
          if (info.disclaimer.isNotEmpty) ...[
            SizedBox(height: ResponsiveConstants.smallSpace),
            _buildDisclaimer(info.disclaimer),
          ],
          SizedBox(height: ResponsiveConstants.largeSpace),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Numéros utiles (toujours visibles)
  // ---------------------------------------------------------------------------

  Widget _buildEmergencyCard(
    BuildContext context,
    AppLocalizations l10n,
    List<PracticalEmergencyNumber> numbers,
  ) {
    return Card(
      elevation: 2,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ResponsiveConstants.mediumRadius),
        side: BorderSide(color: _danger.withValues(alpha: 0.35)),
      ),
      child: Padding(
        padding: EdgeInsets.all(ResponsiveConstants.mediumSpace),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.phone_in_talk, color: _danger, size: ResponsiveConstants.mediumIcon),
                SizedBox(width: ResponsiveConstants.smallSpace + 4),
                Expanded(
                  child: Text(
                    l10n.practicalEmergencyTitle,
                    style: TextStyle(
                      fontSize: ResponsiveConstants.subtitle2,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: ResponsiveConstants.smallSpace),
            for (final n in numbers)
              _buildContactRow(
                context,
                label: n.label,
                number: n.number,
                tel: n.tel,
                emphasize: n.emphasize,
              ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Sections dépliables
  // ---------------------------------------------------------------------------

  IconData _iconFor(String key) {
    return switch (key) {
      'visa' => Icons.badge_outlined,
      'money' => Icons.payments_outlined,
      'on_site' => Icons.explore_outlined,
      'climate' => Icons.wb_sunny_outlined,
      'health' => Icons.local_hospital_outlined,
      'transport' => Icons.directions_bus_outlined,
      _ => Icons.info_outline,
    };
  }

  Widget _buildSectionCard(
    BuildContext context,
    PracticalSection section, {
    required bool initiallyExpanded,
  }) {
    return Card(
      elevation: 2,
      margin: EdgeInsets.only(bottom: ResponsiveConstants.smallSpace + 4),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ResponsiveConstants.mediumRadius),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          // La clé inclut le slug pour ne pas mélanger l'état déplié/replié des
          // sections quand le contenu est rechargé (changement de langue).
          key: PageStorageKey<String>('practical_${section.slug}_${section.id}'),
          initiallyExpanded: initiallyExpanded,
          shape: const Border(),
          collapsedShape: const Border(),
          tilePadding: EdgeInsets.symmetric(
            horizontal: ResponsiveConstants.mediumSpace,
            vertical: 4,
          ),
          childrenPadding: EdgeInsets.fromLTRB(
            ResponsiveConstants.mediumSpace,
            0,
            ResponsiveConstants.mediumSpace,
            ResponsiveConstants.mediumSpace,
          ),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          leading: Container(
            padding: EdgeInsets.all(ResponsiveConstants.smallSpace),
            decoration: BoxDecoration(
              color: _primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(ResponsiveConstants.smallRadius),
            ),
            child: Icon(
              _iconFor(section.icon),
              color: _primary,
              size: ResponsiveConstants.mediumIcon,
            ),
          ),
          title: Text(
            section.title,
            style: TextStyle(
              fontSize: ResponsiveConstants.subtitle2,
              fontWeight: FontWeight.bold,
            ),
          ),
          children: [
            for (var i = 0; i < section.blocks.length; i++) ...[
              if (i > 0) SizedBox(height: ResponsiveConstants.mediumSpace),
              _buildBlock(context, section.blocks[i]),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBlock(BuildContext context, PracticalBlock block) {
    return switch (block) {
      PracticalParagraph() => _buildParagraph(block),
      PracticalBullets() => _buildBullets(block),
      PracticalContacts() => _buildContacts(context, block),
      PracticalLink() => _buildLink(context, block),
    };
  }

  Widget _blockTitle(String title) {
    return Padding(
      padding: EdgeInsets.only(bottom: ResponsiveConstants.tinySpace),
      child: Text(
        title,
        style: TextStyle(
          fontSize: ResponsiveConstants.body1,
          fontWeight: FontWeight.w700,
          color: const Color(0xFF1D2233),
        ),
      ),
    );
  }

  TextStyle get _bodyStyle => TextStyle(
        fontSize: ResponsiveConstants.body2,
        height: 1.5,
        color: Colors.grey[800],
      );

  Widget _buildParagraph(PracticalParagraph p) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (p.title != null) _blockTitle(p.title!),
        Text(
          p.text,
          style: p.muted
              ? _bodyStyle.copyWith(color: Colors.grey[600], fontStyle: FontStyle.italic)
              : _bodyStyle,
        ),
      ],
    );
  }

  Widget _buildBullets(PracticalBullets b) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (b.title != null) _blockTitle(b.title!),
        if (b.intro != null)
          Padding(
            padding: EdgeInsets.only(bottom: ResponsiveConstants.tinySpace),
            child: Text(b.intro!, style: _bodyStyle),
          ),
        for (final item in b.items)
          Padding(
            padding: EdgeInsets.only(top: ResponsiveConstants.tinySpace),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsetsDirectional.only(
                    start: ResponsiveConstants.smallSpace,
                    end: ResponsiveConstants.smallSpace,
                    top: 1,
                  ),
                  child: Text('•', style: _bodyStyle.copyWith(color: _primary)),
                ),
                Expanded(child: Text(item, style: _bodyStyle)),
              ],
            ),
          ),
        if (b.note != null)
          Padding(
            padding: EdgeInsets.only(top: ResponsiveConstants.smallSpace),
            child: Text(
              b.note!,
              style: _bodyStyle.copyWith(color: Colors.grey[600], fontStyle: FontStyle.italic),
            ),
          ),
      ],
    );
  }

  Widget _buildContacts(BuildContext context, PracticalContacts g) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (g.title != null) _blockTitle(g.title!),
        if (g.address != null)
          Padding(
            padding: EdgeInsets.only(bottom: ResponsiveConstants.tinySpace),
            child: Text(g.address!, style: _bodyStyle),
          ),
        for (final row in g.rows)
          _buildContactRow(
            context,
            label: row.label,
            number: row.number,
            tel: row.tel,
            emphasize: row.emphasize,
          ),
      ],
    );
  }

  /// Ligne « libellé — numéro », avec bouton d'appel quand l'API fournit une
  /// valeur [tel] composable.
  Widget _buildContactRow(
    BuildContext context, {
    required String label,
    required String number,
    required String? tel,
    required bool emphasize,
  }) {
    final callable = tel;
    final color = emphasize ? _danger : _primary;

    return InkWell(
      onTap: callable == null ? null : () => _call(context, callable),
      borderRadius: BorderRadius.circular(ResponsiveConstants.smallRadius),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: ResponsiveConstants.tinySpace),
        child: Row(
          children: [
            Expanded(child: Text(label, style: _bodyStyle)),
            SizedBox(width: ResponsiveConstants.smallSpace),
            // Les numéros restent en sens de lecture gauche→droite, même en arabe.
            Text(
              number,
              textDirection: TextDirection.ltr,
              style: TextStyle(
                fontSize: ResponsiveConstants.body1,
                fontWeight: FontWeight.bold,
                color: callable == null ? Colors.grey[800] : color,
              ),
            ),
            SizedBox(
              width: ResponsiveConstants.largeSpace + 8,
              child: callable == null ? null : Icon(Icons.call, size: 20, color: color),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLink(BuildContext context, PracticalLink link) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: OutlinedButton.icon(
        onPressed: () => _openUrl(context, link.url),
        icon: const Icon(Icons.open_in_new, size: 18),
        label: Text(link.label),
        style: OutlinedButton.styleFrom(foregroundColor: _primary),
      ),
    );
  }

  Widget _buildDisclaimer(String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.info_outline, size: 16, color: Colors.grey[500]),
        SizedBox(width: ResponsiveConstants.smallSpace),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: ResponsiveConstants.caption,
              color: Colors.grey[600],
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Actions
  // ---------------------------------------------------------------------------

  Future<void> _call(BuildContext context, String tel) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    var ok = false;
    try {
      ok = await launchUrl(Uri(scheme: 'tel', path: tel));
    } catch (_) {
      ok = false;
    }
    if (!ok) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.embassiesCannotOpenPhone)));
    }
  }

  Future<void> _openUrl(BuildContext context, String url) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    var ok = false;
    try {
      ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {
      ok = false;
    }
    if (!ok) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.embassiesCannotOpenWebsite)));
    }
  }
}
