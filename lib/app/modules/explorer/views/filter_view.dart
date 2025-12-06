import 'package:diacritic/diacritic.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/data/models/ngoma_productFilters.dart';
import 'package:eachat/app/modules/explorer/controllers/explorer_controller.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import 'package:eachat/app/utils/widgets/price_range_picker.dart';

class FilterBottomSheet extends StatefulWidget {
  final Function(ProductFilters) onApplyFilters;
  final ProductFilters initialFilters;
  final List<String> cities;

  const FilterBottomSheet({
    super.key,
    required this.onApplyFilters,
    required this.initialFilters,
    required this.cities,
  });

  @override
  State<FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends State<FilterBottomSheet> {
  late ProductFilters _filters;
  final ExplorerController _explorerController = Get.find<ExplorerController>();
  final TextEditingController _citySearchController = TextEditingController();
  late List<String> _selectedCities;
  List<String> _filteredCities = [];

  @override
  void initState() {
    super.initState();

    // Obtenir le prix maximum du système
    double maxPrice = _explorerController.getMaxPrice();

    // S'assurer que les valeurs de price range sont valides
    RangeValues safeRange = RangeValues(
      widget.initialFilters.priceRange.start.clamp(0.0, maxPrice),
      widget.initialFilters.priceRange.end.clamp(0.0, maxPrice),
    );

    // Si start > end, les échanger
    if (safeRange.start > safeRange.end) {
      safeRange = RangeValues(safeRange.end, safeRange.start);
    }

    _filters = ProductFilters(
      priceRange: safeRange,
      onlyCertified: widget.initialFilters.onlyCertified,
      onlyPremium: widget.initialFilters.onlyPremium,
      selectedCity: widget.initialFilters.selectedCity,
      selectedCities: widget.initialFilters.selectedCities.isNotEmpty
          ? List.from(widget.initialFilters.selectedCities)
          : (widget.initialFilters.selectedCity != null
              ? [widget.initialFilters.selectedCity!]
              : []),
    );

    // Initialiser la liste des villes sélectionnées
    _selectedCities = _filters.selectedCities.isNotEmpty
        ? List.from(_filters.selectedCities)
        : [];
    _filteredCities = _explorerController.allCities;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(context.horizontalPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildPriceRangeFilter(),
                  SizedBox(height: context.sectionSpacing),
                  _buildCertifiedFilter(),
                  SizedBox(height: context.sectionSpacing),
                  // _buildPremiumFilter(),
                  // SizedBox(height: context.sectionSpacing),
                  _buildCityFilter(),
                  SizedBox(height: context.sectionSpacing),
                  _buildActionButtons(),
                  SizedBox(
                      height: MediaQuery.of(context).padding.bottom +
                          context.elementSpacing),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: EdgeInsets.all(context.horizontalPadding),
      decoration: BoxDecoration(
        color: context.backgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          bottom: BorderSide(
            color: context.borderColor,
            width: 1,
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'filters'.tr(),
            style: context.textStyle(
              FontSizeType.h4,
              fontWeight: FontWeight.bold,
              color: context.primaryTextColor,
              shadows: [],
            ),
          ),
          IconButton(
            icon: Icon(Icons.close, color: context.secondaryTextColor),
            onPressed: () => Get.back(),
          ),
        ],
      ),
    );
  }

  Widget _buildPriceRangeFilter() {
    return PriceRangePicker(
      label: 'price_range'.tr(),
      minPrice: 0,
      maxPrice: _explorerController.getMaxPrice(),
      initialMinPrice: _filters.priceRange.start,
      initialMaxPrice: _filters.priceRange.end,
      onPriceRangeChanged: (minPrice, maxPrice) {
        setState(() {
          _filters.priceRange = RangeValues(minPrice, maxPrice);
        });
      },
    );
  }

  Widget _buildCertifiedFilter() {
    return Row(
      children: [
        Text(
          'certified_only'.tr(),
          style: context.textStyle(
            shadows: [],
            FontSizeType.body1,
            fontWeight: FontWeight.w600,
            color: context.primaryTextColor,
          ),
        ),
        const Spacer(),
        Switch(
          value: _filters.onlyCertified,
          activeThumbColor: AppThemeSystem.primaryColor,
          onChanged: (bool value) {
            setState(() {
              _filters.onlyCertified = value;
            });
          },
        ),
      ],
    );
  }

  // Widget _buildPremiumFilter() {
  //   return Row(
  //     children: [
  //       Row(
  //         children: [
  //           Text(
  //             'premium_only'.tr(),
  //             style: context.textStyle(
  //               shadows: [],
  //               FontSizeType.body1,
  //               fontWeight: FontWeight.w600,
  //               color: context.primaryTextColor,
  //             ),
  //           ),
  //           const SizedBox(width: 8),
  //           Icon(
  //             Icons.workspace_premium,
  //             color: Colors.amber,
  //             size: 18,
  //           ),
  //         ],
  //       ),
  //       const Spacer(),
  //       Switch(
  //         value: _filters.onlyPremium,
  //         activeThumbColor: Colors.amber,
  //         onChanged: (bool value) {
  //           setState(() {
  //             _filters.onlyPremium = value;
  //           });
  //         },
  //       ),
  //     ],
  //   );
  // }

