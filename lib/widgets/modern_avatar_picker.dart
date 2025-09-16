import 'package:flutter/material.dart';

class ModernAvatarPicker extends StatelessWidget {
  final String? imageBase64;
  final String fallbackText;
  final double size;
  final VoidCallback onTap;
  final Color? backgroundColor;
  final Color? foregroundColor;

  const ModernAvatarPicker({
    super.key,
    this.imageBase64,
    required this.fallbackText,
    this.size = 120,
    required this.onTap,
    this.backgroundColor,
    this.foregroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primaryColor = theme.primaryColor;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            colors: [
              primaryColor.withOpacity(0.1),
              primaryColor.withOpacity(0.05),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(
            color: primaryColor.withOpacity(0.2),
            width: 3,
          ),
          boxShadow: [
            BoxShadow(
              color: primaryColor.withOpacity(0.15),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Avatar content
            Center(
              child: imageBase64 != null && imageBase64!.isNotEmpty
                  ? ClipOval(
                      child: Image.memory(
                        Uri.parse('data:image/png;base64,$imageBase64').data!.contentAsBytes(),
                        width: size - 6,
                        height: size - 6,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => _buildFallbackAvatar(theme),
                      ),
                    )
                  : _buildFallbackAvatar(theme),
            ),
            // Camera button
            Positioned(
              bottom: 4,
              right: 4,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: primaryColor,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.camera_alt_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFallbackAvatar(ThemeData theme) {
    return Container(
      width: size - 6,
      height: size - 6,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [
            theme.primaryColor.withOpacity(0.15),
            theme.primaryColor.withOpacity(0.08),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Text(
          fallbackText.isNotEmpty ? fallbackText[0].toUpperCase() : '?',
          style: TextStyle(
            fontSize: size * 0.35,
            fontWeight: FontWeight.w700,
            color: theme.primaryColor,
            letterSpacing: -1,
          ),
        ),
      ),
    );
  }
}
