import 'package:flutter/material.dart';

class ProductFilters {
  RangeValues priceRange;
  bool onlyCertified;
  bool onlyPremium;
  String? selectedCity;
  List<String> selectedCities;
  
  ProductFilters({
    this.priceRange = const RangeValues(0, 1000000),
    this.onlyCertified = false,
    this.onlyPremium = false,
    this.selectedCity,
    this.selectedCities = const [],
  });
}