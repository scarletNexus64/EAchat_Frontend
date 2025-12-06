import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:intl_phone_number_input/intl_phone_number_input.dart';
import 'package:easy_localization/easy_localization.dart';
import '../controllers/apple_phone_verification_controller.dart';
import 'package:eachat/app/utils/theme/ngoma_theme.dart';

class ApplePhoneVerificationView
    extends GetView<ApplePhoneVerificationController> {
  const ApplePhoneVerificationView({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: ngoma.darkColor,
      body: Stack(
        children: [
          // Fond avec dégradé
          _buildBackground(size),

          // Contenu principal
          SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: size.width * 0.05),
                child: Form(
                  key: controller.formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      SizedBox(height: size.height * 0.03),

                      // Bouton de retour et titre
                      _buildHeader(context, size),

                      SizedBox(height: size.height * 0.04),

                      // Logo Apple
                      _buildAppleLogo(size),

                      SizedBox(height: size.height * 0.04),

                      // Section explication
                      _buildExplanationSection(context, size),

                      SizedBox(height: size.height * 0.05),

                      // Section saisie du numéro
                      _buildPhoneInputSection(context, size),

                      // Message d'erreur
                      Obx(() => controller.showError.value
                          ? _buildErrorMessage(context, size)
                          : const SizedBox.shrink()),

                      SizedBox(height: size.height * 0.04),

                      // Bouton continuer
                      _buildContinueButton(context, size),

                      SizedBox(height: size.height * 0.03),

                      // Note de sécurité
                      _buildSecurityNote(context, size),

                      SizedBox(height: size.height * 0.03),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackground(Size size) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            ngoma.darkColor,
            Colors.black.withValues(alpha: 0.8),
            ngoma.darkColor,
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, Size size) {
    return Row(
      children: [
        // Bouton de retour
        Container(
          decoration: BoxDecoration(
            color: Colors.grey[900]?.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: ngoma.primaryColor.withValues(alpha: 0.2),
              width: 1,
            ),
          ),
          child: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: controller.goBack,
            padding: const EdgeInsets.all(12),
          ),
        ),

        const SizedBox(width: 16),

        // Titre
        Expanded(
          child: Text(
            'Apple Sign-In',
            style: TextStyle(
              fontSize: size.width * 0.06,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAppleLogo(Size size) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 15,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Image.asset(
        'assets/images/apple.png',
        height: 60,
        width: 60,
      ),
    );
  }

  Widget _buildExplanationSection(BuildContext context, Size size) {
    return Obx(() {
      final isLogin = controller.flowType.value == 'login';

      return Column(
        children: [
          Text(
            isLogin
                ? 'Confirmer votre numéro'
                : 'Associer un numéro de téléphone',
            style: TextStyle(
              fontSize: size.width * 0.065,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: size.height * 0.02),
          Text(
            isLogin
                ? 'Pour sécuriser votre connexion Apple, veuillez confirmer votre numéro de téléphone.'
                : 'Pour finaliser votre inscription avec Apple, nous avons besoin de votre numéro de téléphone pour la sécurité de votre compte.',
            style: TextStyle(
              fontSize: size.width * 0.04,
              color: Colors.grey[400],
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      );
    });
  }

  Widget _buildPhoneInputSection(BuildContext context, Size size) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[900]?.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: ngoma.primaryColor.withValues(alpha: 0.2),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            spreadRadius: 0,
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Theme(
        data: _phoneSelectorTheme(context),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: InternationalPhoneNumberInput(
            key: const Key('apple_phone_input'),
            onInputChanged: controller.onPhoneNumberChanged,
            selectorConfig: const SelectorConfig(
              selectorType: PhoneInputSelectorType.BOTTOM_SHEET,
              setSelectorButtonAsPrefixIcon: true,
              leadingPadding: 15,
              useEmoji: true,
              trailingSpace: false,
            ),
            searchBoxDecoration: InputDecoration(
              filled: true,
              fillColor: Colors.grey[800],
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide.none,
              ),
              hintText: 'auth.search_country'.tr(),
              hintStyle: const TextStyle(color: ngoma.tertiaryColor),
              prefixIcon: const Icon(Icons.search, color: ngoma.tertiaryColor),
            ),
            ignoreBlank: true,
            autoValidateMode: AutovalidateMode.disabled,
            selectorTextStyle: const TextStyle(
              color: ngoma.tertiaryColor,
              fontSize: 16,
            ),
            initialValue: controller.selectedCountry.value,
            textFieldController: controller.phoneController,
            formatInput: true,
            keyboardType: TextInputType.phone,
            validator: controller.validatePhoneNumber,
            inputDecoration: InputDecoration(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 18,
              ),
              border: InputBorder.none,
              hintText: 'auth.phone_number'.tr(),
              hintStyle: TextStyle(
                color: Colors.grey[600],
                fontSize: 16,
                letterSpacing: 0.5,
              ),
              prefixIcon:
                  const Icon(Icons.phone_outlined, color: ngoma.tertiaryColor),
              filled: true,
              fillColor: Colors.transparent,
            ),
            textStyle: const TextStyle(
              color: ngoma.tertiaryColor,
              fontSize: 16,
              letterSpacing: 0.5,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorMessage(BuildContext context, Size size) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 16),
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
              style: const TextStyle(
                color: Colors.red,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContinueButton(BuildContext context, Size size) {
    return SizedBox(
      width: double.infinity,
      child: Obx(
        () => ElevatedButton(
          onPressed: controller.isLoading.value ? null : controller.sendOtp,
          style: ElevatedButton.styleFrom(
            backgroundColor: ngoma.primaryColor,
            minimumSize: Size(double.infinity, size.height * 0.065),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            shadowColor: ngoma.primaryColor,
            elevation: controller.isLoading.value ? 0 : 8,
          ),
          child: controller.isLoading.value
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2.5,
                    backgroundColor: Colors.white12,
                  ),
                )
              : Text(
                  'Continuer',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    letterSpacing: 0.8,
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildSecurityNote(BuildContext context, Size size) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.blue.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.security,
            color: Colors.blue[300],
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Votre numéro de téléphone sera utilisé pour sécuriser votre compte et vous envoyer un code de vérification.',
              style: TextStyle(
                color: Colors.blue[300],
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  ThemeData _phoneSelectorTheme(BuildContext context) {
    return Theme.of(context).copyWith(
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: Colors.grey[850]?.withValues(alpha: 0.95),
        modalBackgroundColor: Colors.grey[850]?.withValues(alpha: 0.95),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
        ),
      ),
      textTheme: Theme.of(context).textTheme.apply(
            bodyColor: Colors.white,
            displayColor: Colors.white,
          ),
      listTileTheme: ListTileThemeData(
        textColor: Colors.white,
        iconColor: Colors.white70,
      ),
      dividerTheme: DividerThemeData(
        color: Colors.grey[700],
        thickness: 0.5,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: ngoma.primaryColor.withValues(alpha: 0.2),
        labelStyle: TextStyle(color: Colors.white),
      ),
    );
  }
}
