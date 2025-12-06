import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:eachat/app/routes/app_pages.dart';
import '../controllers/login_controller.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';

class ModernLoginView extends GetView<LoginController> {
  const ModernLoginView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 60),
                
                // Header avec logo compact
                _buildHeader(context),
                
                const SizedBox(height: 40),
                
                // Card principal avec fond blanc
                _buildLoginCard(context),
                
                const SizedBox(height: 32),
                
                // Lien d'inscription
                _buildFooterLink(context),
                
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Logo compact en coin
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: AppThemeSystem.primaryColor,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: AppThemeSystem.primaryColor.withOpacity(0.3),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Center(
            child: Text(
              'EA',
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        
        const SizedBox(height: 32),
        
        // Titre principal
        Text(
          'Bon retour !',
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.bold,
            color: Colors.grey[900],
            height: 1.2,
          ),
        ),
        
        const SizedBox(height: 8),
        
        Text(
          'Connectez-vous pour continuer',
          style: TextStyle(
            fontSize: 16,
            color: Colors.grey[600],
            fontWeight: FontWeight.w400,
          ),
        ),
      ],
    );
  }

  Widget _buildLoginCard(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            // Champs de saisie
            _buildInputFields(context),
            
            const SizedBox(height: 32),
            
            // Bouton principal
            _buildLoginButton(context),
            
            const SizedBox(height: 24),
            
            // Séparateur
            _buildDivider(),
            
            const SizedBox(height: 24),
            
            // Boutons OAuth simplifiés
            _buildSocialButtons(context),
          ],
        ),
      ),
    );
  }

  Widget _buildInputFields(BuildContext context) {
    return Column(
      children: [
        // Champ téléphone
        _buildModernTextField(
          controller: controller.phoneController,
          label: 'Numéro de téléphone',
          prefixIcon: Icons.phone_outlined,
          keyboardType: TextInputType.phone,
        ),
        
        const SizedBox(height: 16),
        
        // Champ mot de passe
        Obx(() => _buildModernTextField(
          controller: controller.passwordController,
          label: 'Mot de passe',
          prefixIcon: Icons.lock_outline,
          isPassword: true,
          obscureText: !controller.isPasswordVisible.value,
          suffixIcon: IconButton(
            icon: Icon(
              controller.isPasswordVisible.value 
                ? Icons.visibility_off_outlined 
                : Icons.visibility_outlined,
              color: Colors.grey[600],
            ),
            onPressed: controller.togglePasswordVisibility,
          ),
        )),
        
        const SizedBox(height: 12),
        
        // Lien mot de passe oublié
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () => Get.toNamed(Routes.PASSWORD_RESET),
            child: Text(
              'Mot de passe oublié ?',
              style: TextStyle(
                color: AppThemeSystem.primaryColor,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildModernTextField({
    required TextEditingController controller,
    required String label,
    required IconData prefixIcon,
    bool isPassword = false,
    bool obscureText = false,
    Widget? suffixIcon,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: TextField(
        controller: controller,
        obscureText: obscureText,
        keyboardType: keyboardType,
        style: TextStyle(
          fontSize: 16,
          color: Colors.grey[900],
          fontWeight: FontWeight.w500,
        ),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(
            color: Colors.grey[600],
            fontSize: 14,
            fontWeight: FontWeight.w400,
          ),
          prefixIcon: Icon(
            prefixIcon,
            color: Colors.grey[600],
            size: 20,
          ),
          suffixIcon: suffixIcon,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 20,
          ),
        ),
      ),
    );
  }

  Widget _buildLoginButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: Obx(() => ElevatedButton(
        onPressed: controller.isLoading.value ? null : controller.handleLogin,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppThemeSystem.primaryColor,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          disabledBackgroundColor: Colors.grey[300],
        ),
        child: controller.isLoading.value
          ? const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2,
              ),
            )
          : Text(
              'Se connecter',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
      )),
    );
  }

  Widget _buildDivider() {
    return Row(
      children: [
        Expanded(child: Divider(color: Colors.grey[300])),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            'ou',
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Expanded(child: Divider(color: Colors.grey[300])),
      ],
    );
  }

  Widget _buildSocialButtons(BuildContext context) {
    return Column(
      children: [
        // Bouton Google
        _buildSocialButton(
          label: 'Continuer avec Google',
          iconPath: 'assets/images/google_logo.png',
          backgroundColor: Colors.white,
          textColor: Colors.grey[900]!,
          borderColor: Colors.grey[300]!,
          onPressed: controller.signInWithGoogle,
          isLoading: controller.isGoogleLoading,
        ),
        
        const SizedBox(height: 12),
        
        // Bouton Apple
        _buildSocialButton(
          label: 'Continuer avec Apple',
          iconPath: 'assets/images/apple.png',
          backgroundColor: Colors.black,
          textColor: Colors.white,
          onPressed: controller.signInWithApple,
          isLoading: controller.isAppleLoading,
        ),
      ],
    );
  }

  Widget _buildSocialButton({
    required String label,
    required String iconPath,
    required Color backgroundColor,
    required Color textColor,
    Color? borderColor,
    required VoidCallback onPressed,
    required RxBool isLoading,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: Obx(() => OutlinedButton(
        onPressed: isLoading.value ? null : onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: backgroundColor,
          foregroundColor: textColor,
          side: BorderSide(
            color: borderColor ?? Colors.transparent,
            width: 1,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 0,
        ),
        child: isLoading.value
          ? SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                color: textColor,
                strokeWidth: 2,
              ),
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset(iconPath, width: 20, height: 20),
                const SizedBox(width: 12),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: textColor,
                  ),
                ),
              ],
            ),
      )),
    );
  }

  Widget _buildFooterLink(BuildContext context) {
    return Center(
      child: TextButton(
        onPressed: controller.goToRegister,
        child: RichText(
          text: TextSpan(
            text: "Pas encore de compte ? ",
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 14,
            ),
            children: [
              TextSpan(
                text: "S'inscrire",
                style: TextStyle(
                  color: AppThemeSystem.primaryColor,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}