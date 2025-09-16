import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';

class CircularImageWidget extends StatelessWidget {
  final String? base64Image;
  final double radius;
  final String fallbackText;
  final Color backgroundColor;
  final Color textColor;

  const CircularImageWidget({
    Key? key,
    this.base64Image,
    required this.radius,
    required this.fallbackText,
    this.backgroundColor = Colors.grey,
    this.textColor = Colors.white,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (base64Image != null && base64Image!.isNotEmpty && base64Image != 'false') {
      try {
        final Uint8List imageBytes = base64Decode(base64Image!);
        return CircleAvatar(
          radius: radius,
          backgroundImage: MemoryImage(imageBytes),
          backgroundColor: backgroundColor,
          onBackgroundImageError: (exception, stackTrace) {
            // Fallback to text avatar if image fails to load
          },
          child: null,
        );
      } catch (e) {
        // If base64 decoding fails, show fallback
        return CircleAvatar(
          radius: radius,
          backgroundColor: backgroundColor,
          child: Text(
            fallbackText,
            style: TextStyle(
              color: textColor,
              fontSize: radius * 0.6,
              fontWeight: FontWeight.bold,
            ),
          ),
        );
      }
    }

    // Show fallback text avatar
    return CircleAvatar(
      radius: radius,
      backgroundColor: backgroundColor,
      child: Text(
        fallbackText,
        style: TextStyle(
          color: textColor,
          fontSize: radius * 0.6,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
