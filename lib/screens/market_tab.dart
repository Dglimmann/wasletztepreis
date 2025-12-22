// lib/screens/market_tab.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'auto_detail_screen.dart';

class MarketTab extends StatefulWidget {
  final String searchText;

  const MarketTab({super.key, required this.searchText});

  @override
  State<MarketTab> createState() => _MarketTabState();
}

class _MarketTabState extends State<MarketTab> {
  // ---------------------------------------
  // FILTER STATE
  // ---------------------------------------
  final TextEditingController priceFromCtrl = TextEditingController();
  final TextEditingController priceToCtrl = TextEditingController();

  final TextEditingController kmFromCtrl = TextEditingController();
  final TextEditingController kmToCtrl = TextEditingController();

  final TextEditingController psFromCtrl = TextEditingController();
  final TextEditingController psToCtrl = TextEditingController();

  final TextEditingController yearFromCtrl = TextEditingController();
  final TextEditingController yearToCtrl = TextEditingController();

  String? selectedCondition; // "Unfallfrei" | "Beschädigt"

  String? selectedFuel;
  String? selectedBody;

  // Erweiterte Filter

  String? selectedTransmission;
  String? selectedTuv;

  String sortBy = "Neueste";

  // ---------------------------------------
  // DATEN-STATE (statt StreamBuilder)
  // ---------------------------------------
  List<QueryDocumentSnapshot> _allCars = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadCars();
  }

  @override
  void dispose() {
    priceFromCtrl.dispose();
    priceToCtrl.dispose();
    kmFromCtrl.dispose();
    kmToCtrl.dispose();
    psFromCtrl.dispose();
    psToCtrl.dispose();
    yearFromCtrl.dispose();
    yearToCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadCars() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final snap =
          await FirebaseFirestore.instance
              .collection("cars")
              .orderBy("createdAt", descending: true)
              .get();

      if (!mounted) return;
      setState(() {
        _allCars = snap.docs;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = "Fehler beim Laden: $e";
      });
    } finally {
      if (!mounted) return;
      setState(() {
        _loading = false;
      });
    }
  }

  // ---------------------------------------
  // HELPERS
  // ---------------------------------------
  int _safeInt(dynamic v) {
    if (v == null) return 0;
    if (v is int) return v;
    if (v is double) return v.toInt();
    return int.tryParse(v.toString()) ?? 0;
  }

  double _safeDouble(dynamic v) {
    if (v == null) return 0;
    if (v is double) return v;
    if (v is int) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0;
  }

  // ---------------------------------------
  // UI
  // ---------------------------------------
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [_buildFilterButton(), Expanded(child: _buildCarList())],
    );
  }

  Widget _buildCarList() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            _error!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.red),
          ),
        ),
      );
    }

    if (_allCars.isEmpty) {
      return const Center(
        child: Text(
          "Noch keine Fahrzeuge im Markt 🚗",
          style: TextStyle(color: Colors.grey),
        ),
      );
    }

    // ---------------------------------------
    // FILTER LOGIK (wie vorher, nur auf _allCars)
    // ---------------------------------------
    final filtered =
        _allCars.where((doc) {
          final data = doc.data() as Map<String, dynamic>;

          final price = _safeDouble(data["price"]);
          final km = _safeInt(data["kilometers"]);
          final ps = _safeInt(data["power"]);
          final year = _safeInt(data["year"]);

          final brand = (data["brand"] ?? "").toLowerCase();
          final model = (data["model"] ?? "").toLowerCase();
          final title = (data["title"] ?? "").toLowerCase();
          final location = (data["location"] ?? "").toLowerCase();
          final search = widget.searchText.toLowerCase();

          final double? priceFrom = double.tryParse(priceFromCtrl.text);
          final double? priceTo = double.tryParse(priceToCtrl.text);
          final int? kmFrom = int.tryParse(kmFromCtrl.text);
          final int? kmTo = int.tryParse(kmToCtrl.text);
          final int? psFrom = int.tryParse(psFromCtrl.text);
          final int? psTo = int.tryParse(psToCtrl.text);
          final int? yearFrom = int.tryParse(yearFromCtrl.text);
          final int? yearTo = int.tryParse(yearToCtrl.text);

          // 🔍 SUCHE
          if (search.isNotEmpty) {
            final matches =
                brand.contains(search) ||
                model.contains(search) ||
                title.contains(search) ||
                location.contains(search);

            if (!matches) return false;
          }

          // 💶 PREIS
          if (priceFrom != null && price < priceFrom) return false;
          if (priceTo != null && price > priceTo) return false;

          // 📏 KM
          if (kmFrom != null && km < kmFrom) return false;
          if (kmTo != null && km > kmTo) return false;

          // ⚡ PS
          if (psFrom != null && ps < psFrom) return false;
          if (psTo != null && ps > psTo) return false;

          // 📅 BAUJAHR
          if (yearFrom != null && year < yearFrom) return false;
          if (yearTo != null && year > yearTo) return false;

          // ⛽ KRAFTSTOFF
          if (selectedFuel != null && data["fuelType"] != selectedFuel) {
            return false;
          }
          // 🚗 KAROSSERIE
          if (selectedBody != null && data["bodyType"] != selectedBody)
            return false;

          // ⚙ GETRIEBE
          if (selectedTransmission != null &&
              data["transmission"] != selectedTransmission)
            return false;

          // 🛠 TÜV
          if (selectedTuv != null) {
            final tuv = (data["tuvUntil"] ?? "").toString();
            if (!tuv.contains(selectedTuv!)) {
              return false;
            }
          }

          // 🚑 ZUSTAND
          final bool unfallfrei = data["unfallfrei"] == true;

          if (selectedCondition == "Unfallfrei" && !unfallfrei) return false;
          if (selectedCondition == "Beschädigt" && unfallfrei) return false;

          return true;
        }).toList();

    // ---------------------------------------
    // SORTIERUNG (wie vorher)
    // ---------------------------------------
    filtered.sort((a, b) {
      final da = a.data() as Map<String, dynamic>;
      final db = b.data() as Map<String, dynamic>;

      final priceA = _safeDouble(da["price"]);
      final priceB = _safeDouble(db["price"]);
      final kmA = _safeInt(da["kilometers"]);
      final kmB = _safeInt(db["kilometers"]);
      final psA = _safeInt(da["power"]);
      final psB = _safeInt(db["power"]);
      final yearA = _safeInt(da["year"]);
      final yearB = _safeInt(db["year"]);

      switch (sortBy) {
        case "Preis aufsteigend":
          return priceA.compareTo(priceB);
        case "Preis absteigend":
          return priceB.compareTo(priceA);
        case "KM aufsteigend":
          return kmA.compareTo(kmB);
        case "KM absteigend":
          return kmB.compareTo(kmA);
        case "PS aufsteigend":
          return psA.compareTo(psB);
        case "PS absteigend":
          return psB.compareTo(psA);
        case "Älteste":
          return yearA.compareTo(yearB);
        default:
          return yearB.compareTo(yearA);
      }
    });

    if (filtered.isEmpty) {
      return const Center(
        child: Text("Keine Treffer 👀", style: TextStyle(color: Colors.grey)),
      );
    }

    // RefreshIndicator, damit du per Pull-to-Refresh neu laden kannst
    return RefreshIndicator(
      onRefresh: _loadCars,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: filtered.length,
        itemBuilder: (context, i) {
          final doc = filtered[i];
          final data = doc.data() as Map<String, dynamic>;

          final images = (data["images"] as List?) ?? [];
          final first = images.isNotEmpty ? images.first : null;

          final title = data["title"] ?? "";
          final price = _safeDouble(data["price"]);
          final km = _safeInt(data["kilometers"]);
          final ps = _safeInt(data["power"]);
          final location = data["location"] ?? "";

          return InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder:
                      (_) => AutoDetailScreen(carId: doc.id, carData: data),
                ),
              );
            },
            child: Card(
              margin: const EdgeInsets.all(12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.horizontal(
                      left: Radius.circular(12),
                    ),
                    child:
                        first != null
                            ? Image.network(
                              first,
                              width: 130,
                              height: 110,
                              fit: BoxFit.cover,
                            )
                            : Container(
                              width: 130,
                              height: 110,
                              color: Colors.grey.shade300,
                              child: const Icon(Icons.directions_car),
                            ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "${price.toStringAsFixed(0)} €",
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "$km km • $ps PS",
                            style: TextStyle(
                              color: Colors.grey.shade700,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(
                                Icons.location_on,
                                size: 14,
                                color: Colors.grey,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  location,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.grey.shade700,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // -------------------------------------------------
  // FILTER BUTTON
  // -------------------------------------------------
  Widget _buildFilterButton() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          // 🔵 FILTER BUTTON
          GestureDetector(
            onTap: _openFilterMenu,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(Icons.filter_alt_outlined, color: Colors.blue),
                  SizedBox(width: 8),
                  Text(
                    "Filter öffnen",
                    style: TextStyle(
                      color: Colors.blue,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(width: 12),

          // 🏷️ AKTIVE FILTER BADGES (SCROLLBAR)
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: _buildActiveFilterBadges()),
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------
  // FILTER MENÜ
  // -------------------------------------------------
  void _openFilterMenu() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (_) {
        return StatefulBuilder(
          builder: (context, setLocalState) {
            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.88,
              maxChildSize: 0.95,
              minChildSize: 0.5,
              builder: (_, controller) {
                return SingleChildScrollView(
                  controller: controller,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 15,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Drag Bar
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 20),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade400,
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                      ),

                      const Text(
                        "Erweiterte Filter",
                        style: TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      _sectionTitle("Getriebe"),
                      _chipWrap(
                        items: const ["Schalter", "Automatik"],
                        selected: selectedTransmission,
                        onSelect:
                            (v) =>
                                setLocalState(() => selectedTransmission = v),
                      ),

                      const SizedBox(height: 25),

                      _sectionTitle("TÜV gültig bis"),
                      _chipWrap(
                        items: const ["2024", "2025", "2026", "2027"],
                        selected: selectedTuv,
                        onSelect: (v) => setLocalState(() => selectedTuv = v),
                      ),

                      const SizedBox(height: 25),

                      _sectionTitle("Preis (€)"),
                      _rowInput(priceFromCtrl, "Von", priceToCtrl, "Bis"),

                      const SizedBox(height: 25),

                      _sectionTitle("Kilometer"),
                      _rowInput(kmFromCtrl, "Von", kmToCtrl, "Bis"),

                      _sectionTitle("Leistung (PS)"),
                      _rowInput(psFromCtrl, "Von", psToCtrl, "Bis"),

                      _sectionTitle("Baujahr"),
                      _rowInput(yearFromCtrl, "Von", yearToCtrl, "Bis"),

                      const SizedBox(height: 25),

                      _sectionTitle("Kraftstoff"),
                      _chipWrap(
                        items: const [
                          "Benzin",
                          "Diesel",
                          "Hybrid",
                          "Elektro",
                          "LPG",
                          "CNG",
                        ],
                        selected: selectedFuel,
                        onSelect: (v) => setLocalState(() => selectedFuel = v),
                      ),

                      const SizedBox(height: 25),

                      _sectionTitle("Karosserie"),
                      _chipWrap(
                        items: const [
                          "Limousine",
                          "Kombi",
                          "SUV",
                          "Coupé",
                          "Cabrio",
                          "Kleinwagen",
                          "Van",
                          "Transporter",
                          "Pick-Up",
                        ],
                        selected: selectedBody,
                        onSelect: (v) => setLocalState(() => selectedBody = v),
                      ),
                      _sectionTitle("Zustand"),
                      _chipWrap(
                        items: const ["Unfallfrei", "Beschädigt"],
                        selected: selectedCondition,
                        onSelect:
                            (v) => setLocalState(() => selectedCondition = v),
                      ),

                      const SizedBox(height: 35),

                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                setState(() {
                                  priceFromCtrl.clear();
                                  priceToCtrl.clear();
                                  kmFromCtrl.clear();
                                  kmToCtrl.clear();
                                  psFromCtrl.clear();
                                  psToCtrl.clear();
                                  yearFromCtrl.clear();
                                  yearToCtrl.clear();

                                  selectedFuel = null;
                                  selectedBody = null;
                                  selectedTransmission = null;
                                  selectedCondition = null;
                                  selectedTuv = null;
                                  sortBy = "Neueste";
                                });
                                Navigator.pop(context);
                              },
                              child: const Text("Zurücksetzen"),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () {
                                setState(() {});
                                Navigator.pop(context);
                              },
                              child: const Text("Anwenden"),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 30),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  // ---------------------------------------
  // UI HELPERS
  // ---------------------------------------

  List<Widget> _buildActiveFilterBadges() {
    final List<Widget> badges = [];

    void addBadge(String label, VoidCallback onRemove) {
      badges.add(
        Padding(
          padding: const EdgeInsets.only(right: 6),
          child: GestureDetector(
            onTap: onRemove,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.deepPurple,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(Icons.close, size: 14, color: Colors.white),
                ],
              ),
            ),
          ),
        ),
      );
    }

    if (selectedTransmission != null) {
      addBadge(selectedTransmission!, () {
        setState(() => selectedTransmission = null);
      });
    }

    if (selectedTuv != null) {
      addBadge("TÜV $selectedTuv", () {
        setState(() => selectedTuv = null);
      });
    }

    if (selectedFuel != null) {
      addBadge(selectedFuel!, () {
        setState(() => selectedFuel = null);
      });
    }

    if (selectedBody != null) {
      addBadge(selectedBody!, () {
        setState(() => selectedBody = null);
      });
    }

    if (selectedCondition != null) {
      addBadge(selectedCondition!, () {
        setState(() => selectedCondition = null);
      });
    }

    if (priceFromCtrl.text.isNotEmpty || priceToCtrl.text.isNotEmpty) {
      addBadge(
        "€ ${priceFromCtrl.text.isEmpty ? '0' : priceFromCtrl.text} - ${priceToCtrl.text.isEmpty ? '∞' : priceToCtrl.text}",
        () {
          setState(() {
            priceFromCtrl.clear();
            priceToCtrl.clear();
          });
        },
      );
    }

    if (kmFromCtrl.text.isNotEmpty || kmToCtrl.text.isNotEmpty) {
      addBadge(
        "KM ${kmFromCtrl.text.isEmpty ? '0' : kmFromCtrl.text} - ${kmToCtrl.text.isEmpty ? '∞' : kmToCtrl.text}",
        () {
          setState(() {
            kmFromCtrl.clear();
            kmToCtrl.clear();
          });
        },
      );
    }

    if (psFromCtrl.text.isNotEmpty || psToCtrl.text.isNotEmpty) {
      addBadge(
        "PS ${psFromCtrl.text.isEmpty ? '0' : psFromCtrl.text} - ${psToCtrl.text.isEmpty ? '∞' : psToCtrl.text}",
        () {
          setState(() {
            psFromCtrl.clear();
            psToCtrl.clear();
          });
        },
      );
    }

    if (yearFromCtrl.text.isNotEmpty || yearToCtrl.text.isNotEmpty) {
      addBadge(
        "BJ ${yearFromCtrl.text.isEmpty ? '0' : yearFromCtrl.text} - ${yearToCtrl.text.isEmpty ? '∞' : yearToCtrl.text}",
        () {
          setState(() {
            yearFromCtrl.clear();
            yearToCtrl.clear();
          });
        },
      );
    }

    return badges;
  }

  Widget _sectionTitle(String text) {
    return Text(
      text,
      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
    );
  }

  Widget _chipWrap({
    required List<String> items,
    required String? selected,
    required Function(String?) onSelect,
  }) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children:
          items.map((label) {
            final active = selected == label;
            return GestureDetector(
              onTap: () => onSelect(active ? null : label),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: active ? Colors.deepPurple : Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    color: active ? Colors.white : Colors.black87,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            );
          }).toList(),
    );
  }
}

Widget _rowInput(
  TextEditingController a,
  String aLabel,
  TextEditingController b,
  String bLabel,
) {
  return Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 20),
    child: Row(
      children: [
        Expanded(
          child: TextField(
            controller: a,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: aLabel,
              border: const OutlineInputBorder(),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: TextField(
            controller: b,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: bLabel,
              border: const OutlineInputBorder(),
            ),
          ),
        ),
      ],
    ),
  );
}
