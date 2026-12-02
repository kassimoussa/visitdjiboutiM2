import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/utils/responsive.dart';
import '../../core/utils/l10n_helper.dart';

class CachedImageWidget extends StatelessWidget {
  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Widget? placeholder;
  final Widget? errorWidget;
  final BorderRadius? borderRadius;
  final Duration fadeInDuration;

  const CachedImageWidget({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.placeholder,
    this.errorWidget,
    this.borderRadius,
    this.fadeInDuration = const Duration(milliseconds: 300),
  });

  /// Convertit une valeur double en int de manière sécurisée
  int? _getSafeIntValue(double? value) {
    if (value == null || value.isInfinite || value.isNaN) {
      return null;
    }
    return value.toInt();
  }

  @override
  Widget build(BuildContext context) {
    if (imageUrl.isEmpty) {
      return _buildErrorWidget();
    }

    Widget imageWidget = CachedNetworkImage(
      imageUrl: imageUrl,
      width: width,
      height: height,
      fit: fit,
      fadeInDuration: fadeInDuration,
      placeholder: (context, url) => _buildPlaceholder(),
      errorWidget: (context, url, error) => _buildErrorWidget(),
      memCacheWidth: _getSafeIntValue(width),
      memCacheHeight: _getSafeIntValue(height),
      maxWidthDiskCache: 800, // Limite la taille des images en cache
      maxHeightDiskCache: 600,
    );

    if (borderRadius != null) {
      imageWidget = ClipRRect(
        borderRadius: borderRadius!,
        child: imageWidget,
      );
    }

    return imageWidget;
  }

  /// En dessous de cette taille (largeur ou hauteur, en px), un texte sous
  /// l'icône ne tient pas (vignettes de 45 à 80 px) : on n'affiche alors que
  /// le spinner ou l'icône, sans texte.
  static const double _minSizeForLabel = 96;

  static bool _isCompact(BoxConstraints constraints) =>
      constraints.maxWidth < _minSizeForLabel ||
      constraints.maxHeight < _minSizeForLabel;

  /// Taille du spinner ou de l'icône, réduite dans une petite vignette.
  static double _indicatorSize(BoxConstraints constraints, double normal) {
    final available = constraints.biggest.shortestSide;
    if (!available.isFinite) return normal;
    return (available * 0.5).clamp(12.0, normal);
  }

  @visibleForTesting
  Widget buildPlaceholderForTest() => _buildPlaceholder();

  Widget _buildPlaceholder() {
    if (placeholder != null) {
      return placeholder!;
    }

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: borderRadius,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = _isCompact(constraints);
          final spinnerSize = _indicatorSize(constraints, 36);
          final spinner = SizedBox(
            width: spinnerSize,
            height: spinnerSize,
            child: const CircularProgressIndicator(
              strokeWidth: 2,
              color: Color(0xFF3860F8),
            ),
          );
          return Center(
            child: compact
                ? spinner
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      spinner,
                      SizedBox(height: 4.h),
                      Text(
                        currentL10n().commonLoading,
                        style: TextStyle(
                          fontSize: 11.sp,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
          );
        },
      ),
    );
  }

  Widget _buildErrorWidget() {
    if (errorWidget != null) {
      return errorWidget!;
    }

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.grey[300],
        borderRadius: borderRadius,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = _isCompact(constraints);
          final icon = Icon(
            Icons.image_not_supported_outlined,
            size: _indicatorSize(constraints, 32),
            color: Colors.grey,
          );
          return Center(
            child: compact
                ? icon
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      icon,
                      SizedBox(height: 4.h),
                      Text(
                        currentL10n().commonImageUnavailable,
                        style: TextStyle(
                          fontSize: 10.sp,
                          color: Colors.grey,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
          );
        },
      ),
    );
  }
}

// Widget d'image spécialement optimisé pour les POIs
class PoiImageWidget extends StatelessWidget {
  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;

  const PoiImageWidget({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    return CachedImageWidget(
      imageUrl: imageUrl,
      width: width,
      height: height,
      fit: fit,
      borderRadius: BorderRadius.circular(12.r),
      placeholder: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: const Color(0xFFE8D5A3),
          borderRadius: BorderRadius.circular(12.r),
        ),
        child: const Center(
          child: Icon(
            Icons.place,
            size: 40,
            color: Color(0xFF3860F8),
          ),
        ),
      ),
      errorWidget: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: const Color(0xFFE8D5A3),
          borderRadius: BorderRadius.circular(12.r),
        ),
        child: const Center(
          child: Icon(
            Icons.place,
            size: 40,
            color: Color(0xFF3860F8),
          ),
        ),
      ),
    );
  }
}

// Widget d'image spécialement optimisé pour les événements
class EventImageWidget extends StatelessWidget {
  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;

  const EventImageWidget({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    return CachedImageWidget(
      imageUrl: imageUrl,
      width: width,
      height: height,
      fit: fit,
      borderRadius: BorderRadius.circular(8.r),
      placeholder: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: const Color(0xFF3860F8),
          borderRadius: BorderRadius.circular(8.r),
        ),
        child: const Center(
          child: Icon(
            Icons.event,
            size: 40,
            color: Colors.white,
          ),
        ),
      ),
      errorWidget: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: const Color(0xFF3860F8),
          borderRadius: BorderRadius.circular(8.r),
        ),
        child: const Center(
          child: Icon(
            Icons.event,
            size: 40,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}