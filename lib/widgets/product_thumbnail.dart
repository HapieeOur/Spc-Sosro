import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:spc_sosro/core/theme/app_colors.dart';

class ProductThumbnail extends StatelessWidget {
  final String? imageUrl;
  final String? productName;
  final double width;
  final double height;
  final double borderRadius;
  final BoxFit fit;

  const ProductThumbnail({
    super.key,
    this.imageUrl,
    this.productName,
    this.width = 44,
    this.height = 44,
    this.borderRadius = 8,
    this.fit = BoxFit.cover,
  });

  Widget _buildPlaceholder() {
    final initial = (productName != null && productName!.isNotEmpty)
        ? productName![0].toUpperCase()
        : 'S';

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.merahMuda,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: AppColors.garis),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.local_drink_rounded,
              color: AppColors.merahSosro,
              size: (width * 0.42).clamp(16.0, 36.0),
            ),
            if (height >= 56) ...[
              const SizedBox(height: 2),
              Text(
                initial,
                style: TextStyle(
                  color: AppColors.merahSosro,
                  fontWeight: FontWeight.w900,
                  fontSize: (height * 0.2).clamp(10.0, 14.0),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (imageUrl == null || imageUrl!.trim().isEmpty) {
      return _buildPlaceholder();
    }

    final url = imageUrl!.trim();
    Widget imageWidget;

    try {
      if (url.startsWith('data:image/') || url.length > 200 && !url.startsWith('http') && !url.startsWith('/')) {
        // Base64 Data URL or raw base64 string
        String base64Data = url;
        if (url.contains(',')) {
          base64Data = url.split(',').last;
        }
        final bytes = base64Decode(base64Data);
        imageWidget = Image.memory(
          bytes,
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (_, _, _) => _buildPlaceholder(),
        );
      } else if (url.startsWith('http://') || url.startsWith('https://')) {
        // Remote URL
        imageWidget = Image.network(
          url,
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (_, _, _) => _buildPlaceholder(),
        );
      } else if (url.startsWith('assets/')) {
        // Asset Image
        imageWidget = Image.asset(
          url,
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (_, _, _) => _buildPlaceholder(),
        );
      } else {
        // Local File Path
        final file = File(url);
        if (file.existsSync()) {
          imageWidget = Image.file(
            file,
            width: width,
            height: height,
            fit: fit,
            errorBuilder: (_, _, _) => _buildPlaceholder(),
          );
        } else {
          imageWidget = _buildPlaceholder();
        }
      }
    } catch (_) {
      imageWidget = _buildPlaceholder();
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: imageWidget,
    );
  }
}
