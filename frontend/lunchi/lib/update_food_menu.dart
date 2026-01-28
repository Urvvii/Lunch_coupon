import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../config.dart';

class UpdateFoodMenu extends StatefulWidget {
  const UpdateFoodMenu({super.key});

  @override
  State<UpdateFoodMenu> createState() => _UpdateFoodMenuState();
}

class _UpdateFoodMenuState extends State<UpdateFoodMenu> {
  final TextEditingController controller = TextEditingController();
  bool isLoading = true;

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
    final today = getTodayDate();
    final url = "${AppConfig.menuEndpoint}?date=$today&type=food";

    try {
      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List<String> items = List<String>.from(data['items']?.map((i) => i['name']) ?? []);
        controller.text = items.join(', ');
      } else {
        throw Exception("Failed to fetch food menu.");
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('❌ Error loading menu: $e')),
      );
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> updateMenu() async {
    final items = controller.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    if (items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("❗ Please enter at least one food item.")),
      );
      return;
    }

    try {
      final response = await http.post(
        Uri.parse(AppConfig.updateMenuEndpoint),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'date': getTodayDate(),
          'lunchType': 'food',
          'items': items.map((item) => {'name': item, 'price': 0}).toList(),
        }),
      );

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("✅ Food menu updated successfully!")),
        );
        Navigator.pop(context);
      } else {
        final msg = jsonDecode(response.body)['message'] ?? 'Unknown error';
        throw Exception(msg);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("❌ Error updating menu: $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Update Food Menu"),
          backgroundColor: Colors.blue,
        ),
        body: isLoading
            ? const Center(child: CircularProgressIndicator())
            : Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Enter today’s food items:',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                maxLines: 3,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.blue.shade50,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  hintText: 'e.g., Sandwich, Salad, Pasta',
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: updateMenu,
                icon: const Icon(Icons.save),
                label: const Text("Save Food Menu"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  minimumSize: const Size.fromHeight(50),
                  textStyle: const TextStyle(fontSize: 18),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
