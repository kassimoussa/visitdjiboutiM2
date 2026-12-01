import 'package:flutter/material.dart';
import '../../core/utils/responsive.dart';
import '../../core/utils/l10n_helper.dart';
import '../../generated/l10n/app_localizations.dart';

/// Type d'erreur : sert à choisir les textes traduits au moment de l'affichage.
enum _ErrorKind { custom, connection, loading, generic, permission, timeout }

/// Widget pour afficher un état d'erreur avec possibilité de réessayer.
///
/// Les textes par défaut sont traduits dans `build` (langue courante) ; un
/// `title` / `message` fourni par l'appelant est affiché tel quel.
class ErrorStateWidget extends StatelessWidget {
  final String? title;
  final String? message;
  final IconData icon;
  final VoidCallback? onRetry;
  final String? retryButtonText;
  final Color? iconColor;
  final _ErrorKind _kind;
  final String? _permissionName;

  const ErrorStateWidget({
    super.key,
    required String this.title,
    this.message,
    this.icon = Icons.error_outline,
    this.onRetry,
    this.retryButtonText,
    this.iconColor,
  })  : _kind = _ErrorKind.custom,
        _permissionName = null;

  const ErrorStateWidget._({
    required _ErrorKind kind,
    this.title,
    this.message,
    required this.icon,
    this.iconColor,
    this.onRetry,
    String? permissionName,
  })  : _kind = kind,
        retryButtonText = null,
        _permissionName = permissionName;

  /// Erreur de connexion
  factory ErrorStateWidget.connection({
    VoidCallback? onRetry,
    String? customMessage,
  }) {
    return ErrorStateWidget._(
      kind: _ErrorKind.connection,
      message: customMessage,
      icon: Icons.wifi_off,
      iconColor: Colors.orange,
      onRetry: onRetry,
    );
  }

  /// Erreur de chargement de données
  factory ErrorStateWidget.loading({
    VoidCallback? onRetry,
    String? errorDetails,
  }) {
    return ErrorStateWidget._(
      kind: _ErrorKind.loading,
      message: errorDetails,
      icon: Icons.cloud_off,
      iconColor: Colors.red,
      onRetry: onRetry,
    );
  }

  /// Erreur générique
  factory ErrorStateWidget.generic({
    String? title,
    String? message,
    VoidCallback? onRetry,
  }) {
    return ErrorStateWidget._(
      kind: _ErrorKind.generic,
      title: title,
      message: message,
      icon: Icons.error_outline,
      iconColor: Colors.red,
      onRetry: onRetry,
    );
  }

  /// Erreur de permissions
  factory ErrorStateWidget.permission({
    required String permissionName,
    VoidCallback? onOpenSettings,
  }) {
    return ErrorStateWidget._(
      kind: _ErrorKind.permission,
      icon: Icons.lock_outline,
      iconColor: Colors.orange,
      onRetry: onOpenSettings,
      permissionName: permissionName,
    );
  }

  /// Erreur timeout
  factory ErrorStateWidget.timeout({
    VoidCallback? onRetry,
  }) {
    return ErrorStateWidget._(
      kind: _ErrorKind.timeout,
      icon: Icons.timer_off,
      iconColor: Colors.orange,
      onRetry: onRetry,
    );
  }

  String _title(AppLocalizations l10n) {
    if (title != null) return title!;
    switch (_kind) {
      case _ErrorKind.connection:
        return l10n.commonConnectionError;
      case _ErrorKind.loading:
        return l10n.commonErrorLoading;
      case _ErrorKind.permission:
        return l10n.errorPermissionTitle;
      case _ErrorKind.timeout:
        return l10n.errorTimeoutTitle;
      case _ErrorKind.generic:
      case _ErrorKind.custom:
        return l10n.errorGenericTitle;
    }
  }

  String? _message(AppLocalizations l10n) {
    if (message != null) return message;
    switch (_kind) {
      case _ErrorKind.connection:
        return l10n.errorConnectionMessage;
      case _ErrorKind.loading:
        return l10n.errorLoadingMessage;
      case _ErrorKind.generic:
        return l10n.errorGenericMessage;
      case _ErrorKind.permission:
        return l10n.errorPermissionMessage(_permissionName ?? '');
      case _ErrorKind.timeout:
        return l10n.errorTimeoutMessage;
      case _ErrorKind.custom:
        return null;
    }
  }

