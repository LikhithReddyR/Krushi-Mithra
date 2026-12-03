import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

class MachineryImage extends StatelessWidget {
  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final Widget? placeholder;

  const MachineryImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.placeholder,
  });

  @override
  Widget build(BuildContext context) {
    Widget imageWidget;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (imageUrl.startsWith('http://') || imageUrl.startsWith('https://')) {
      imageWidget = CachedNetworkImage(
        imageUrl: imageUrl,
        width: width,
        height: height,
        memCacheWidth: width != null ? (width! * 2).toInt() : 400,
        memCacheHeight: height != null ? (height! * 2).toInt() : null,
        fit: fit,
        fadeInDuration: Duration.zero,
        fadeOutDuration: Duration.zero,
        placeholder: (context, url) =>
            placeholder ??
            Container(
              width: width,
              height: height,
              color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
              alignment: Alignment.center,
              child: const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Color(0xFFF5A623),
                ),
              ),
            ),
        errorWidget: (context, url, error) =>
            placeholder ??
            Container(
              width: width,
              height: height,
              color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
              alignment: Alignment.center,
              child: const Icon(
                Icons.agriculture,
                color: Color(0xFFF5A623),
                size: 32,
              ),
            ),
      );
    } else {
      imageWidget = Image.asset(
        imageUrl,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) =>
            placeholder ??
            Container(
              width: width,
              height: height,
              color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
              alignment: Alignment.center,
              child: const Icon(
                Icons.agriculture,
                color: Color(0xFFF5A623),
                size: 32,
              ),
            ),
      );
    }

    if (borderRadius != null) {
      return ClipRRect(
        borderRadius: borderRadius!,
        child: imageWidget,
      );
    }
    return imageWidget;
  }
}
