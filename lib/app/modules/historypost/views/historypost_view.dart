// ignore_for_file: deprecated_member_use

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/data/models/ngoma_product.dart';
import '../controllers/historypost_controller.dart';
import 'package:eachat/app/utils/theme/ngoma_theme.dart';

class HistorypostView extends GetView<HistorypostController> {
  const HistorypostView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ngoma.darkColor,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: ngoma.darkColor,
        elevation: 0,
        title: Text(
          context.tr('historypost_title'),
          style: TextStyle(
            color: ngoma.tertiaryColor,
            fontWeight: FontWeight.bold,
          ),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: ngoma.tertiaryColor),
          onPressed: () => Get.back(),
        ),
      ),
      body: Column(
        children: [
          _buildFilters(context),
          _buildProductList(context),
        ],
      ),
    );
  }

  Widget _buildFilters(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[850],
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(16),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _buildDatePicker(context, true),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildDatePicker(context, false),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: _buildCategoryDropdown(context),
              ),
              const SizedBox(width: 8),
              _buildFilterButton(context),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProductList(BuildContext context) {
    return Expanded(
      child: Obx(() {
        if (controller.isLoading.value) {
          return Center(
            child: CircularProgressIndicator(
              color: ngoma.primaryColor,
            ),
          );
        }

        return controller.filteredProducts.isEmpty
            ? _buildEmptyState(context)
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: controller.filteredProducts.length,
                itemBuilder: (context, index) => _buildProductCard(
                  context,
                  controller.filteredProducts[index],
                ),
              );
      }),
    );
  }

  Widget _buildDatePicker(BuildContext context, bool isDateFrom) {
    return GestureDetector(
      onTap: () {
        controller.selectDate(isDateFrom);
        if (kDebugMode) {
          print(
              "📅 Nouvelle date sélectionnée : ${isDateFrom ? controller.dateFrom.value : controller.dateTo.value}");
        }
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.grey[900],
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: ngoma.primaryColor.withValues(alpha: 0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isDateFrom
                  ? context.tr('historypost_date_from')
                  : context.tr('historypost_date_to'),
              style: TextStyle(
                color: ngoma.tertiaryColor.withValues(alpha: 0.7),
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Obx(() {
                  final date = isDateFrom
                      ? controller.dateFrom.value
                      : controller.dateTo.value;
                  return Text(
                    date != null
                        ? DateFormat('dd/MM/yyyy').format(date)
                        : context.tr('historypost_choose_date'),
                    style: TextStyle(
                      color: ngoma.tertiaryColor,
                    ),
                  );
                }),
                Icon(
                  Icons.calendar_today,
                  color: ngoma.primaryColor,
                  size: 20,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryDropdown(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: ngoma.primaryColor.withValues(alpha: 0.3)),
      ),
      child: Obx(() => DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: controller.selectedCategory.value,
              items: controller.categories.map((category) {
                return DropdownMenuItem(
                  value: category,
                  child: Text(
                    category,
                    style: TextStyle(
                      color: ngoma.tertiaryColor,
                    ),
                  ),
                );
              }).toList(),
              onChanged: controller.setCategory,
              dropdownColor: Colors.grey[900],
              icon: Icon(Icons.arrow_drop_down, color: ngoma.primaryColor),
              isExpanded: true,
            ),
          )),
    );
  }

  Widget _buildFilterButton(BuildContext context) {
    return ElevatedButton(
      onPressed: controller.filterProducts,
      style: ElevatedButton.styleFrom(
        backgroundColor: ngoma.primaryColor,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.filter_list, color: Colors.white, size: 20),
          const SizedBox(width: 8),
          Text(
            context.tr('historypost_filter'),
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductCard(BuildContext context, Product product) {
    return GestureDetector(
      onTap: () => controller.navigateToEditProduct(product),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: Colors.grey[850],
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: Colors.grey[900],
                  borderRadius: BorderRadius.circular(8),
                  image: product.images.isNotEmpty
                      ? DecorationImage(
                          image: NetworkImage(product.images[0].imageUrl),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: product.images.isEmpty
                    ? Icon(Icons.image, size: 40, color: ngoma.primaryColor)
                    : null,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: TextStyle(
                        color: ngoma.tertiaryColor,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      product.description ?? '',
                      style: TextStyle(
                        color: ngoma.tertiaryColor.withValues(alpha: 0.7),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: ngoma.primaryColor.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            product.category.displayName,
                            style: TextStyle(
                              color: ngoma.primaryColor,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${product.price} FCFA',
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
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.inventory_2_outlined,
            size: 64,
            color: ngoma.tertiaryColor.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 16),
          Text(
            context.tr('historypost_no_products'),
            style: TextStyle(
              color: ngoma.tertiaryColor,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            context.tr('historypost_try_filters'),
            style: TextStyle(
              color: ngoma.tertiaryColor.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }
}
