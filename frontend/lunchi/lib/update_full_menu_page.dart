import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'config.dart';

class UpdateFullMenuPage extends StatefulWidget {
  const UpdateFullMenuPage({super.key});

  @override
  State<UpdateFullMenuPage> createState() => _UpdateFullMenuPageState();
}

class _UpdateFullMenuPageState extends State<UpdateFullMenuPage> {
  final TextEditingController foodController = TextEditingController();
  final TextEditingController fruitController = TextEditingController();
  bool isLoading = true;

  final Color accentOrange = const Color(0xFFFF715B);
  final Color backgroundColor = const Color(0xFFFFF7ED);

  @override
  void initState() {
    super.initState();
    loadExistingMenu();
  }

  String getTodayDate() {
    final now = DateTime.now();
    return "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
  }

  Future<void> loadExistingMenu() async {
    try {
      final today = getTodayDate();

      final foodRes = await http.get(Uri.parse('${AppConfig.menuEndpoint}?date=$today&type=food'));
      final fruitRes = await http.get(Uri.parse('${AppConfig.menuEndpoint}?date=$today&type=fruit'));

      if (foodRes.statusCode == 200) {
        final foodData = jsonDecode(foodRes.body);
        final foodList = List<String>.from(foodData['items'] ?? []);
        foodController.text = foodList.join(', ');
      }

      if (fruitRes.statusCode == 200) {
        final fruitData = jsonDecode(fruitRes.body);
        final fruitList = List<String>.from(fruitData['items'] ?? []);
        fruitController.text = fruitList.join(', ');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("❌ Failed to load menu: $e")),
        );
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> updateMenus() async {
    final today = getTodayDate();

    final foodItems = foodController.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final fruitItems = fruitController.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    if (foodItems.isEmpty && fruitItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("⚠️ Please add at least one food or fruit item.")),
      );
      return;
    }

    try {
      if (foodItems.isNotEmpty) {
        await http.post(
          Uri.parse(AppConfig.updateMenuEndpoint),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'date': today,
            'lunchType': 'food',
            'items': foodItems,
          }),
        );
      }

      if (fruitItems.isNotEmpty) {
        await http.post(
          Uri.parse(AppConfig.updateMenuEndpoint),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'date': today,
            'lunchType': 'fruit',
            'items': fruitItems,
          }),
        );
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("✅ Menu updated successfully!")),
      );
      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("❌ Update failed: $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          "Update Today's Menu",
          style: TextStyle(
            fontFamily: 'PlayfairDisplay',
            fontWeight: FontWeight.bold,
            fontSize: 24,
            color: Color(0xFFFF715B),
            letterSpacing: 1.5,
          ),
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFFF715B)))
          : SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 36),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "🍱 Food Menu",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                  fontFamily: 'PlayfairDisplay',
                  color: accentOrange,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: foodController,
                maxLines: 3,
                style: const TextStyle(color: Colors.black, fontSize: 16),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.white.withOpacity(0.95),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: BorderSide.none,
                  ),
                  hintText: 'e.g. Rice, Dal, Paneer, Roti',
                  hintStyle: const TextStyle(color: Colors.grey),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                ),
              ),
              const SizedBox(height: 32),
              Text(
                "🍓 Fruit Menu",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                  fontFamily: 'PlayfairDisplay',
                  color: accentOrange,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: fruitController,
                maxLines: 2,
                style: const TextStyle(color: Colors.black, fontSize: 16),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.white.withOpacity(0.95),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: BorderSide.none,
                  ),
                  hintText: 'e.g. Apple, Banana, Orange',
                  hintStyle: const TextStyle(color: Colors.grey),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                ),
              ),
              const SizedBox(height: 40),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: updateMenus,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accentOrange,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                    elevation: 8,
                    shadowColor: accentOrange.withOpacity(0.6),
                  ),
                  child: const Text(
                    "💾 Save Both Menus",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      fontFamily: 'Roboto',
                      color: Colors.white,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
