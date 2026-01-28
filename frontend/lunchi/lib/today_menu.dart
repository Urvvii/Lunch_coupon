import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'config.dart';

class TodayMenuPage extends StatefulWidget {
  const TodayMenuPage({super.key});

  @override
  State<TodayMenuPage> createState() => _TodayMenuPageState();
}

class _TodayMenuPageState extends State<TodayMenuPage> {
  String getTodayDate() {
    final now = DateTime.now();
    return "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
  }

  Future<Map<String, List<String>>> fetchMenu() async {
    final today = getTodayDate();
    final timestamp = DateTime.now().millisecondsSinceEpoch; // Prevents caching

    try {
      final foodRes = await http.get(
        Uri.parse('${AppConfig.menuEndpoint}?date=$today&type=food&_=$timestamp'),
        headers: {'Cache-Control': 'no-cache'},
      );

      final fruitRes = await http.get(
        Uri.parse('${AppConfig.menuEndpoint}?date=$today&type=fruit&_=$timestamp'),
        headers: {'Cache-Control': 'no-cache'},
      );

      List<String> foodList = [];
      List<String> fruitList = [];

      if (foodRes.statusCode == 200) {
        final foodData = jsonDecode(foodRes.body);
        foodList = List<String>.from(foodData['items'] ?? []);
      }

      if (fruitRes.statusCode == 200) {
        final fruitData = jsonDecode(fruitRes.body);
        fruitList = List<String>.from(fruitData['items'] ?? []);
      }

      return {
        'food': foodList,
        'fruits': fruitList,
      };
    } catch (e) {
      throw Exception('❌ Failed to fetch menu: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final accentOrange = const Color(0xFFFF715B);

    return Scaffold(
      backgroundColor: const Color(0xFFFFF7ED), // light warm brand color
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 36),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Text(
                "Today's Menu",
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF222222),
                  fontFamily: 'PlayfairDisplay',
                  letterSpacing: 1.2,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 30),
              Expanded(
                child: FutureBuilder<Map<String, List<String>>>(
                  future: fetchMenu(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(color: Colors.amber),
                      );
                    }

                    if (snapshot.hasError) {
                      return const Center(
                        child: Text(
                          "⚠️ Error loading menu.",
                          style: TextStyle(
                            color: Colors.redAccent,
                            fontFamily: 'Roboto',
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      );
                    }

                    final foodList = snapshot.data?['food'] ?? [];
                    final fruitList = snapshot.data?['fruits'] ?? [];

                    return SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildSection(
                            emoji: '🍱',
                            title: 'Food Menu',
                            items: foodList.isEmpty ? ['No food available today'] : foodList,
                            gradientColors: [accentOrange.withOpacity(0.85), accentOrange],
                          ),
                          const SizedBox(height: 28),
                          _buildSection(
                            emoji: '🍓',
                            title: 'Fruit Menu',
                            items: fruitList.isEmpty ? ['No fruits available today'] : fruitList,
                            gradientColors: [Colors.green.shade400.withOpacity(0.85), Colors.green.shade700],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSection({
    required String emoji,
    required String title,
    required List<String> items,
    required List<Color> gradientColors,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "$emoji $title",
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.bold,
            color: Color(0xFF222222),
            fontFamily: 'PlayfairDisplay',
          ),
        ),
        const SizedBox(height: 20),
        Column(
          children: items.map((item) {
            return Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: gradientColors,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.15),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Text(
                item,
                style: const TextStyle(
                  fontSize: 20,
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'Roboto',
                  shadows: [
                    Shadow(
                      color: Colors.black45,
                      offset: Offset(0, 1),
                      blurRadius: 2,
                    )
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
