import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/utils/theme/ngoma_theme.dart';
import '../controllers/paymentmodesettings_controller.dart';

class PaymentmodesettingsView extends GetView<PaymentmodesettingsController> {
  const PaymentmodesettingsView({super.key});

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
          'payment_settings.payment_mode_settings'.tr(),
          style: TextStyle(
            color: ngoma.tertiaryColor,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: 20),
            _buildSavedPaymentMethods(),
            const SizedBox(height: 20),
            _buildAddPaymentSection(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            ngoma.primaryColor.withValues(alpha: 0.2),
            Colors.transparent,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: ngoma.primaryColor.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        children: [
          Icon(
            Icons.payment,
            color: ngoma.primaryColor,
            size: 48,
          ),
          const SizedBox(height: 16),
          Text(
            'payment_settings.manage_payment_methods'.tr(),
            style: TextStyle(
              color: ngoma.tertiaryColor,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Ajoutez, modifiez ou supprimez vos moyens de paiement en toute sécurité',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: ngoma.tertiaryColor.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSavedPaymentMethods() {
    return Obx(() {
      if (controller.savedPaymentMethods.isEmpty) {
        return Center(
          child: Column(
            children: [
              Icon(
                Icons.credit_card_off,
                size: 48,
                color: ngoma.tertiaryColor.withValues(alpha: 0.3),
              ),
              const SizedBox(height: 8),
              Text(
                'Aucun moyen de paiement enregistré',
                style: TextStyle(
                  color: ngoma.tertiaryColor.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Moyens de paiement enregistrés',
              style: TextStyle(
                color: ngoma.tertiaryColor,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 12),
          ...controller.savedPaymentMethods
              .map((method) => _buildPaymentMethodCard(method)),
        ],
      );
    });
  }

  Widget _buildPaymentMethodCard(PaymentMethod method) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      decoration: BoxDecoration(
        color: Colors.grey[850],
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Stack(
        children: [
          if (method.isDefault)
            Positioned(
              top: 12,
              right: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: ngoma.primaryColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.check_circle,
                      color: ngoma.primaryColor,
                      size: 14,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'payment_settings.set_as_default'.tr(),
                      style: TextStyle(
                        color: ngoma.primaryColor,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ListTile(
            contentPadding: const EdgeInsets.all(16),
            leading: CircleAvatar(
              radius: 24,
              backgroundColor: Colors.white,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Image.asset(
                  method.iconPath,
                  width: 32,
                  height: 32,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            title: Text(
              method.typeLabel,
              style: TextStyle(
                color: ngoma.tertiaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text(
                  method.number,
                  style: TextStyle(
                    color: ngoma.tertiaryColor.withValues(alpha: 0.7),
                  ),
                ),
                if (method.expiryDate != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Expire le ${method.expiryDate}',
                    style: TextStyle(
                      color: ngoma.tertiaryColor.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ],
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!method.isDefault)
                  IconButton(
                    icon: Icon(
                      Icons.check_circle_outline,
                      color: ngoma.tertiaryColor.withValues(alpha: 0.7),
                    ),
                    onPressed: () =>
                        controller.setDefaultPaymentMethod(method.id),
                  ),
                IconButton(
                  icon: const Icon(
                    Icons.delete_outline,
                    color: Colors.red,
                  ),
                  onPressed: () => controller.removePaymentMethod(method.id),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddPaymentSection() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[850],
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'payment_settings.add_payment_method'.tr(),
            style: TextStyle(
              color: ngoma.tertiaryColor,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          _buildPaymentOption(
            'payment_settings.mobile_money'.tr(),
            [PaymentType.mobileMoneyOrange, PaymentType.mobileMoneyMtn],
          ),
          const SizedBox(height: 12),
          _buildPaymentOption(
            'payment_settings.bank_card'.tr(),
            [PaymentType.visa, PaymentType.mastercard],
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentOption(String title, List<PaymentType> types) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: ngoma.tertiaryColor.withValues(alpha: 0.7),
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: types
              .map(
                (type) => Expanded(
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    child: InkWell(
                      onTap: () => controller.addPaymentMethod(type),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 16,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.grey[900],
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: ngoma.primaryColor.withValues(alpha: 0.2),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CircleAvatar(
                              radius: 20,
                              backgroundColor: Colors.white,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(20),
                                child: Image.asset(
                                  PaymentMethod(
                                    id: '',
                                    type: type,
                                    number: '',
                                    isDefault: false,
                                  ).iconPath,
                                  width: 28,
                                  height: 28,
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(
                              Icons.add,
                              color: ngoma.primaryColor,
                              size: 20,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              )
              .toList(),
        ),
      ],
    );
  }
}
