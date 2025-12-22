import 'package:flutter/material.dart';
import 'filter_bar.dart';

class FilterBottomSheet extends StatefulWidget {
  final FilterData initialFilters;
  final void Function(FilterData) onApply;

  const FilterBottomSheet({
    super.key,
    required this.initialFilters,
    required this.onApply,
  });

  @override
  State<FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends State<FilterBottomSheet> {
  late FilterData f;

  @override
  void initState() {
    super.initState();
    f = widget.initialFilters.copy();
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 6),
      child: Text(
        title,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _dropdown(
    String label,
    List<String> items,
    String value,
    void Function(String) onChanged,
  ) {
    return DropdownButtonFormField(
      decoration: InputDecoration(labelText: label),
      value: value,
      items:
          items.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
      onChanged: (v) => onChanged(v!),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        height: MediaQuery.of(context).size.height * 0.88,
        child: ListView(
          children: [
            _sectionTitle("Preis (€)"),
            RangeSlider(
              values: RangeValues(f.minPrice, f.maxPrice),
              min: 0,
              max: 200000,
              divisions: 200,
              labels: RangeLabels(
                f.minPrice.toStringAsFixed(0),
                f.maxPrice.toStringAsFixed(0),
              ),
              onChanged: (v) {
                setState(() {
                  f.minPrice = v.start;
                  f.maxPrice = v.end;
                });
              },
            ),

            _sectionTitle("Kilometerstand"),
            RangeSlider(
              values: RangeValues(f.minKm, f.maxKm),
              min: 0,
              max: 400000,
              divisions: 200,
              labels: RangeLabels(
                f.minKm.toStringAsFixed(0),
                f.maxKm.toStringAsFixed(0),
              ),
              onChanged: (v) {
                setState(() {
                  f.minKm = v.start;
                  f.maxKm = v.end;
                });
              },
            ),

            _sectionTitle("Erstzulassung (Jahr)"),
            RangeSlider(
              values: RangeValues(f.minYear, f.maxYear),
              min: 1990,
              max: 2025,
              divisions: 35,
              labels: RangeLabels(f.minYear.toString(), f.maxYear.toString()),
              onChanged: (v) {
                setState(() {
                  f.minYear = v.start;
                  f.maxYear = v.end;
                });
              },
            ),

            const SizedBox(height: 20),
            _dropdown(
              "Marke",
              [
                "Alle",
                "BMW",
                "Audi",
                "Mercedes",
                "VW",
                "Toyota",
                "Nissan",
                "Honda",
                "Mazda",
                "Porsche",
                "Ferrari",
                "Lamborghini",
              ],
              f.brand,
              (v) => setState(() => f.brand = v),
            ),

            _dropdown(
              "Kraftstoff",
              ["Alle", "Benzin", "Diesel", "Hybrid", "Elektro", "LPG", "E85"],
              f.fuelType,
              (v) => setState(() => f.fuelType = v),
            ),

            _dropdown(
              "Getriebe",
              ["Alle", "Automatik", "Schalter"],
              f.transmission,
              (v) => setState(() => f.transmission = v),
            ),

            _dropdown(
              "Fahrzeugtyp",
              [
                "Alle",
                "Limousine",
                "Kombi",
                "Coupé",
                "Cabrio",
                "SUV",
                "Van",
                "Kleinwagen",
              ],
              f.bodyType,
              (v) => setState(() => f.bodyType = v),
            ),

            _dropdown(
              "Sortierung",
              [
                "Neueste zuerst",
                "Preis ↑",
                "Preis ↓",
                "Kilometer ↑",
                "Kilometer ↓",
              ],
              f.sort,
              (v) => setState(() => f.sort = v),
            ),

            _sectionTitle("Unfallstatus"),
            SwitchListTile(
              title: const Text("Nur unfallfreie Fahrzeuge"),
              value: f.unfallfrei ?? false,
              onChanged: (v) => setState(() => f.unfallfrei = v ? true : null),
            ),

            const SizedBox(height: 20),

            ElevatedButton(
              onPressed: () {
                widget.onApply(f);
                Navigator.pop(context);
              },
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Text("Filter anwenden"),
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