  Widget _buildCityFilter() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'cities'.tr(),
          style: context.textStyle(
            FontSizeType.body1,
            fontWeight: FontWeight.w600,
            color: context.primaryTextColor,
            shadows: [],
          ),
        ),
        SizedBox(height: context.elementSpacing),

        // TextField de recherche avec suggestions
        Container(
          decoration: BoxDecoration(
            color: context.backgroundColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: context.borderColor),
          ),
          child: TextField(
            controller: _citySearchController,
            style: context.textStyle(
              FontSizeType.body1,
              color: context.primaryTextColor,
              shadows: [],
            ),
            decoration: InputDecoration(
              border: InputBorder.none,
              hintText: _selectedCities.isEmpty
                  ? 'search_select_cities'.tr()
                  : '${'cities'.tr()}: ${_selectedCities.join(", ")}',
              hintStyle: context.textStyle(
                FontSizeType.body1,
                color: _selectedCities.isEmpty
                    ? context.secondaryTextColor
                    : context.primaryTextColor.withValues(alpha: 0.7),
                shadows: [],
              ),
              prefixIcon: Icon(Icons.search, color: context.secondaryTextColor),
              contentPadding: EdgeInsets.all(context.elementSpacing),
            ),
            onChanged: (value) {
              setState(() {
                if (value.isEmpty) {
                  _filteredCities = _explorerController.allCities;
                } else {
                  final normalizedValue = removeDiacritics(value.toLowerCase());
                  _filteredCities = _explorerController.allCities
                      .where((city) => removeDiacritics(city.toLowerCase())
                          .contains(normalizedValue))
                      .toList();
                }
              });
            },
          ),
        ),

        // Liste des suggestions
        if (_citySearchController.text.isNotEmpty && _filteredCities.isNotEmpty)
          Container(
            margin: EdgeInsets.only(top: context.elementSpacing * 0.5),
            decoration: BoxDecoration(
              color: context.surfaceColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: context.borderColor),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            constraints: const BoxConstraints(maxHeight: 150),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: _filteredCities.take(5).length,
              itemBuilder: (context, index) {
                final city = _filteredCities[index];
                final isSelected = _selectedCities.contains(city);

                return ListTile(
                  title: Text(
                    city,
                    style: context.textStyle(
                      FontSizeType.body1,
                      color: isSelected
                          ? context.secondaryTextColor
                          : context.primaryTextColor,
                      shadows: [],
                    ),
                  ),
                  trailing: isSelected
                      ? Icon(Icons.check, color: AppThemeSystem.primaryColor)
                      : null,
                  onTap: isSelected
                      ? null
                      : () {
                          setState(() {
                            _selectedCities.add(city);
                            _citySearchController.clear();
                            _filteredCities = _explorerController.allCities;
                            _updateCityFilter();
                          });
                        },
                );
              },
            ),
          ),

        // Villes sélectionnées
        if (_selectedCities.isNotEmpty)
          Padding(
            padding: EdgeInsets.only(top: context.elementSpacing),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'selected_cities'.tr(),
                  style: context.textStyle(
                    FontSizeType.body2,
                    fontWeight: FontWeight.w500,
                    color: context.secondaryTextColor,
                    shadows: [],
                  ),
                ),
                SizedBox(height: context.elementSpacing * 0.5),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _selectedCities
                      .map((city) => Chip(
                            label: Text(
                              city,
                              style: context.textStyle(
                                FontSizeType.body2,
                                color: Colors.white,
                                shadows: [],
                              ),
                            ),
                            backgroundColor: AppThemeSystem.primaryColor,
                            deleteIcon: const Icon(Icons.close,
                                size: 16, color: Colors.white),
                            onDeleted: () {
                              setState(() {
                                _selectedCities.remove(city);
                                _updateCityFilter();
                              });
                            },
                          ))
                      .toList(),
                ),
              ],
            ),
          ),
      ],
    );
  }

  void _updateCityFilter() {
    setState(() {
      _filters.selectedCities = List.from(_selectedCities);
      _filters.selectedCity =
          _selectedCities.isNotEmpty ? _selectedCities.first : null;
    });
  }

  @override
  void dispose() {
    _citySearchController.dispose();
    super.dispose();
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: () {
              setState(() {
                // Réinitialiser avec des valeurs sûres
                double maxPrice = _explorerController.getMaxPrice();
                _filters = ProductFilters(
                  priceRange: RangeValues(0, maxPrice),
                  onlyCertified: false,
                  onlyPremium: false,
                  selectedCity: null,
                  selectedCities: [],
                );
                _selectedCities.clear();
                _citySearchController.clear();
                _filteredCities = _explorerController.allCities;
              });
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: context.primaryTextColor,
              side: BorderSide(color: context.borderColor),
              padding:
                  EdgeInsets.symmetric(vertical: context.buttonHeight * 0.3),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.restart_alt,
                  color: context.primaryTextColor,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Text('reset'.tr()),
              ],
            ),
          ),
        ),
        SizedBox(width: context.elementSpacing),
        Expanded(
          child: ElevatedButton(
            onPressed: () {
              widget.onApplyFilters(_filters);
              Get.back();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppThemeSystem.primaryColor,
              foregroundColor: Colors.white,
              padding:
                  EdgeInsets.symmetric(vertical: context.buttonHeight * 0.3),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 2,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('apply'.tr()),
                const SizedBox(width: 8),
                const Icon(
                  Icons.check,
                  color: Colors.white,
                  size: 18,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
