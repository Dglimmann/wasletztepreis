import 'package:flutter/material.dart';

class FilterData {
  double minPrice;
  double maxPrice;

  double minKm;
  double maxKm;

  double minYear;
  double maxYear;

  String fuelType;
  String transmission;
  String bodyType;
  bool? unfallfrei;

  String brand;
  String sort;

  FilterData({
    this.minPrice = 0,
    this.maxPrice = 200000,
    this.minKm = 0,
    this.maxKm = 400000,
    this.minYear = 1990,
    this.maxYear = 2025,
    this.fuelType = "Alle",
    this.transmission = "Alle",
    this.bodyType = "Alle",
    this.unfallfrei,
    this.brand = "Alle",
    this.sort = "Neueste zuerst",
  });

  FilterData copy() {
    return FilterData(
      minPrice: minPrice,
      maxPrice: maxPrice,
      minKm: minKm,
      maxKm: maxKm,
      minYear: minYear,
      maxYear: maxYear,
      fuelType: fuelType,
      transmission: transmission,
      bodyType: bodyType,
      unfallfrei: unfallfrei,
      brand: brand,
      sort: sort,
    );
  }
}

class FilterBar extends StatelessWidget {
  final VoidCallback onOpen;

  const FilterBar({super.key, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: onOpen,
              icon: const Icon(Icons.filter_list),
              label: const Text("Filter"),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
