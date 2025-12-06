import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import 'package:easy_localization/easy_localization.dart';

// Formatter personnalisé pour les prix
class PriceInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    // Supprimer tous les caractères non numériques
    String digitsOnly = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');

    // Limiter à 10 chiffres maximum
    if (digitsOnly.length > 10) {
      digitsOnly = digitsOnly.substring(0, 10);
    }

    // Formater avec des espaces pour la lisibilité
    String formatted = '';
    for (int i = 0; i < digitsOnly.length; i++) {
      if (i > 0 && (digitsOnly.length - i) % 3 == 0) {
        formatted += ' ';
      }
      formatted += digitsOnly[i];
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class PriceRangePicker extends StatefulWidget {
  final Function(double, double) onPriceRangeChanged;
  final double minPrice;
  final double maxPrice;
  final double? initialMinPrice;
  final double? initialMaxPrice;
  final String label;
  final String currency;

  const PriceRangePicker({
    super.key,
    required this.onPriceRangeChanged,
    required this.minPrice,
    required this.maxPrice,
    this.initialMinPrice,
    this.initialMaxPrice,
    required this.label,
    this.currency = 'FCFA',
  });

  @override
  State<PriceRangePicker> createState() => _PriceRangePickerState();
}

class _PriceRangePickerState extends State<PriceRangePicker> {
  late TextEditingController _minController;
  late TextEditingController _maxController;
  late double _currentMinPrice;
  late double _currentMaxPrice;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _currentMinPrice = widget.initialMinPrice ?? widget.minPrice;
    _currentMaxPrice = widget.initialMaxPrice ?? widget.maxPrice;

    _minController = TextEditingController(
      text: _formatPrice(_currentMinPrice),
    );
    _maxController = TextEditingController(
      text: _formatPrice(_currentMaxPrice),
    );
  }

  @override
  void dispose() {
    _minController.dispose();
    _maxController.dispose();
    super.dispose();
  }

  String _formatPrice(double price) {
    return NumberFormat('#,###', 'fr_FR')
        .format(price.round())
        .replaceAll(',', ' ');
  }

  void _showPricePicker(BuildContext context) {
    final deviceType = context.deviceType;
    final isSmallDevice = deviceType == DeviceType.mobile;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height:
            MediaQuery.of(context).size.height * (isSmallDevice ? 0.6 : 0.5),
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
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              // Handle indicator
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: context.borderColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // Header
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: context.horizontalPadding,
                  vertical: 12,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'price_range'.tr(),
                      style: context.textStyle(
                        FontSizeType.h5,
                        fontWeight: FontWeight.bold,
                        color: context.primaryTextColor,
                        shadows: [],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(
                        Icons.close,
                        color: context.secondaryTextColor,
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: Padding(
                  padding: EdgeInsets.all(context.horizontalPadding),
                  child: Column(
                    children: [
                      // Prix minimum
                      _buildPriceInput(
                        controller: _minController,
                        label: 'min_price'.tr(),
                        hintText: _formatPrice(widget.minPrice),
                        onChanged: (value) {
                          if (value.isNotEmpty) {
                            final price = _parsePrice(value);
                            if (price != null) {
                              _currentMinPrice = price;
                            }
                          }
                        },
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'field_required'.tr();
                          }
                          final price = _parsePrice(value);
                          if (price == null) return 'invalid_price'.tr();
                          if (price < widget.minPrice) {
                            return 'price_too_low'.tr();
                          }
                          if (price > _currentMaxPrice) {
                            return 'min_greater_than_max'.tr();
                          }
                          return null;
                        },
                      ),

                      SizedBox(height: context.elementSpacing),

                      // Prix maximum
                      _buildPriceInput(
                        controller: _maxController,
                        label: 'max_price'.tr(),
                        hintText: _formatPrice(widget.maxPrice),
                        onChanged: (value) {
                          if (value.isNotEmpty) {
                            final price = _parsePrice(value);
                            if (price != null) {
                              _currentMaxPrice = price;
                            }
                          }
                        },
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'field_required'.tr();
                          }
                          final price = _parsePrice(value);
                          if (price == null) return 'invalid_price'.tr();
                          if (price > widget.maxPrice) {
                            return 'price_too_high'.tr();
                          }
                          if (price < _currentMinPrice) {
                            return 'max_less_than_min'.tr();
                          }
                          return null;
                        },
                      ),

                      SizedBox(height: context.elementSpacing * 2),

                      // Range display
                      Container(
                        padding: EdgeInsets.all(context.elementSpacing),
                        decoration: BoxDecoration(
                          color: AppThemeSystem.primaryColor
                              .withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppThemeSystem.primaryColor
                                .withValues(alpha: 0.3),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.info_outline,
                              color: AppThemeSystem.primaryColor,
                              size: 16,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${'range'.tr()}: ${_formatPrice(_currentMinPrice)} - ${_formatPrice(_currentMaxPrice)} ${widget.currency}',
                              style: context.textStyle(
                                FontSizeType.body2,
                                color: AppThemeSystem.primaryColor,
                                fontWeight: FontWeight.w500,
                                shadows: [],
                              ),
                            ),
                          ],
                        ),
                      ),

                      const Spacer(),

                      // Action buttons
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                setState(() {
                                  _currentMinPrice = widget.minPrice;
                                  _currentMaxPrice = widget.maxPrice;
                                  _minController.text =
                                      _formatPrice(_currentMinPrice);
                                  _maxController.text =
                                      _formatPrice(_currentMaxPrice);
                                });
                              },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: context.primaryTextColor,
                                side: BorderSide(color: context.borderColor),
                                padding: EdgeInsets.symmetric(
                                    vertical: context.buttonHeight * 0.3),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Text('reset'.tr()),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: ElevatedButton(
                              onPressed: () {
                                if (_formKey.currentState!.validate()) {
                                  widget.onPriceRangeChanged(
                                      _currentMinPrice, _currentMaxPrice);
                                  Navigator.pop(context);
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppThemeSystem.primaryColor,
                                foregroundColor: Colors.white,
                                padding: EdgeInsets.symmetric(
                                    vertical: context.buttonHeight * 0.3),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Text('apply'.tr()),
                            ),
                          ),
                        ],
                      ),

                      SizedBox(height: MediaQuery.of(context).padding.bottom),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPriceInput({
    required TextEditingController controller,
    required String label,
    required String hintText,
    required Function(String) onChanged,
    required String? Function(String?) validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: context.textStyle(
            FontSizeType.body2,
            color: context.secondaryTextColor,
            fontWeight: FontWeight.w500,
            shadows: [],
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: TextInputType.number,
          inputFormatters: [
            PriceInputFormatter(),
          ],
          style: context.textStyle(
            FontSizeType.body1,
            color: context.primaryTextColor,
            shadows: [],
          ),
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: context.textStyle(
              FontSizeType.body1,
              color: context.secondaryTextColor,
              shadows: [],
            ),
            suffixText: widget.currency,
            suffixStyle: context.textStyle(
              FontSizeType.body2,
              color: AppThemeSystem.primaryColor,
              fontWeight: FontWeight.w500,
              shadows: [],
            ),
            prefixIcon: Icon(
              Icons.payments_outlined,
              color: context.secondaryTextColor,
            ),
            filled: true,
            fillColor: context.backgroundColor,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: context.borderColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: context.borderColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide:
                  BorderSide(color: AppThemeSystem.primaryColor, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red),
            ),
          ),
          onChanged: onChanged,
          validator: validator,
        ),
      ],
    );
  }

  double? _parsePrice(String value) {
    try {
      // Remove all non-digit characters and parse
      final cleanValue = value.replaceAll(RegExp(r'[^0-9]'), '');
      if (cleanValue.isEmpty) return null;
      return double.parse(cleanValue);
    } catch (e) {
      return null;
    }
  }

  String _getPriceDisplayText() {
    return '${_formatPrice(_currentMinPrice)} - ${_formatPrice(_currentMaxPrice)} ${widget.currency}';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: context.textStyle(
            FontSizeType.body1,
            fontWeight: FontWeight.w500,
            color: context.primaryTextColor,
            shadows: [],
          ),
        ),
        SizedBox(height: context.elementSpacing * 0.5),
        GestureDetector(
          onTap: () => _showPricePicker(context),
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.all(context.elementSpacing),
            decoration: BoxDecoration(
              color: context.surfaceColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppThemeSystem.primaryColor.withValues(alpha: 0.3),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    _getPriceDisplayText(),
                    style: context.textStyle(
                      FontSizeType.body1,
                      color: AppThemeSystem.primaryColor,
                      fontWeight: FontWeight.w500,
                      shadows: [],
                    ),
                  ),
                ),
                Icon(
                  Icons.tune,
                  color: context.secondaryTextColor,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
