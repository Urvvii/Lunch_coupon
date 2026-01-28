import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../config.dart'; // Make sure AppConfig.snacks points to /api/snacks

class SnacksOrdersPage extends StatefulWidget {
  const SnacksOrdersPage({super.key});

  @override
  State<SnacksOrdersPage> createState() => _SnacksOrdersPageState();
}

class _SnacksOrdersPageState extends State<SnacksOrdersPage> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  bool _isSubmitting = false;
  List<Map<String, dynamic>> _snacks = [];

  final Color accentOrange = const Color(0xFFFF715B);

  @override
  void initState() {
    super.initState();
    _fetchSnacks();
  }

  Future<void> _fetchSnacks() async {
    try {
      final response = await http.get(Uri.parse(AppConfig.snacks));
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        final List<Map<String, dynamic>> snackList;
        if (decoded is List) {
          snackList = List<Map<String, dynamic>>.from(decoded);
        } else if (decoded is Map<String, dynamic> && decoded.containsKey('data')) {
          snackList = List<Map<String, dynamic>>.from(decoded['data']);
        } else {
          throw Exception('Unexpected response format');
        }
        setState(() => _snacks = snackList);
      } else {
        throw Exception('Failed to load snacks');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error fetching snacks: $e')),
        );
      }
    }
  }

  Future<void> _addSnack() async {
    final name = _nameController.text.trim();
    final priceText = _priceController.text.trim();

    if (name.isEmpty || priceText.isEmpty || _isSubmitting) return;

    final double? price = double.tryParse(priceText);
    if (price == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("❗ Enter a valid numeric price")),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final response = await http.post(
        Uri.parse(AppConfig.snacks),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'name': name, 'cost': price}),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        _nameController.clear();
        _priceController.clear();
        await _fetchSnacks();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text("✅ Snack Added Successfully"),
              backgroundColor: accentOrange,
            ),
          );
        }
      } else {
        final errorMsg = jsonDecode(response.body)['message'] ?? 'Failed to add snack';
        throw Exception(errorMsg);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error adding snack: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _deleteSnack(int id) async {
    try {
      final response = await http.delete(Uri.parse('${AppConfig.snacks}/$id'));
      if (response.statusCode == 200) {
        await _fetchSnacks();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text("🗑️ Snack Deleted"),
              backgroundColor: accentOrange,
            ),
          );
        }
      } else {
        throw Exception('Failed to delete snack');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error deleting snack: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Manage Snacks"),
        backgroundColor: accentOrange,
        elevation: 0,
      ),
      body: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [accentOrange.withOpacity(0.85), Colors.deepOrange.shade400],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
          Container(color: Colors.black.withOpacity(0.5)),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
              child: Column(
                children: [
                  TextField(
                    controller: _nameController,
                    decoration: InputDecoration(
                      labelText: 'Snack Name',
                      filled: true,
                      fillColor: Colors.white.withOpacity(0.9),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _priceController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'Cost (₹)',
                      filled: true,
                      fillColor: Colors.white.withOpacity(0.9),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: _isSubmitting ? null : _addSnack,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accentOrange,
                      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      elevation: 8,
                    ),
                    child: _isSubmitting
                        ? const SizedBox(
                      height: 24,
                      width: 24,
                      child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white),
                    )
                        : const Text("Add Snack", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                  ),
                  const SizedBox(height: 30),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      "Available Snacks:",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: _snacks.isEmpty
                        ? const Center(
                      child: Text(
                        "No snacks available.",
                        style: TextStyle(color: Colors.white, fontSize: 16),
                      ),
                    )
                        : ListView.builder(
                      itemCount: _snacks.length,
                      itemBuilder: (context, index) {
                        final snack = _snacks[index];
                        return Card(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          margin: const EdgeInsets.symmetric(vertical: 6),
                          elevation: 6,
                          child: ListTile(
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            title: Text(snack['name'] ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.w600)),
                            subtitle: Text("₹${snack['cost'] ?? 0}", style: const TextStyle(color: Colors.grey)),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete, color: Colors.redAccent),
                              onPressed: () => _deleteSnack(snack['id']),
                              tooltip: 'Delete Snack',
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
