// lib/app/utils/widgets/frozen_effect_widget.dart

import 'dart:math' as math;
import 'package:flutter/material.dart';

class FrozenEffectWidget extends StatefulWidget {
  final Widget child;
  final bool isFrozen;
  final bool showBadge;
  final String? badgeText;

  const FrozenEffectWidget({
    super.key,
    required this.child,
    required this.isFrozen,
    this.showBadge = true,
    this.badgeText,
  });

  @override
  State<FrozenEffectWidget> createState() => _FrozenEffectWidgetState();
}

class _FrozenEffectWidgetState extends State<FrozenEffectWidget>
    with TickerProviderStateMixin {
  late AnimationController _shimmerController;
  late AnimationController _particleController;
  late Animation<double> _shimmerAnimation;
  late Animation<double> _particleAnimation;

  @override
  void initState() {
    super.initState();
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    );
    _particleController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    );

    _shimmerAnimation = Tween<double>(
      begin: -1.0,
      end: 2.0,
    ).animate(CurvedAnimation(
      parent: _shimmerController,
      curve: Curves.easeInOut,
    ));

    _particleAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(_particleController);

    if (widget.isFrozen) {
      _shimmerController.repeat();
      _particleController.repeat();
    }
  }

  @override
  void didUpdateWidget(FrozenEffectWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isFrozen && !oldWidget.isFrozen) {
      _shimmerController.repeat();
      _particleController.repeat();
    } else if (!widget.isFrozen && oldWidget.isFrozen) {
      _shimmerController.stop();
      _particleController.stop();
    }
  }

  @override
  void dispose() {
    _shimmerController.dispose();
    _particleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isFrozen) {
      return widget.child;
    }

    return Stack(
      children: [
        // L'enfant original avec filtre de couleur
        ColorFiltered(
          colorFilter: const ColorFilter.matrix([
            0.7, 0, 0, 0, 20,  // Red
            0, 0.7, 0, 0, 30,  // Green
            0, 0, 0.9, 0, 40,  // Blue (plus fort pour effet bleuté)
            0, 0, 0, 1, 0,     // Alpha
          ]),
          child: widget.child,
        ),

        // Overlay avec effet de givre
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _shimmerAnimation,
              builder: (context, child) {
                return CustomPaint(
                  painter: FrostPainter(
                    shimmerValue: _shimmerAnimation.value,
                  ),
                );
              },
            ),
          ),
        ),

        // Particules de neige animées
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _particleAnimation,
              builder: (context, child) {
                return CustomPaint(
                  painter: SnowParticlesPainter(
                    animationValue: _particleAnimation.value,
                  ),
                );
              },
            ),
          ),
        ),

        // Badge indicateur
        if (widget.showBadge)
          Positioned(
            top: 8,
            right: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.blue[300]!.withValues(alpha: 0.9),
                    Colors.blue[500]!.withValues(alpha: 0.9),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.blue[900]!.withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.3),
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.ac_unit,
                    size: 14,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    widget.badgeText ?? 'Gelé',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

// Painter pour l'effet de givre
class FrostPainter extends CustomPainter {
  final double shimmerValue;

  FrostPainter({required this.shimmerValue});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();

    // Gradient de givre avec effet shimmer
    final gradient = LinearGradient(
      begin: Alignment(-1 + shimmerValue, -1),
      end: Alignment(1 + shimmerValue, 1),
      colors: [
        Colors.white.withValues(alpha: 0.0),
        Colors.white.withValues(alpha: 0.15),
        Colors.blue[100]!.withValues(alpha: 0.2),
        Colors.white.withValues(alpha: 0.15),
        Colors.white.withValues(alpha: 0.0),
      ],
      stops: const [0.0, 0.3, 0.5, 0.7, 1.0],
    );

    paint.shader = gradient.createShader(
      Rect.fromLTWH(0, 0, size.width, size.height),
    );

    // Dessiner l'overlay avec le gradient
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      paint,
    );

    // Ajouter des cristaux de glace aux coins
    _drawIceCrystals(canvas, size);
  }

  void _drawIceCrystals(Canvas canvas, Size size) {
    final crystalPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.3)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    // Cristaux en haut à gauche
    _drawCrystal(canvas, Offset(10, 10), 15, crystalPaint);
    
    // Cristaux en bas à droite
    _drawCrystal(canvas, Offset(size.width - 20, size.height - 20), 12, crystalPaint);
  }

  void _drawCrystal(Canvas canvas, Offset center, double size, Paint paint) {
    final path = Path();
    
    // Dessiner une étoile à 6 branches (cristal de glace)
    for (int i = 0; i < 6; i++) {
      final angle = (i * 60) * math.pi / 180;
      final endPoint = Offset(
        center.dx + size * math.cos(angle),
        center.dy + size * math.sin(angle),
      );
      
      path.moveTo(center.dx, center.dy);
      path.lineTo(endPoint.dx, endPoint.dy);
      
      // Petites branches
      final branchAngle1 = angle - 0.3;
      final branchAngle2 = angle + 0.3;
      final branchSize = size * 0.4;
      
      path.moveTo(endPoint.dx - branchSize * math.cos(branchAngle1), 
                  endPoint.dy - branchSize * math.sin(branchAngle1));
      path.lineTo(endPoint.dx, endPoint.dy);
      path.lineTo(endPoint.dx - branchSize * math.cos(branchAngle2), 
                  endPoint.dy - branchSize * math.sin(branchAngle2));
    }
    
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(FrostPainter oldDelegate) {
    return oldDelegate.shimmerValue != shimmerValue;
  }
}

// Painter pour les particules de neige
class SnowParticlesPainter extends CustomPainter {
  final double animationValue;
  final List<SnowParticle> particles = [];

  SnowParticlesPainter({required this.animationValue}) {
    // Générer des particules si la liste est vide
    if (particles.isEmpty) {
      final random = math.Random();
      for (int i = 0; i < 15; i++) {
        particles.add(SnowParticle(
          x: random.nextDouble(),
          initialY: random.nextDouble() * 2 - 1, // Commencer au-dessus de l'écran
          size: random.nextDouble() * 3 + 1,
          speed: random.nextDouble() * 0.5 + 0.5,
          wobble: random.nextDouble() * 0.02,
        ));
      }
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.6)
      ..style = PaintingStyle.fill;

    for (final particle in particles) {
      final y = (particle.initialY + animationValue * particle.speed) % 1.2;
      final x = particle.x + math.sin(animationValue * math.pi * 2) * particle.wobble;
      
      canvas.drawCircle(
        Offset(x * size.width, y * size.height),
        particle.size,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(SnowParticlesPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue;
  }
}

class SnowParticle {
  final double x;
  final double initialY;
  final double size;
  final double speed;
  final double wobble;

  SnowParticle({
    required this.x,
    required this.initialY,
    required this.size,
    required this.speed,
    required this.wobble,
  });
}