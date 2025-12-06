import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:eachat/app/utils/theme/ngoma_theme.dart';
import '../controllers/certification_steps_controller.dart';

class CertificationStepsView extends GetView<CertificationStepsController> {
  const CertificationStepsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ngoma.darkColor,
      appBar: AppBar(
        backgroundColor: ngoma.darkColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: ngoma.tertiaryColor),
          onPressed: () => Get.back(),
        ),
        title: Text(
          'Certification ${controller.selectedPackage.name}',
          style: TextStyle(
            color: ngoma.tertiaryColor,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          // Indicateur de progression
          _buildProgressIndicator(),

          // Contenu de l'étape actuelle
          Expanded(
            child: Obx(() => _buildStepContent()),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressIndicator() {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Obx(() {
        return Row(
          children: [
            // Step 1
            _buildStepIndicator(1),
            _buildStepLine(1),

            // Step 2
            _buildStepIndicator(2),
            _buildStepLine(2),

            // Step 3
            _buildStepIndicator(3),
          ],
        );
      }),
    );
  }

  Widget _buildStepIndicator(int step) {
    final isActive = controller.currentStep.value == step;
    final isCompleted = _isStepCompleted(step);
    final canAccess = controller.canAccessStep(step);

    return GestureDetector(
      onTap: canAccess ? () => controller.goToStep(step) : null,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isCompleted
              ? Colors.green
              : isActive
                  ? ngoma.primaryColor
                  : canAccess
                      ? Colors.grey[700]
                      : Colors.grey[800],
          border: Border.all(
            color: isActive ? ngoma.primaryColor : Colors.transparent,
            width: 2,
          ),
        ),
        child: Center(
          child: isCompleted
              ? Icon(Icons.check, color: Colors.white, size: 20)
              : Text(
                  step.toString(),
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildStepLine(int step) {
    if (step == 3) {
      return const SizedBox(); // Pas de ligne après le dernier step
    }

    return Expanded(
      child: Container(
        height: 2,
        color: _isStepCompleted(step) ? Colors.green : Colors.grey[700],
      ),
    );
  }

  bool _isStepCompleted(int step) {
    switch (step) {
      case 1:
        return controller.step1Completed.value;
      case 2:
        return controller.step2Completed.value;
      case 3:
        return controller.step3Completed.value;
      default:
        return false;
    }
  }

  Widget _buildStepContent() {
    print(
        '🖼️ Building step content for step: ${controller.currentStep.value}');
    switch (controller.currentStep.value) {
      case 1:
        return _buildStep1Content();
      case 2:
        return _buildStep2Content();
      case 3:
        return _buildStep3Content();
      default:
        print('❌ Unknown step: ${controller.currentStep.value}');
        return const SizedBox();
    }
  }

  Widget _buildStep1Content() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildStepHeader(1),
          const SizedBox(height: 32),

          // Illustration
          Container(
            height: 200,
            decoration: BoxDecoration(
              color: Colors.grey[850],
              borderRadius: BorderRadius.circular(16),
            ),
            child: Center(
              child: Icon(
                Icons.verified_user,
                size: 80,
                color: ngoma.primaryColor,
              ),
            ),
          ),

          const SizedBox(height: 32),

          // Instructions
          Text(
            'Documents requis pour la certification',
            style: TextStyle(
              color: ngoma.tertiaryColor,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 16),

          _buildInstructionItem(
              Icons.credit_card, 'Carte Nationale d\'Identité (recto/verso)'),
          _buildInstructionItem(Icons.book, 'Passeport (page d\'identité)'),
          _buildInstructionItem(
              Icons.receipt_long, 'Récépissé (document officiel)'),

          const Spacer(),

          // Bouton pour démarrer
          ElevatedButton(
            onPressed: controller.startStep1,
            style: ElevatedButton.styleFrom(
              backgroundColor: ngoma.primaryColor,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              'Importer mes documents',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          // Bouton de debug (temporaire)
          const SizedBox(height: 8),
          TextButton(
            onPressed: controller.forceNextStep,
            child: Text(
              'Debug: Forcer étape suivante',
              style: TextStyle(color: Colors.orange),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep2Content() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildStepHeader(2),
          const SizedBox(height: 32),

          // Illustration placeholder
          Container(
            height: 200,
            decoration: BoxDecoration(
              color: Colors.grey[850],
              borderRadius: BorderRadius.circular(16),
            ),
            child: Center(
              child: Image.asset(
                'assets/images/person.png',
                width: 120,
                height: 120,
                errorBuilder: (context, error, stackTrace) {
                  return Icon(
                    Icons.person,
                    size: 80,
                    color: ngoma.primaryColor,
                  );
                },
              ),
            ),
          ),

          const SizedBox(height: 32),

          // Instructions
          Text(
            'Photo de profil requise',
            style: TextStyle(
              color: ngoma.tertiaryColor,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 16),

          _buildInstructionItem(
              Icons.face, 'Prenez une photo claire de votre visage'),
          _buildInstructionItem(
              Icons.wb_sunny, 'Assurez-vous d\'avoir un bon éclairage'),
          _buildInstructionItem(
              Icons.center_focus_strong, 'Regardez directement la caméra'),
          _buildInstructionItem(Icons.no_flash, 'Évitez les reflets et ombres'),

          const Spacer(),

          // Bouton pour démarrer
          ElevatedButton(
            onPressed: controller.startStep2,
            style: ElevatedButton.styleFrom(
              backgroundColor: ngoma.primaryColor,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              'Prendre ma photo',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep3Content() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildStepHeader(3),
          const SizedBox(height: 32),

          // Illustration
          Container(
            height: 200,
            decoration: BoxDecoration(
              color: Colors.grey[850],
              borderRadius: BorderRadius.circular(16),
            ),
            child: Center(
              child: Icon(
                Icons.payment,
                size: 80,
                color: ngoma.primaryColor,
              ),
            ),
          ),

          const SizedBox(height: 32),

          // Récapitulatif
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.grey[850],
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Récapitulatif',
                  style: TextStyle(
                    color: ngoma.tertiaryColor,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Icon(Icons.check_circle, color: Colors.green, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Documents vérifiés',
                      style: TextStyle(color: ngoma.tertiaryColor),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.check_circle, color: Colors.green, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Photo de profil validée',
                      style: TextStyle(color: ngoma.tertiaryColor),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Package:',
                      style: TextStyle(
                        color: ngoma.tertiaryColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      controller.selectedPackage.name,
                      style: TextStyle(color: ngoma.primaryColor),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Prix:',
                      style: TextStyle(
                        color: ngoma.tertiaryColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '${controller.selectedPackage.price} FCFA',
                      style: TextStyle(
                        color: ngoma.primaryColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const Spacer(),

          // Bouton pour démarrer le paiement
          ElevatedButton(
            onPressed: controller.startStep3,
            style: ElevatedButton.styleFrom(
              backgroundColor: ngoma.primaryColor,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              'Procéder au paiement',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepHeader(int step) {
    return Column(
      children: [
        Text(
          'Étape $step/3',
          style: TextStyle(
            color: ngoma.primaryColor,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          controller.getStepTitle(step),
          style: TextStyle(
            color: ngoma.tertiaryColor,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          controller.getStepDescription(step),
          style: TextStyle(
            color: ngoma.tertiaryColor.withOpacity(0.7),
            fontSize: 16,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildInstructionItem(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: ngoma.primaryColor, size: 24),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: ngoma.tertiaryColor.withOpacity(0.8),
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
