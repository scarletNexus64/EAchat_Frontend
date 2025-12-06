import 'package:flutter/material.dart';
import 'package:eachat/app/utils/theme/ngoma_theme.dart';
import 'dart:math' as math;

class PaymentOverlayWidget extends StatefulWidget {
  final String message;
  final String? subMessage;
  final VoidCallback? onCancel;
  final int elapsedSeconds;

  const PaymentOverlayWidget({
    super.key,
    this.message = 'Traitement du paiement en cours...',
    this.subMessage,
    this.onCancel,
    this.elapsedSeconds = 0,
  });

  @override
  State<PaymentOverlayWidget> createState() => _PaymentOverlayWidgetState();
}

class _PaymentOverlayWidgetState extends State<PaymentOverlayWidget>
    with TickerProviderStateMixin {
  late AnimationController _rotationController;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _rotationController = AnimationController(
      duration: Duration(seconds: 3),
      vsync: this,
    )..repeat();

    _pulseController = AnimationController(
      duration: Duration(seconds: 1),
      vsync: this,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _rotationController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  String _formatTime(int seconds) {
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Material(
      color: Colors.transparent,
      child: Container(
        width: double.infinity,
        height: double.infinity,
        color: Colors.black.withOpacity(0.7),
        child: Center(
          child: Container(
            width: size.width * 0.85,
            padding: EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.grey[900],
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: ngoma.primaryColor.withOpacity(0.3),
                  blurRadius: 20,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Animation de paiement
                Stack(
                  alignment: Alignment.center,
                  children: [
                    // Cercle externe rotatif
                    AnimatedBuilder(
                      animation: _rotationController,
                      builder: (context, child) {
                        return Transform.rotate(
                          angle: _rotationController.value * 2 * math.pi,
                          child: Container(
                            width: 80,
                            height: 80,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: SweepGradient(
                                colors: [
                                  ngoma.primaryColor.withOpacity(0.1),
                                  ngoma.primaryColor,
                                  ngoma.primaryColor.withOpacity(0.1),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    // Icône centrale avec pulsation
                    AnimatedBuilder(
                      animation: _pulseController,
                      builder: (context, child) {
                        return Transform.scale(
                          scale: 0.9 + (_pulseController.value * 0.1),
                          child: Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.grey[900],
                              border: Border.all(
                                color: ngoma.primaryColor,
                                width: 2,
                              ),
                            ),
                            child: Icon(
                              Icons.payment,
                              color: ngoma.primaryColor,
                              size: 30,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),

                SizedBox(height: 24),

                // Message principal
                Text(
                  widget.message,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),

                SizedBox(height: 12),

                // Sous-message
                Text(
                  widget.subMessage ??
                      'Veuillez suivre les instructions sur votre téléphone',
                  style: TextStyle(
                    color: Colors.grey[400],
                    fontSize: 14,
                  ),
                  textAlign: TextAlign.center,
                ),

                SizedBox(height: 20),

                // Barre de progression
                Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[800],
                    borderRadius: BorderRadius.circular(2),
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return Stack(
                        children: [
                          AnimatedContainer(
                            duration: Duration(seconds: 1),
                            width: constraints.maxWidth *
                                (widget.elapsedSeconds / 120),
                            height: 4,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  ngoma.primaryColor,
                                  ngoma.primaryColor.withBlue(180),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),

                SizedBox(height: 12),

                // Timer
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.timer_outlined,
                      color: Colors.grey[400],
                      size: 16,
                    ),
                    SizedBox(width: 6),
                    Text(
                      _formatTime(widget.elapsedSeconds),
                      style: TextStyle(
                        color: Colors.grey[400],
                        fontSize: 14,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),

                if (widget.onCancel != null) ...[
                  SizedBox(height: 20),
                  // Bouton annuler
                  TextButton(
                    onPressed: widget.onCancel,
                    style: TextButton.styleFrom(
                      padding:
                          EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      backgroundColor: Colors.red.withOpacity(0.1),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: BorderSide(
                          color: Colors.red.withOpacity(0.5),
                          width: 1,
                        ),
                      ),
                    ),
                    child: Text(
                      'Annuler',
                      style: TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
