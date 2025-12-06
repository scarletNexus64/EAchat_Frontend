import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:intl_phone_number_input/intl_phone_number_input.dart';
import 'package:eachat/app/routes/app_pages.dart';
import '../controllers/login_controller.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';

class LoginView extends GetView<LoginController> {
  const LoginView({super.key});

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
        // Logo simple
        Image.asset(
          'assets/images/logo.png',
          height: 60,
          width: 200,
        ),
        
        const SizedBox(height: 32),
        
        // Titre principal
        Text(
          'Bon retour !',
          style: AppThemeSystem.getTextStyle(
            context,
            FontSizeType.h1,
            fontWeight: FontWeight.bold,
            color: AppThemeSystem.getPrimaryTextColor(context),
          ),
        ),
        
        const SizedBox(height: 8),
        
        Text(
          'Connectez-vous pour continuer',
          style: AppThemeSystem.getTextStyle(
            context,
            FontSizeType.body1,
            color: AppThemeSystem.getSecondaryTextColor(context),
          ),
        ),
      ],
    );
  }

  Widget _buildLoginCard(BuildContext context) {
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
        child: Column(
          children: [
            // Champs de saisie
            _buildInputFields(context),
            
            const SizedBox(height: 32),
            
            // Bouton principal
            _buildLoginButton(context),
            
            const SizedBox(height: 24),
            
            // Séparateur
            _buildDivider(context),
            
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
        selectorTextStyle: context.body1.copyWith(
          color: context.primaryTextColor,
          fontWeight: FontWeight.w500,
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
        textStyle: context.body1.copyWith(
          color: context.primaryTextColor,
          fontWeight: FontWeight.w500,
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
      child: TextField(
        controller: controller,
        obscureText: obscureText,
        keyboardType: keyboardType,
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
              'Se connecter',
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

  Widget _buildDivider(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Divider(color: Colors.grey[300])),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: context.elementSpacing),
          child: Text(
            'ou',
            style: context.caption.copyWith(
              color: AppThemeSystem.getSecondaryTextColor(context),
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
          backgroundColor: context.surfaceColor,
          textColor: context.primaryTextColor,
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

  Widget _buildFooterLink(BuildContext context) {
    return Center(
      child: TextButton(
        onPressed: controller.goToRegister,
        child: RichText(
          text: TextSpan(
            text: "Pas encore de compte ? ",
            style: context.body2.copyWith(
              color: AppThemeSystem.getSecondaryTextColor(context),
            ),
            children: [
              TextSpan(
                text: "S'inscrire",
                style: context.body2.copyWith(
                  color: AppThemeSystem.primaryColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
