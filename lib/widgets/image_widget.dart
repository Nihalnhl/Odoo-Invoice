import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';

class OdooImageWidget extends StatelessWidget {
  final String? base64Image;
  final double? width;
  final double? height;
  final double? radius;
  final Widget? placeholder;
  final BoxFit fit;

  const OdooImageWidget({
    Key? key,
    this.base64Image,
    this.width,
    this.height,
    this.radius,
    this.placeholder,
    this.fit = BoxFit.cover,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Debug logging for image display
    print('OdooImageWidget: base64Image is ${base64Image == null ? 'null' : base64Image!.isEmpty ? 'empty' : base64Image == 'false' ? 'false' : 'has data'}');

    if (base64Image == null || base64Image!.isEmpty || base64Image == 'false') {
      print('OdooImageWidget: Using placeholder');
      return placeholder ?? _buildDefaultPlaceholder(context);
    }

    try {
      print('OdooImageWidget: Attempting to decode base64 image');
      final Uint8List imageBytes = base64Decode(base64Image!);
      print('OdooImageWidget: Successfully decoded ${imageBytes.length} bytes');
      
      Widget imageWidget = Image.memory(
        imageBytes,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) {
          return placeholder ?? _buildDefaultPlaceholder(context);
        },
      );

      if (radius != null) {
        imageWidget = ClipRRect(
          borderRadius: BorderRadius.circular(radius!),
          child: imageWidget,
        );
      }

      return imageWidget;
    } catch (e) {
      return placeholder ?? _buildDefaultPlaceholder(context);
    }
  }

  Widget _buildDefaultPlaceholder(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Theme.of(context).primaryColor.withOpacity(0.1),
        borderRadius: radius != null ? BorderRadius.circular(radius!) : null,
      ),
      child: Icon(
        Icons.image,
        size: (width != null && height != null) ? (width! + height!) / 4 : 24,
        color: Theme.of(context).primaryColor.withOpacity(0.5),
      ),
    );
  }
}

class CircularImageWidget extends StatelessWidget {
  final String? base64Image;
  final double radius;
  final String? fallbackText;
  final Color? backgroundColor;
  final Color? textColor;

  const CircularImageWidget({
    Key? key,
    this.base64Image,
    required this.radius,
    this.fallbackText,
    this.backgroundColor,
    this.textColor,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (base64Image != null && base64Image!.isNotEmpty && base64Image != 'false') {
      try {
        final Uint8List imageBytes = base64Decode(base64Image!);
        return CircleAvatar(
          radius: radius,
          backgroundImage: MemoryImage(imageBytes),
          onBackgroundImageError: (exception, stackTrace) {
            // Will fall back to the child widget
          },
          child: null,
        );
      } catch (e) {
        // Fall through to default avatar
      }
    }

    // Default avatar with text
    return CircleAvatar(
      radius: radius,
      backgroundColor: backgroundColor ?? Theme.of(context).primaryColor.withOpacity(0.1),
      child: Text(
        fallbackText?.isNotEmpty == true ? fallbackText![0].toUpperCase() : '?',
        style: TextStyle(
          color: textColor ?? Theme.of(context).primaryColor,
          fontSize: radius * 0.6,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
