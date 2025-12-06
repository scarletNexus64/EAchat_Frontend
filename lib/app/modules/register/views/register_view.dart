import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:intl_phone_number_input/intl_phone_number_input.dart';
import '../controllers/register_controller.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';

class RegisterView extends GetView<RegisterController> {
  const RegisterView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppThemeSystem.getBackgroundColor(context),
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
                _buildRegisterCard(context),
                
                const SizedBox(height: 32),
                
                // Lien de connexion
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
        // Logo simple
        Image.asset(
          'assets/images/logo.png',
          height: 60,
          width: 200,
        ),
        
        const SizedBox(height: 32),
        
        // Titre principal
        Text(
          'Créer un compte',
          style: AppThemeSystem.getTextStyle(
            context,
            FontSizeType.h1,
            fontWeight: FontWeight.bold,
            color: AppThemeSystem.getPrimaryTextColor(context),
          ),
        ),
        
        const SizedBox(height: 8),
        
        Text(
          'Rejoignez notre communauté',
          style: AppThemeSystem.getTextStyle(
            context,
            FontSizeType.body1,
            color: AppThemeSystem.getSecondaryTextColor(context),
          ),
        ),
      ],
    );
  }

  Widget _buildRegisterCard(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppThemeSystem.getSurfaceColor(context),
        borderRadius: BorderRadius.circular(AppThemeSystem.getBorderRadius(context, BorderRadiusType.large)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Form(
          key: controller.formKey,
          child: Column(
            children: [
              // Boutons OAuth simplifiés
              _buildSocialButtons(context),
              
              const SizedBox(height: 24),
              
              // Séparateur
              _buildDivider(),
              
              const SizedBox(height: 24),
              
              // Champs de saisie
              _buildInputFields(context),
              
              const SizedBox(height: 32),
              
              // Bouton principal
              _buildRegisterButton(context),
              
              const SizedBox(height: 16),
              
              // Terms & Conditions
              _buildTermsSection(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInputFields(BuildContext context) {
    return Column(
      children: [
        // Champ téléphone
        _buildPhoneField(context),
        
        const SizedBox(height: 16),
        
        // Champ mot de passe
        Obx(() => _buildModernTextField(
          context,
          controller: controller.passwordController,
          label: 'Mot de passe',
          prefixIcon: Icons.lock_outline,
          isPassword: true,
          obscureText: !controller.isPasswordVisible.value,
          validator: controller.validatePassword,
          onChanged: controller.checkPasswordStrength,
          suffixIcon: IconButton(
            icon: Icon(
              controller.isPasswordVisible.value 
                ? Icons.visibility_off_outlined 
                : Icons.visibility_outlined,
              color: AppThemeSystem.getSecondaryTextColor(context),
            ),
            onPressed: controller.togglePasswordVisibility,
          ),
        )),
        
        const SizedBox(height: 16),
        
        // Champ confirmation mot de passe
        Obx(() => _buildModernTextField(
          context,
          controller: controller.confirmPasswordController,
          label: 'Confirmer le mot de passe',
          prefixIcon: Icons.lock_outline,
          isPassword: true,
          obscureText: !controller.isConfirmPasswordVisible.value,
          validator: controller.validateConfirmPassword,
          suffixIcon: IconButton(
            icon: Icon(
              controller.isConfirmPasswordVisible.value 
                ? Icons.visibility_off_outlined 
                : Icons.visibility_outlined,
              color: AppThemeSystem.getSecondaryTextColor(context),
            ),
            onPressed: controller.toggleConfirmPasswordVisibility,
          ),
        )),
        
        // Error message section
        Obx(() => controller.showError.value
          ? Container(
              margin: const EdgeInsets.only(top: 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.red.withValues(alpha: 0.5),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline,
                    color: Colors.red,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      controller.errorMessage.value,
                      style: TextStyle(
                        color: Colors.red,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            )
          : const SizedBox.shrink()),
      ],
    );
  }

  Widget _buildPhoneField(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark 
          ? AppThemeSystem.getSurfaceColor(context) 
          : Colors.grey[50],
        borderRadius: BorderRadius.circular(AppThemeSystem.getBorderRadius(context, BorderRadiusType.medium)),
        border: Border.all(
          color: Theme.of(context).brightness == Brightness.dark 
            ? Colors.grey.withValues(alpha: 0.2) 
            : Colors.grey[200]!,
        ),
      ),
      child: InternationalPhoneNumberInput(
        onInputChanged: controller.onPhoneNumberChanged,
        selectorConfig: const SelectorConfig(
          selectorType: PhoneInputSelectorType.BOTTOM_SHEET,
          setSelectorButtonAsPrefixIcon: true,
          leadingPadding: 15,
          useEmoji: true,
          trailingSpace: false,
        ),
        ignoreBlank: true,
        autoValidateMode: AutovalidateMode.disabled,
        selectorTextStyle: AppThemeSystem.getTextStyle(
          context,
          FontSizeType.body1,
          fontWeight: FontWeight.w500,
          color: AppThemeSystem.getPrimaryTextColor(context),
        ),
        initialValue: controller.selectedCountry.value,
        textFieldController: controller.phoneController,
        formatInput: true,
        keyboardType: TextInputType.phone,
        inputDecoration: InputDecoration(
          labelText: 'Numéro de téléphone',
          labelStyle: AppThemeSystem.getTextStyle(
            context,
            FontSizeType.caption,
            color: AppThemeSystem.getSecondaryTextColor(context),
          ),
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(
            horizontal: AppThemeSystem.getHorizontalPadding(context),
            vertical: AppThemeSystem.getElementSpacing(context),
          ),
        ),
        textStyle: AppThemeSystem.getTextStyle(
          context,
          FontSizeType.body1,
          fontWeight: FontWeight.w500,
          color: AppThemeSystem.getPrimaryTextColor(context),
        ),
      ),
    );
  }

  Widget _buildModernTextField(
    BuildContext context, {
    required TextEditingController controller,
    required String label,
    required IconData prefixIcon,
    bool isPassword = false,
    bool obscureText = false,
    Widget? suffixIcon,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
    void Function(String)? onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark 
          ? AppThemeSystem.getSurfaceColor(context) 
          : Colors.grey[50],
        borderRadius: BorderRadius.circular(AppThemeSystem.getBorderRadius(context, BorderRadiusType.medium)),
        border: Border.all(
          color: Theme.of(context).brightness == Brightness.dark 
            ? Colors.grey.withValues(alpha: 0.2) 
            : Colors.grey[200]!,
        ),
      ),
      child: TextFormField(
        controller: controller,
        obscureText: obscureText,
        keyboardType: keyboardType,
        validator: validator,
        onChanged: onChanged,
        style: AppThemeSystem.getTextStyle(
          context,
          FontSizeType.body1,
          fontWeight: FontWeight.w500,
          color: AppThemeSystem.getPrimaryTextColor(context),
        ),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: AppThemeSystem.getTextStyle(
            context,
            FontSizeType.caption,
            color: AppThemeSystem.getSecondaryTextColor(context),
          ),
          prefixIcon: Icon(
            prefixIcon,
            color: AppThemeSystem.getSecondaryTextColor(context),
            size: 20,
          ),
          suffixIcon: suffixIcon,
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(
            horizontal: AppThemeSystem.getHorizontalPadding(context),
            vertical: AppThemeSystem.getElementSpacing(context),
          ),
        ),
      ),
    );
  }

  Widget _buildRegisterButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: Obx(() => ElevatedButton(
        onPressed: controller.isLoading.value ? null : controller.handleRegister,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppThemeSystem.primaryColor,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppThemeSystem.getBorderRadius(context, BorderRadiusType.medium)),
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
              'Créer mon compte',
              style: AppThemeSystem.getTextStyle(
                context,
                FontSizeType.button,
                fontWeight: FontWeight.w500,
                color: Colors.white,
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
          context,
          label: 'Continuer avec Google',
          iconPath: 'assets/images/google_logo.png',
          backgroundColor: AppThemeSystem.getSurfaceColor(context),
          textColor: AppThemeSystem.getPrimaryTextColor(context),
          borderColor: Colors.grey[300]!,
          onPressed: controller.signInWithGoogle,
          isLoading: controller.isGoogleLoading,
        ),
        
        const SizedBox(height: 12),
        
        // Bouton Apple
        _buildSocialButton(
          context,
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

  Widget _buildSocialButton(
    BuildContext context, {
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
            borderRadius: BorderRadius.circular(AppThemeSystem.getBorderRadius(context, BorderRadiusType.medium)),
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
                  style: AppThemeSystem.getTextStyle(
                    context,
                    FontSizeType.body2,
                    fontWeight: FontWeight.w500,
                    color: textColor,
                  ),
                ),
              ],
            ),
      )),
    );
  }

  Widget _buildTermsSection(BuildContext context) {
    return Center(
      child: RichText(
        textAlign: TextAlign.center,
        text: TextSpan(
          text: "En créant un compte, vous acceptez nos ",
          style: AppThemeSystem.getTextStyle(
            context,
            FontSizeType.caption,
            color: AppThemeSystem.getSecondaryTextColor(context),
          ),
          children: [
            WidgetSpan(
              child: GestureDetector(
                onTap: controller.openTerms,
                child: Text(
                  'Conditions d\'utilisation',
                  style: AppThemeSystem.getTextStyle(
                    context,
                    FontSizeType.caption,
                    fontWeight: FontWeight.w500,
                    color: AppThemeSystem.primaryColor,
                  ).copyWith(
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFooterLink(BuildContext context) {
    return Center(
      child: TextButton(
        onPressed: controller.goToLogin,
        child: RichText(
          text: TextSpan(
            text: "Déjà un compte ? ",
            style: AppThemeSystem.getTextStyle(
              context,
              FontSizeType.body2,
              color: AppThemeSystem.getSecondaryTextColor(context),
            ),
            children: [
              TextSpan(
                text: "Se connecter",
                style: AppThemeSystem.getTextStyle(
                  context,
                  FontSizeType.body2,
                  fontWeight: FontWeight.w600,
                  color: AppThemeSystem.primaryColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

}
