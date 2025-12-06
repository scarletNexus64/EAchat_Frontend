// payment_loading_ultra_modern.dart - Version avec animations avancées

import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart';
import 'package:eachat/app/modules/souscribtion/controllers/souscribtion_controller.dart';
import 'dart:math' as math;

import 'package:eachat/app/utils/theme/ngoma_theme.dart';

class PaymentLoadingView extends StatefulWidget {
  const PaymentLoadingView({super.key});

  @override
  _PaymentLoadingViewState createState() => _PaymentLoadingViewState();
}

class _PaymentLoadingViewState extends State<PaymentLoadingView>
    with TickerProviderStateMixin {
  late AnimationController _rotationController;
  late AnimationController _pulseController;
  late AnimationController _waveController;

  @override
  void initState() {
    super.initState();

    _rotationController = AnimationController(
      duration: Duration(seconds: 10),
      vsync: this,
    )..repeat();

    _pulseController = AnimationController(
      duration: Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);

    _waveController = AnimationController(
      duration: Duration(seconds: 3),
      vsync: this,
    )..repeat();

    HapticFeedback.lightImpact();
  }

  @override
  void dispose() {
    _rotationController.dispose();
    _pulseController.dispose();
    _waveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<SouscribtionController>();
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: ngoma.darkColor,
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.center,
            radius: 1.5,
            colors: [
              ngoma.darkColor.withBlue(40),
              ngoma.darkColor,
              Colors.black,
            ],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              // Particules d'arrière-plan animées
              _buildAnimatedBackground(),

              // Contenu principal
              SingleChildScrollView(
                physics: BouncingScrollPhysics(),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    children: [
                      SizedBox(height: 20),

                      // Header minimaliste
                      _buildHeader(controller),

                      SizedBox(height: size.height * 0.1),

                      // Animation centrale futuriste
                      _buildFuturisticAnimation(controller),

                      SizedBox(height: 50),

                      // Informations du paiement avec effet néon
                      _buildNeonInfoCard(controller),

                      SizedBox(height: 40),

                      // Progress steps modernes
                      _buildModernProgressSteps(controller),

                      SizedBox(height: 40),

                      // Boutons flottants
                      _buildFloatingActions(controller),

                      SizedBox(height: 30),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAnimatedBackground() {
    return Positioned.fill(
      child: AnimatedBuilder(
        animation: _waveController,
        builder: (context, child) {
          return CustomPaint(
            painter: WaveBackgroundPainter(
              animation: _waveController.value,
              color: ngoma.primaryColor.withOpacity(0.05),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader(SouscribtionController controller) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Obx(() => controller.canCancelPayment
            ? Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.1),
                ),
                child: IconButton(
                  icon: Icon(Icons.close, color: ngoma.tertiaryColor),
                  onPressed: controller.cancelPayment,
                ),
              )
            : SizedBox(width: 48)),
      ],
    );
  }

  Widget _buildFuturisticAnimation(SouscribtionController controller) {
    return SizedBox(
      height: 280,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Anneaux rotatifs
          ...List.generate(3, (index) {
            return AnimatedBuilder(
              animation: _rotationController,
              builder: (context, child) {
                return Transform.rotate(
                  angle: _rotationController.value *
                      2 *
                      math.pi *
                      (index.isEven ? 1 : -1),
                  child: Container(
                    width: 200 + (index * 30).toDouble(),
                    height: 200 + (index * 30).toDouble(),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: ngoma.primaryColor
                            .withOpacity(0.2 - (index * 0.05)),
                        width: 1,
                      ),
                    ),
                  ),
                );
              },
            );
          }),

          // Cercle central avec effet de pulsation
          AnimatedBuilder(
            animation: _pulseController,
            builder: (context, child) {
              return Transform.scale(
                scale: 1.0 + (_pulseController.value * 0.1),
                child: Container(
                  width: 160,
                  height: 160,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        ngoma.primaryColor.withOpacity(0.3),
                        ngoma.primaryColor.withOpacity(0.1),
                        Colors.transparent,
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: ngoma.primaryColor.withOpacity(0.5),
                        blurRadius: 30,
                        spreadRadius: 10,
                      ),
                    ],
                  ),
                  child: Center(
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: ngoma.darkColor,
                        border: Border.all(
                          color: ngoma.primaryColor,
                          width: 2,
                        ),
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Progress circulaire custom
                          SizedBox(
                            width: 120,
                            height: 120,
                            child: Obx(() => CustomPaint(
                                  painter: CircularProgressPainter(
                                    progress: controller.paymentProgress,
                                    color: ngoma.primaryColor,
                                    backgroundColor:
                                        ngoma.primaryColor.withOpacity(0.1),
                                  ),
                                )),
                          ),

                          // Contenu central
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.contactless,
                                color: ngoma.primaryColor,
                                size: 32,
                              ),
                              SizedBox(height: 8),
                              Obx(() => Text(
                                    '${(controller.paymentProgress * 100).toInt()}%',
                                    style: TextStyle(
                                      color: ngoma.tertiaryColor,
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 1,
                                    ),
                                  )),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),

          // Timer en bas
          Positioned(
            bottom: 0,
            child: Obx(() => Container(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: ngoma.primaryColor.withOpacity(0.3),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.timer,
                        color: ngoma.primaryColor,
                        size: 16,
                      ),
                      SizedBox(width: 8),
                      Text(
                        _formatTime(controller.elapsedSeconds),
                        style: TextStyle(
                          color: ngoma.tertiaryColor,
                          fontSize: 14,
                          fontFamily: 'monospace',
                          letterSpacing: 2,
                        ),
                      ),
                    ],
                  ),
                )),
          ),
        ],
      ),
    );
  }

  Widget _buildNeonInfoCard(SouscribtionController controller) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: Colors.black.withOpacity(0.3),
        border: Border.all(
          color: ngoma.primaryColor.withOpacity(0.5),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: ngoma.primaryColor.withOpacity(0.2),
            blurRadius: 20,
            offset: Offset(0, 10),
          ),
          BoxShadow(
            color: ngoma.primaryColor.withOpacity(0.1),
            blurRadius: 40,
            spreadRadius: -10,
            offset: Offset(0, 20),
          ),
        ],
      ),
      child: Column(
        children: [
          // Version simple et stable
          Obx(() {
            final packageName = controller.selectedPackage.value?.name ?? '';
            final isLongName = packageName.length > 15;

            if (isLongName) {
              // Layout vertical pour les noms longs
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildInfoItem(
                    icon: Icons.shopping_bag_outlined,
                    label: 'Forfait',
                    value: packageName,
                    color: ngoma.tertiaryColor,
                  ),
                  SizedBox(height: 16),
                  Container(
                    height: 1,
                    width: double.infinity,
                    color: ngoma.primaryColor.withValues(alpha: 0.2),
                  ),
                  SizedBox(height: 16),
                  _buildInfoItem(
                    icon: Icons.payments_outlined,
                    label: 'Montant',
                    value: '${controller.selectedPackage.value?.price ?? 0}',
                    suffix: 'FCFA',
                    color: ngoma.primaryColor,
                    isHighlighted: true,
                  ),
                ],
              );
            } else {
              // Layout horizontal pour les noms courts
              return IntrinsicHeight(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Expanded(
                      child: _buildInfoItem(
                        icon: Icons.shopping_bag_outlined,
                        label: 'payment_loading.package'.tr(),
                        value: packageName,
                        color: ngoma.tertiaryColor,
                      ),
                    ),
                    Container(
                      height: 40,
                      width: 1,
                      color: ngoma.primaryColor.withValues(alpha: 0.2),
                    ),
                    Expanded(
                      child: _buildInfoItem(
                        icon: Icons.payments_outlined,
                        label: 'payment_loading.amount'.tr(),
                        value:
                            '${controller.selectedPackage.value?.price ?? 0}',
                        suffix: 'FCFA',
                        color: ngoma.primaryColor,
                        isHighlighted: true,
                      ),
                    ),
                  ],
                ),
              );
            }
          }),

          SizedBox(height: 20),

          Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: ngoma.primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: ngoma.primaryColor.withOpacity(0.2),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                AnimatedBuilder(
                  animation: _pulseController,
                  builder: (context, child) {
                    return Container(
                      padding: EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: ngoma.primaryColor
                            .withOpacity(0.2 + (_pulseController.value * 0.2)),
                      ),
                      child: Icon(
                        Icons.phone_android,
                        color: ngoma.primaryColor,
                        size: 20,
                      ),
                    );
                  },
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'payment_loading.ussd_validation'.tr(),
                        style: TextStyle(
                          color: ngoma.tertiaryColor,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 2),
                      Obx(() => Text(
                            controller.paymentStatusMessage,
                            style: TextStyle(
                              color: ngoma.tertiaryColor.withOpacity(0.7),
                              fontSize: 12,
                            ),
                          )),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoItem({
    required IconData icon,
    required String label,
    required String value,
    String? suffix,
    required Color color,
    bool isHighlighted = false,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          color: color.withValues(alpha: 0.7),
          size: 24,
        ),
        SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(
            color: ngoma.tertiaryColor.withValues(alpha: 0.6),
            fontSize: 12,
          ),
        ),
        SizedBox(height: 4),
        // Responsive text pour éviter le débordement
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 150),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    color: color,
                    fontSize: isHighlighted ? 22 : 16,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                if (suffix != null) ...[
                  SizedBox(width: 4),
                  Text(
                    suffix,
                    style: TextStyle(
                      color: color.withValues(alpha: 0.7),
                      fontSize: 12,
                      fontWeight: FontWeight.normal,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildModernProgressSteps(SouscribtionController controller) {
    return SizedBox(
      height: 60,
      child: Row(
        children: [
          _buildStepIndicator(
            stepNumber: 1,
            isCompleted: true,
            isActive: false,
            label: 'payment_loading.initiated'.tr(),
          ),
          Expanded(child: _buildStepConnector(isCompleted: true)),
          Obx(() => _buildStepIndicator(
                stepNumber: 2,
                isCompleted: false,
                isActive: controller.paymentProgress < 1.0,
                label: 'payment_loading.validation'.tr(),
              )),
          Expanded(
              child: Obx(() => _buildStepConnector(
                    isCompleted: controller.paymentProgress >= 1.0,
                  ))),
          Obx(() => _buildStepIndicator(
                stepNumber: 3,
                isCompleted: controller.paymentProgress >= 1.0,
                isActive: false,
                label: 'payment_loading.confirmed'.tr(),
              )),
        ],
      ),
    );
  }

  Widget _buildStepIndicator({
    required int stepNumber,
    required bool isCompleted,
    required bool isActive,
    required String label,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: Duration(milliseconds: 300),
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isCompleted
                ? ngoma.primaryColor
                : isActive
                    ? ngoma.primaryColor.withOpacity(0.2)
                    : Colors.transparent,
            border: Border.all(
              color: isCompleted || isActive
                  ? ngoma.primaryColor
                  : ngoma.primaryColor.withOpacity(0.3),
              width: 2,
            ),
            boxShadow: isActive
                ? [
                    BoxShadow(
                      color: ngoma.primaryColor.withOpacity(0.5),
                      blurRadius: 10,
                      spreadRadius: 2,
                    ),
                  ]
                : [],
          ),
          child: Center(
            child: isCompleted
                ? Icon(Icons.check, color: Colors.white, size: 20)
                : Text(
                    '$stepNumber',
                    style: TextStyle(
                      color: isActive
                          ? ngoma.primaryColor
                          : ngoma.tertiaryColor.withOpacity(0.5),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
        ),
        SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: isCompleted || isActive
                ? ngoma.tertiaryColor
                : ngoma.tertiaryColor.withOpacity(0.5),
            fontSize: 11,
            fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ],
    );
  }

  Widget _buildStepConnector({required bool isCompleted}) {
    return SizedBox(
      height: 2,
      child: AnimatedContainer(
        duration: Duration(milliseconds: 300),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isCompleted
                ? [ngoma.primaryColor, ngoma.primaryColor]
                : [
                    ngoma.primaryColor.withOpacity(0.3),
                    ngoma.primaryColor.withOpacity(0.1),
                  ],
          ),
        ),
      ),
    );
  }

  Widget _buildFloatingActions(SouscribtionController controller) {
    return Obx(() => AnimatedContainer(
          duration: Duration(milliseconds: 500),
          child: controller.elapsedSeconds > 30
              ? Row(
                  children: [
                    Expanded(
                      child: _buildGlowingButton(
                        onTap: controller.checkPaymentStatusManually,
                        icon: Icons.refresh,
                        label: 'payment_loading.refresh'.tr(),
                        isPrimary: true,
                      ),
                    ),
                    if (controller.canCancelPayment) ...[
                      SizedBox(width: 16),
                      _buildGlowingButton(
                        onTap: controller.cancelPayment,
                        icon: Icons.close,
                        label: 'cancel'.tr(),
                        isPrimary: false,
                      ),
                    ],
                  ],
                )
              : controller.canCancelPayment
                  ? _buildGlowingButton(
                      onTap: controller.cancelPayment,
                      icon: Icons.close,
                      label: 'payment_loading.cancel_payment'.tr(),
                      isPrimary: false,
                    )
                  : SizedBox.shrink(),
        ));
  }

  Widget _buildGlowingButton({
    required VoidCallback onTap,
    required IconData icon,
    required String label,
    required bool isPrimary,
  }) {
    return Container(
      height: 54,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(27),
        gradient: isPrimary
            ? LinearGradient(
                colors: [
                  ngoma.primaryColor,
                  ngoma.primaryColor.withBlue(180),
                ],
              )
            : null,
        color: isPrimary ? null : Colors.transparent,
        border: isPrimary
            ? null
            : Border.all(
                color: Colors.red.withOpacity(0.5),
                width: 1,
              ),
        boxShadow: isPrimary
            ? [
                BoxShadow(
                  color: ngoma.primaryColor.withOpacity(0.4),
                  blurRadius: 20,
                  offset: Offset(0, 10),
                ),
              ]
            : [],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(27),
          child: Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  color: isPrimary ? Colors.white : Colors.red.withOpacity(0.7),
                  size: 20,
                ),
                SizedBox(width: 8),
                Text(
                  label,
                  style: TextStyle(
                    color:
                        isPrimary ? Colors.white : Colors.red.withOpacity(0.7),
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatTime(int seconds) {
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }
}

// Custom Painters
class CircularProgressPainter extends CustomPainter {
  final double progress;
  final Color color;
  final Color backgroundColor;

  CircularProgressPainter({
    required this.progress,
    required this.color,
    required this.backgroundColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // Background circle
    final backgroundPaint = Paint()
      ..color = backgroundColor
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;

    canvas.drawCircle(center, radius, backgroundPaint);

    // Progress arc
    final progressPaint = Paint()
      ..color = color
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => true;
}

class WaveBackgroundPainter extends CustomPainter {
  final double animation;
  final Color color;

  WaveBackgroundPainter({
    required this.animation,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path();

    for (int i = 0; i < 3; i++) {
      final waveHeight = 50.0;
      final waveLength = size.width;
      final yOffset = size.height * (0.3 + i * 0.2);

      path.moveTo(0, yOffset);

      for (double x = 0; x <= size.width; x += 10) {
        final y = yOffset +
            math.sin((x / waveLength * 2 * math.pi) +
                    (animation * 2 * math.pi)) *
                waveHeight;
        path.lineTo(x, y);
      }

      path.lineTo(size.width, size.height);
      path.lineTo(0, size.height);
      path.close();

      canvas.drawPath(path, paint);
      path.reset();
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => true;
}
