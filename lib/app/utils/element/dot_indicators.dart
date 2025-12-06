import 'package:flutter/material.dart';
import 'package:eachat/app/utils/theme/ngoma_theme.dart';

class DotIndicator extends StatelessWidget {
  const DotIndicator({
    super.key,
    this.isActive = false,
    this.inActiveColor,
    this.activeColor,
  });

  final bool isActive;

  final Color? inActiveColor, activeColor;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      height: isActive ? 12 : 4,
      width: 4,
      decoration: BoxDecoration(
        color: isActive
            ? activeColor
            : inActiveColor ?? ngoma.primaryColor, // ✅ Utilisation ici,
        borderRadius: const BorderRadius.all(Radius.circular(16.0)),
      ),
    );
  }
}
