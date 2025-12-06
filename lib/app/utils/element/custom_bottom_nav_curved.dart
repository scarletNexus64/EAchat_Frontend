import 'package:flutter/material.dart';
import 'package:eachat/app/utils/theme/ngoma_theme.dart';

class CustomBottomNavCurved extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;
  final VoidCallback? onPostTap;

  const CustomBottomNavCurved({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.onPostTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 75,
      child: Stack(
        children: [
          // Custom painted background
          CustomPaint(
            size: Size(MediaQuery.of(context).size.width, 75),
            painter: CurvedNavPainter(
              backgroundColor: Colors.grey[850]!,
              primaryColor: ngoma.primaryColor,
            ),
          ),
          // Navigation items
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              height: 75,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildNavItem(
                    icon: Icons.home_rounded,
                    label: 'Accueil',
                    isSelected: currentIndex == 0,
                    onTap: () => onTap(0),
                  ),
                  _buildNavItem(
                    icon: Icons.explore_rounded,
                    label: 'Explorer',
                    isSelected: currentIndex == 1,
                    onTap: () => onTap(1),
                  ),
                  const SizedBox(width: 60), // Space for center button
                  _buildNavItem(
                    icon: Icons.map_rounded,
                    label: 'Map',
                    isSelected: currentIndex == 2,
                    onTap: () => onTap(2),
                  ),
                  _buildNavItem(
                    icon: Icons.person_rounded,
                    label: 'Profil',
                    isSelected: currentIndex == 3,
                    onTap: () => onTap(3),
                  ),
                ],
              ),
            ),
          ),
          // Centered Post Button with animation
          Positioned(
            bottom: 20,
            left: MediaQuery.of(context).size.width / 2 - 28,
            child: GestureDetector(
              onTap: onPostTap,
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    colors: [
                      ngoma.primaryColor.withValues(alpha: 0.9),
                      ngoma.primaryColor,
                    ],
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: ngoma.primaryColor.withValues(alpha: 0.4),
                      spreadRadius: 2,
                      blurRadius: 15,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.add_rounded,
                  color: Colors.white,
                  size: 30,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      splashColor: ngoma.primaryColor.withValues(alpha: 0.1),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            color: isSelected ? ngoma.primaryColor : Colors.grey[500],
            size: 24,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              color: isSelected ? ngoma.primaryColor : Colors.grey[500],
              fontSize: 10,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}

class CurvedNavPainter extends CustomPainter {
  final Color backgroundColor;
  final Color primaryColor;

  CurvedNavPainter({
    required this.backgroundColor,
    required this.primaryColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.fill;

    final path = Path();
    final centerX = size.width / 2;

    // Start from top left
    path.moveTo(0, 20);

    // Left side curve
    path.quadraticBezierTo(0, 0, 20, 0);

    // Top line to center curve start
    path.lineTo(centerX - 35, 0);

    // Center curve (notch for button)
    path.quadraticBezierTo(centerX - 35, 0, centerX - 30, 5);
    path.arcToPoint(
      Offset(centerX + 30, 5),
      radius: const Radius.circular(30),
      clockwise: false,
    );
    path.quadraticBezierTo(centerX + 35, 0, centerX + 35, 0);

    // Top line from center curve to right
    path.lineTo(size.width - 20, 0);

    // Right side curve
    path.quadraticBezierTo(size.width, 0, size.width, 20);

    // Bottom
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();

    // Add shadow
    canvas.drawShadow(path, Colors.black.withValues(alpha: 0.3), 10, false);

    // Draw the path
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
