// lib/app/views/payment/payment_list_view.dart
// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/modules/historytransactionsettings/controllers/historytransactionsettings_controller.dart';
import 'package:eachat/app/modules/historytransactionsettings/views/payment_detail_view.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';

class HistorytransactionsettingsView
    extends GetView<HistorytransactionsettingsController> {
  // ignore: use_super_parameters
  const HistorytransactionsettingsView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.backgroundColor,
      appBar: AppBar(
        backgroundColor: context.backgroundColor,
        elevation: 0,
        title: Text(
          context.tr('transaction_history_title'),
          style: context.h5.copyWith(color: context.primaryTextColor),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: context.primaryTextColor),
          onPressed: () => Get.back(),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh, color: context.primaryTextColor),
            onPressed: () => controller.refreshData(),
          ),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return Center(
            child: CircularProgressIndicator(
              valueColor:
                  AlwaysStoppedAnimation<Color>(AppThemeSystem.primaryColor),
            ),
          );
        }

        if (controller.errorMessage.value != null) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, size: 60, color: Colors.red),
                SizedBox(height: 16),
                Text(
                  controller.errorMessage.value!,
                  style: TextStyle(color: Colors.white),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 24),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppThemeSystem.primaryColor,
                    padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  ),
                  onPressed: () {
                    controller.refreshData();
                  },
                  child: Text(context.tr('retry')),
                ),
              ],
            ),
          );
        }

        if (controller.payments.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.payment, size: 60, color: Colors.grey),
                SizedBox(height: 16),
                Text(
                  context.tr('no_payments_found'),
                  style: TextStyle(color: Colors.white, fontSize: 18),
                ),
                SizedBox(height: 8),
                Text(
                  context.tr('try_modify_filters_payments'),
                  style: TextStyle(color: Colors.grey),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }

        return Column(
          children: [
            // Filtres actifs
            _buildActiveFilters(context),
            SizedBox(height: context.sectionSpacing),
            _buildHeader(context),
            SizedBox(height: context.sectionSpacing),
            // Liste des paiements
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async => controller.refreshData(),
                color: AppThemeSystem.primaryColor,
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: controller.payments.length,
                  itemBuilder: (context, index) {
                    final payment = controller.payments[index];
                    return _buildPaymentCard(context, payment);
                  },
                ),
              ),
            ),

            // Pagination (uniquement pour les administrateurs)
            if (controller.isAdmin.value) _buildPagination(context),
          ],
        );
      }),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppThemeSystem.primaryColor.withValues(alpha: 0.2),
            Colors.transparent,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: context.borderRadius(BorderRadiusType.large),
        border: Border.all(
          color: AppThemeSystem.primaryColor.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        children: [
          Icon(
            Icons.receipt_long,
            color: AppThemeSystem.primaryColor,
            size: 48,
          ),
          const SizedBox(height: 16),
          Text(
            context.tr('transaction_history_settings'),
            style: TextStyle(
              color: context.primaryTextColor,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            context.tr('manage_transaction_history'),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: context.primaryTextColor.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveFilters(BuildContext context) {
    return Obx(() {
      final hasFilters = controller.selectedStatus.value != null ||
          controller.dateFrom.value != null ||
          controller.dateTo.value != null;

      if (!hasFilters) return SizedBox.shrink();

      return Container(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        color: context.surfaceColor,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(context.tr('active_filters'),
                    style: TextStyle(color: Colors.white)),
                TextButton(
                  onPressed: controller.resetFilters,
                  child: Text(context.tr('reset'),
                      style: TextStyle(color: AppThemeSystem.primaryColor)),
                ),
              ],
            ),
            Wrap(
              spacing: 8,
              children: [
                if (controller.selectedStatus.value != null)
                  Chip(
                    backgroundColor: Colors.grey[800],
                    label: Text(
                      controller.statusOptions.firstWhere((option) =>
                          option['value'] ==
                          controller.selectedStatus.value)['label'] as String,
                      style: TextStyle(color: Colors.white),
                    ),
                    deleteIcon:
                        Icon(Icons.close, size: 16, color: Colors.white),
                    onDeleted: () => controller.updateStatusFilter(null),
                  ),
                if (controller.dateFrom.value != null)
                  Chip(
                    backgroundColor: Colors.grey[800],
                    label: Text(
                      context.tr('since_date').replaceAll(
                          '@date',
                          DateFormat('dd/MM/yyyy')
                              .format(controller.dateFrom.value!)),
                      style: TextStyle(color: Colors.white),
                    ),
                    deleteIcon:
                        Icon(Icons.close, size: 16, color: Colors.white),
                    onDeleted: () => controller.updateDateFilter(
                        null, controller.dateTo.value),
                  ),
                if (controller.dateTo.value != null)
                  Chip(
                    backgroundColor: Colors.grey[800],
                    label: Text(
                      context.tr('until_date').replaceAll(
                          '@date',
                          DateFormat('dd/MM/yyyy')
                              .format(controller.dateTo.value!)),
                      style: TextStyle(color: Colors.white),
                    ),
                    deleteIcon:
                        Icon(Icons.close, size: 16, color: Colors.white),
                    onDeleted: () => controller.updateDateFilter(
                        controller.dateFrom.value, null),
                  ),
              ],
            ),
          ],
        ),
      );
    });
  }

  Widget _buildPaymentCard(BuildContext context, dynamic payment) {
    Color statusColor;

    switch (payment.status) {
      case 'success':
        statusColor = Colors.green;
        break;
      case 'pending':
        statusColor = Colors.orange;
        break;
      case 'error':
        statusColor = Colors.red;
        break;
      case 'cancelled':
        statusColor = Colors.grey;
        break;
      default:
        statusColor = Colors.blue;
    }

    return Card(
      margin: EdgeInsets.only(bottom: 12),
      color: context.surfaceColor,
      shape: RoundedRectangleBorder(
          borderRadius: context.borderRadius(BorderRadiusType.medium)),
      child: InkWell(
        onTap: () => Get.to(() => PaymentDetailView(), arguments: payment),
        borderRadius: context.borderRadius(BorderRadiusType.medium),
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    payment.formattedAmount,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.2),
                      borderRadius:
                          context.borderRadius(BorderRadiusType.small),
                      border: Border.all(color: statusColor),
                    ),
                    child: Text(
                      payment.statusTranslated,
                      style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.phone_android, size: 16, color: Colors.grey),
                  SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      payment.mobileNumber,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 4),
              Row(
                children: [
                  Icon(Icons.calendar_today, size: 16, color: Colors.grey),
                  SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      payment.formattedDate,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 8),
              Text(
                payment.packageName,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
                overflow: TextOverflow.ellipsis,
              ),
              SizedBox(height: 4),
              if (payment.reference.isNotEmpty)
                Row(
                  children: [
                    Icon(Icons.receipt, size: 16, color: Colors.grey),
                    SizedBox(width: 4),
                    // Wrapper la référence avec Flexible pour éviter le débordement
                    Flexible(
                      child: Text(
                        '${context.tr('reference_prefix')} ${payment.reference}',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPagination(BuildContext context) {
    return Obx(() {
      // Afficher uniquement si c'est un admin (pagination côté serveur)
      // et s'il y a plusieurs pages
      if (controller.totalItems.value <= controller.pageSize.value) {
        return SizedBox.shrink();
      }

      // Calculer le nombre total de pages
      final totalPages =
          (controller.totalItems.value / controller.pageSize.value).ceil();

      return Container(
        padding: EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: context.surfaceColor,
          border: Border(top: BorderSide(color: Colors.grey[800]!)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              icon: Icon(Icons.chevron_left, color: Colors.white),
              onPressed: controller.hasPreviousPage.value
                  ? controller.previousPage
                  : null,
            ),
            Text(
              context
                  .tr('page_of')
                  .replaceAll('@current', '${controller.currentPage.value}')
                  .replaceAll('@total', '$totalPages'),
              style: TextStyle(color: Colors.white),
            ),
            IconButton(
              icon: Icon(Icons.chevron_right, color: Colors.white),
              onPressed:
                  controller.hasNextPage.value ? controller.nextPage : null,
            ),
          ],
        ),
      );
    });
  }
}
