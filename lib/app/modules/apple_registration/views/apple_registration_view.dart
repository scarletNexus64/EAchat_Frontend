import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:eachat/app/utils/theme/ngoma_theme.dart';
import '../controllers/apple_registration_controller.dart';

class AppleRegistrationView extends GetView<AppleRegistrationController> {
  const AppleRegistrationView({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: ngoma.darkColor,
      body: Stack(
        children: [
          // Background gradient
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  ngoma.darkColor,
                  Colors.black.withValues(alpha: 0.8),
                  ngoma.darkColor,
                ],
              ),
            ),
          ),

          // Main content
          SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: size.width * 0.05),
                child: Form(
                  key: controller.formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(height: size.height * 0.04),

                      // Header Apple
                      _buildAppleHeader(size),

                      SizedBox(height: size.height * 0.04),

                      // Username field
                      _buildUsernameField(),

                      SizedBox(height: size.height * 0.03),

                      // Bio field
                      _buildBioField(),

                      SizedBox(height: size.height * 0.03),

                      // Profile image selection
                      _buildProfileImageSection(size),

                      SizedBox(height: size.height * 0.03),

                      // Account type selection
                      _buildAccountTypeSection(),

                      SizedBox(height: size.height * 0.03),

                      // Location selection
                      _buildLocationSection(),

                      SizedBox(height: size.height * 0.03),

                      // Category selection
                      _buildCategorySection(),

                      SizedBox(height: size.height * 0.05),

                      // Submit button
                      _buildSubmitButton(size),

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

  Widget _buildAppleHeader(Size size) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.apple,
              color: ngoma.primaryColor,
              size: 32,
            ),
            const SizedBox(width: 12),
            Text(
              'Inscription Apple',
              style: TextStyle(
                fontSize: size.width * 0.07,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Obx(() => Text(
              'Finalisation pour ${controller.prefilledFirstname.value} ${controller.prefilledLastname.value}',
              style: TextStyle(
                fontSize: size.width * 0.04,
                color: Colors.grey[400],
              ),
            )),
        const SizedBox(height: 4),
        Obx(() => Text(
              'Téléphone: ${controller.phoneNumber.value}',
              style: TextStyle(
                fontSize: size.width * 0.035,
                color: Colors.grey[500],
              ),
            )),
      ],
    );
  }

  Widget _buildUsernameField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Nom d\'utilisateur',
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Obx(() => TextFormField(
              controller: controller.usernameController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Choisissez votre nom d\'utilisateur',
                hintStyle: TextStyle(color: Colors.grey[400]),
                filled: true,
                fillColor: Colors.grey[900],
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: ngoma.primaryColor),
                ),
                errorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Colors.red),
                ),
                prefixIcon: const Icon(Icons.person, color: Colors.grey),
                errorText: controller.hasUsernameError.value
                    ? controller.usernameErrorMessage.value
                    : null,
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Nom d\'utilisateur requis';
                }
                return null;
              },
            )),
      ],
    );
  }

  Widget _buildBioField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Biographie (optionnel)',
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller.bioController,
          style: const TextStyle(color: Colors.white),
          maxLines: 3,
          decoration: InputDecoration(
            hintText: 'Parlez-nous de vous...',
            hintStyle: TextStyle(color: Colors.grey[400]),
            filled: true,
            fillColor: Colors.grey[900],
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: ngoma.primaryColor),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProfileImageSection(Size size) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Photo de profil (optionnel)',
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: controller.selectProfileImage,
          child: Obx(() => Container(
                width: size.width * 0.3,
                height: size.width * 0.3,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.grey[900],
                  border: Border.all(color: ngoma.primaryColor, width: 2),
                  image: controller.selectedProfileImage.value != null
                      ? DecorationImage(
                          image:
                              FileImage(controller.selectedProfileImage.value!),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: controller.selectedProfileImage.value == null
                    ? Icon(
                        Icons.add_a_photo,
                        color: Colors.grey[400],
                        size: 40,
                      )
                    : null,
              )),
        ),
      ],
    );
  }

  Widget _buildAccountTypeSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Type de compte',
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        Obx(() => Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => controller.selectAccountType('Personnel'),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: controller.accountType.value == 'Personnel'
                            ? ngoma.primaryColor.withValues(alpha: 0.2)
                            : Colors.grey[900],
                        border: Border.all(
                          color: controller.accountType.value == 'Personnel'
                              ? ngoma.primaryColor
                              : Colors.grey[700]!,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.person,
                            color: controller.accountType.value == 'Personnel'
                                ? ngoma.primaryColor
                                : Colors.grey[400],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Personnel',
                            style: TextStyle(
                              color: controller.accountType.value == 'Personnel'
                                  ? Colors.white
                                  : Colors.grey[400],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: GestureDetector(
                    onTap: () => controller.selectAccountType('Entreprise'),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: controller.accountType.value == 'Entreprise'
                            ? ngoma.primaryColor.withValues(alpha: 0.2)
                            : Colors.grey[900],
                        border: Border.all(
                          color: controller.accountType.value == 'Entreprise'
                              ? ngoma.primaryColor
                              : Colors.grey[700]!,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.business,
                            color: controller.accountType.value == 'Entreprise'
                                ? ngoma.primaryColor
                                : Colors.grey[400],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Entreprise',
                            style: TextStyle(
                              color:
                                  controller.accountType.value == 'Entreprise'
                                      ? Colors.white
                                      : Colors.grey[400],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            )),
      ],
    );
  }

  Widget _buildLocationSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Localisation',
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: controller.openLocationSelection,
          child: Obx(() => Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey[900],
                  border: Border.all(
                    color: controller.hasLocationSelected.value
                        ? ngoma.primaryColor
                        : Colors.grey[700]!,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.location_on,
                      color: controller.hasLocationSelected.value
                          ? ngoma.primaryColor
                          : Colors.grey[400],
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        controller.hasLocationSelected.value
                            ? controller.selectedLocation.value.name
                            : 'Sélectionner votre localisation',
                        style: TextStyle(
                          color: controller.hasLocationSelected.value
                              ? Colors.white
                              : Colors.grey[400],
                        ),
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward_ios,
                      color: Colors.grey[400],
                      size: 16,
                    ),
                  ],
                ),
              )),
        ),
      ],
    );
  }

  Widget _buildCategorySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Catégorie d\'activité',
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        Obx(() => controller.categories.isEmpty
            ? const CircularProgressIndicator()
            : Wrap(
                spacing: 8,
                runSpacing: 8,
                children: controller.categories
                    .map((category) => GestureDetector(
                          onTap: () => controller.selectCategory(category),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: controller.selectedCategory.value?.id ==
                                      category.id
                                  ? ngoma.primaryColor.withValues(alpha: 0.2)
                                  : Colors.grey[900],
                              border: Border.all(
                                color: controller.selectedCategory.value?.id ==
                                        category.id
                                    ? ngoma.primaryColor
                                    : Colors.grey[700]!,
                              ),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              category.name,
                              style: TextStyle(
                                color: controller.selectedCategory.value?.id ==
                                        category.id
                                    ? Colors.white
                                    : Colors.grey[400],
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ))
                    .toList(),
              )),
      ],
    );
  }

  Widget _buildSubmitButton(Size size) {
    return Obx(() => Container(
          width: double.infinity,
          height: size.height * 0.068,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                ngoma.primaryColor,
                ngoma.primaryColor.withValues(alpha: 0.8),
              ],
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: ngoma.primaryColor.withValues(alpha: 0.3),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: MaterialButton(
            onPressed:
                (controller.isLoading.value || controller.isSubmitting.value)
                    ? null
                    : controller.completeAppleRegistration,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
            ),
            child: controller.isLoading.value || controller.isSubmitting.value
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.5,
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.apple,
                        color: Colors.white,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Finaliser l\'inscription Apple',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
          ),
        ));
  }
}
