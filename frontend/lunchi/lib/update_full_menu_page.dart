//update_full_menu_page.dart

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

  @override
  void initState() {
    super.initState();
    loadMenus();
  }

  @override
  void dispose() {
    foodController.dispose();
    fruitController.dispose();
    super.dispose();
  }

  String today() {
    final d = DateTime.now();
    return "${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}";
  }

  bool _looksLikeHtml(String body) {
    final t = body.trimLeft().toLowerCase();
    return t.startsWith('<!doctype') || t.startsWith('<html') || t.startsWith('<');
  }

  dynamic _safeJsonDecode(String body) {
    if (_looksLikeHtml(body)) return null;
    final t = body.trimLeft();
    if (!(t.startsWith('{') || t.startsWith('['))) return null;
    try {
      return jsonDecode(body);
    } catch (_) {
      return null;
    }
  }

  /// Accepts either:
  /// - Map { items:[...] } / { fruits:[...] }
  /// - List [ { items:[...] } ] / [ { fruits:[...] } ]
  List<String> _extractStringList(dynamic decoded, String key) {
    if (decoded == null) return [];

    if (decoded is Map) {
      final v = decoded[key];
      if (v is List) return v.map((e) => e.toString()).toList();
      return [];
    }

    if (decoded is List && decoded.isNotEmpty) {
      final first = decoded.first;
      if (first is Map) {
        final v = first[key];
        if (v is List) return v.map((e) => e.toString()).toList();
      }
      return [];
    }

    return [];
  }

  Future<void> loadMenus() async {
    try {
      // Keep your endpoints same; just add Accept header and safe decode.
      final foodRes = await http.get(
        Uri.parse("${AppConfig.apiBaseUrl}/api/menu/food"),
        headers: const {'Accept': 'application/json'},
      );

      final fruitRes = await http.get(
        Uri.parse("${AppConfig.apiBaseUrl}/api/menu/fruit"),
        headers: const {'Accept': 'application/json'},
      );

      if (foodRes.statusCode == 200) {
        final foodDecoded = _safeJsonDecode(foodRes.body);
        final items = _extractStringList(foodDecoded, 'items');
        if (items.isNotEmpty) {
          foodController.text = items.join(', ');
        }
      } else {
        debugPrint("Food menu HTTP ${foodRes.statusCode}: ${foodRes.body}");
      }

      if (fruitRes.statusCode == 200) {
        final fruitDecoded = _safeJsonDecode(fruitRes.body);
        // some backends use "items" for fruit too; keep primary as 'fruits'
        final fruits = _extractStringList(fruitDecoded, 'fruits');
        if (fruits.isNotEmpty) {
          fruitController.text = fruits.join(', ');
        } else {
          // fallback if backend returns {items:[...]}
          final fallback = _extractStringList(fruitDecoded, 'items');
          if (fallback.isNotEmpty) fruitController.text = fallback.join(', ');
        }
      } else {
        debugPrint("Fruit menu HTTP ${fruitRes.statusCode}: ${fruitRes.body}");
      }
    } catch (e) {
      debugPrint("Load error: $e");
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> saveMenus() async {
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

    try {
      if (foodItems.isNotEmpty) {
        final res = await http.post(
          Uri.parse("${AppConfig.apiBaseUrl}/api/menu/food"),
          headers: const {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode({
            "menu_date": today(),
            "items": foodItems,
          }),
        );

        if (res.statusCode < 200 || res.statusCode >= 300) {
          throw Exception("Food save failed (HTTP ${res.statusCode})");
        }
      }

      if (fruitItems.isNotEmpty) {
        final res = await http.post(
          Uri.parse("${AppConfig.apiBaseUrl}/api/menu/fruit"),
          headers: const {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode({
            "menu_date": today(),
            "fruits": fruitItems,
          }),
        );

        if (res.statusCode < 200 || res.statusCode >= 300) {
          throw Exception("Fruit save failed (HTTP ${res.statusCode})");
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("✅ Menu saved successfully")),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("❌ Failed to save: $e")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Update Today's Menu")),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Food Menu"),
            const SizedBox(height: 8),
            TextField(
              controller: foodController,
              maxLines: 3,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: "Rice, Dal, Paneer",
              ),
            ),
            const SizedBox(height: 20),
            const Text("Fruit Menu"),
            const SizedBox(height: 8),
            TextField(
              controller: fruitController,
              maxLines: 2,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: "Apple, Banana",
              ),
            ),
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: saveMenus,
                child: const Text("Save Menu"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}