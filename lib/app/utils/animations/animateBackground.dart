import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'package:eachat/app/utils/theme/ngoma_theme.dart';

class AnimatedBackground extends StatefulWidget {
  final Widget child;
  const AnimatedBackground({super.key, required this.child});

  @override
  State<AnimatedBackground> createState() => _AnimatedBackgroundState();
}

class _AnimatedBackgroundState extends State<AnimatedBackground>
    with TickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<ParticleModel> particles;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 10),
      vsync: this,
    )..repeat();

    // Création des particules pour l'arrière-plan
    particles = List.generate(15, (index) {
      return ParticleModel(
        position: Offset(
          math.Random().nextDouble() * 400,
          math.Random().nextDouble() * 800,
        ),
        speed: math.Random().nextDouble() * 2 + 0.5,
        size: math.Random().nextDouble() * 15 + 5,
        opacity: math.Random().nextDouble() * 0.6 + 0.2,
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Particules animées
        ...particles.map((particle) => AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                final value = _controller.value;
                final yOffset = particle.speed * 800 * value;

                return Positioned(
                  left: particle.position.dx,
                  top: (particle.position.dy + yOffset) % 800,
                  child: Container(
                    width: particle.size,
                    height: particle.size,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: ngoma.primaryColor
                          .withValues(alpha: particle.opacity),
                    ),
                  ),
                );
              },
            )),
        widget.child,
      ],
    );
  }
}

class GlowingButton extends StatefulWidget {
  final Future<void> Function()? onPressed;
  final Widget child;
  final Color glowColor;
  final double width;
  final double height;

  const GlowingButton({
    super.key,
    required this.onPressed,
    required this.child,
    required this.glowColor,
    this.width = double.infinity,
    this.height = 56,
  });

  @override
  State<GlowingButton> createState() => _GlowingButtonState();
}

class _GlowingButtonState extends State<GlowingButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _glowController;
  late Animation<double> _glowAnimation;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _glowController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _glowAnimation = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(
        parent: _glowController,
        curve: Curves.easeInOut,
      ),
    );

    _glowController.repeat(reverse: true);
  }

  @override
  void dispose() {
    _glowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) => setState(() => _isPressed = false),
      onTapCancel: () => setState(() => _isPressed = false),
      child: AnimatedBuilder(
        animation: _glowAnimation,
        builder: (context, child) {
          return Container(
            width: widget.width,
            height: widget.height,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: widget.glowColor
                      .withValues(alpha: 0.5 * _glowAnimation.value),
                  blurRadius: 20 * _glowAnimation.value,
                  spreadRadius: _isPressed ? 1 : 2 * _glowAnimation.value,
                ),
              ],
            ),
            child: MaterialButton(
              onPressed: widget.onPressed,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              child: widget.child,
            ),
          );
        },
      ),
    );
  }
}

class FloatingLabel extends StatelessWidget {
  final String text;
  final TextStyle style;
  final double angle;

  const FloatingLabel({
    super.key,
    required this.text,
    required this.style,
    this.angle = -0.2,
  });

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angle,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: ngoma.primaryColor,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: ngoma.primaryColor.withValues(alpha: 0.3),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Text(
          text,
          style: style,
        ),
      ),
    );
  }
}

class CustomPhoneField extends StatelessWidget {
  final TextEditingController controller;
  final Function(String) onChanged;
  final String? Function(String?)? validator;

  const CustomPhoneField({
    super.key,
    required this.controller,
    required this.onChanged,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[900]?.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: ngoma.primaryColor.withValues(alpha: 0.2),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            spreadRadius: 1,
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextFormField(
        controller: controller,
        onChanged: onChanged,
        validator: validator,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 16,
          letterSpacing: 0.5,
        ),
        decoration: InputDecoration(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 24,
          ),
          border: InputBorder.none,
          hintText: 'Numéro de téléphone',
          hintStyle: TextStyle(
            color: Colors.grey[500],
            fontSize: 16,
            letterSpacing: 0.5,
          ),
          prefixIcon: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              border: Border(
                right: BorderSide(
                  color: Colors.grey[700]!,
                  width: 1,
                ),
              ),
            ),
            child: Text(
              '+1', // À remplacer par le code pays sélectionné
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Modèle pour les particules d'arrière-plan
class ParticleModel {
  final Offset position;
  final double speed;
  final double size;
  final double opacity;

  ParticleModel({
    required this.position,
    required this.speed,
    required this.size,
    required this.opacity,
  });
}

// Widget pour effet de morphing sur le texte
class MorphingText extends StatefulWidget {
  final String text;
  final TextStyle style;

  const MorphingText({
    super.key,
    required this.text,
    required this.style,
  });

  @override
  State<MorphingText> createState() => _MorphingTextState();
}

class _MorphingTextState extends State<MorphingText>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  String _oldText = '';
  String _currentText = '';

  @override
  void initState() {
    super.initState();
    _currentText = widget.text;
    _controller = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );

    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    );
  }

  @override
  void didUpdateWidget(MorphingText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      _oldText = oldWidget.text;
      _currentText = widget.text;
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Stack(
          children: [
            Opacity(
              opacity: 1 - _animation.value,
              child: Text(_oldText, style: widget.style),
            ),
            Opacity(
              opacity: _animation.value,
              child: Text(_currentText, style: widget.style),
            ),
          ],
        );
      },
    );
  }
}