  String _retryLabel(AppLocalizations l10n) {
    if (retryButtonText != null) return retryButtonText!;
    return _kind == _ErrorKind.permission
        ? l10n.errorOpenSettings
        : l10n.commonRetry;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = currentL10n(context);
    final title = _title(l10n);
    final message = _message(l10n);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Icône d'erreur
            Icon(
              icon,
              size: 64,
              color: iconColor ?? Colors.red.shade300,
            ),
            SizedBox(height: 24.h),

            // Titre
            Text(
              title,
              style: TextStyle(
                fontSize: 20.sp,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1D2233),
              ),
              textAlign: TextAlign.center,
            ),

            // Message
            if (message != null) ...[
              SizedBox(height: 12.h),
              Text(
                message,
                style: TextStyle(
                  fontSize: 14.sp,
                  color: Colors.grey.shade600,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
            ],

            // Bouton réessayer
            if (onRetry != null) ...[
              SizedBox(height: 24.h),
              ElevatedButton.icon(
                onPressed: onRetry,
                icon: Icon(
                  _kind == _ErrorKind.permission
                      ? Icons.settings
                      : Icons.refresh,
                ),
                label: Text(_retryLabel(l10n)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF3860F8),
                  foregroundColor: Colors.white,
                  padding: Responsive.symmetric(
                    horizontal: 32,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Widget pour afficher une erreur dans une SnackBar améliorée
class ErrorSnackBar {
  /// Affiche une snackbar d'erreur
  static void show(
    BuildContext context, {
    required String message,
    String? title,
    Duration duration = const Duration(seconds: 4),
    VoidCallback? onRetry,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (title != null) ...[
              Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14.sp,
                ),
              ),
              SizedBox(height: 4.h),
            ],
            Text(message),
          ],
        ),
        backgroundColor: Colors.red.shade700,
        behavior: SnackBarBehavior.floating,
        action: onRetry != null
            ? SnackBarAction(
                label: currentL10n(context).commonRetry,
                textColor: Colors.white,
                onPressed: onRetry,
              )
            : null,
        duration: duration,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8.r),
        ),
      ),
    );
  }

  /// Affiche une snackbar de succès
  static void showSuccess(
    BuildContext context, {
    required String message,
    Duration duration = const Duration(seconds: 3),
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            SizedBox(width: 12.w),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.green.shade700,
        behavior: SnackBarBehavior.floating,
        duration: duration,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8.r),
        ),
      ),
    );
  }

  /// Affiche une snackbar d'avertissement
  static void showWarning(
    BuildContext context, {
    required String message,
    Duration duration = const Duration(seconds: 3),
    VoidCallback? onAction,
    String? actionLabel,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.warning_amber, color: Colors.white),
            SizedBox(width: 12.w),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.orange.shade700,
        behavior: SnackBarBehavior.floating,
        action: onAction != null && actionLabel != null
            ? SnackBarAction(
                label: actionLabel,
                textColor: Colors.white,
                onPressed: onAction,
              )
            : null,
        duration: duration,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8.r),
        ),
      ),
    );
  }

  /// Affiche une snackbar d'information
  static void showInfo(
    BuildContext context, {
    required String message,
    Duration duration = const Duration(seconds: 3),
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.info_outline, color: Colors.white),
            SizedBox(width: 12.w),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: const Color(0xFF3860F8),
        behavior: SnackBarBehavior.floating,
        duration: duration,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8.r),
        ),
      ),
    );
  }
}

/// Dialog d'erreur amélioré
class ErrorDialog {
  /// Affiche un dialog d'erreur
  static Future<void> show(
    BuildContext context, {
    required String title,
    required String message,
    VoidCallback? onRetry,
    String? retryButtonText,
    bool barrierDismissible = true,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: barrierDismissible,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.r),
        ),
        title: Row(
          children: [
            Icon(Icons.error_outline, color: Colors.red.shade400),
            SizedBox(width: 12.w),
            Expanded(
              child: Text(
                title,
                style: TextStyle(fontSize: 18.sp),
              ),
            ),
          ],
        ),
        content: Text(message),
        actions: [
          if (onRetry != null)
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                onRetry();
              },
              child: Text(retryButtonText ?? currentL10n(context).commonRetry),
            ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(currentL10n(context).commonClose),
          ),
        ],
      ),
    );
  }
}
