import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'snack_order_status_page.dart';
import 'config.dart';

class EmployeeSnackOrderPage extends StatefulWidget {
  final String employeeId;

  const EmployeeSnackOrderPage({super.key, required this.employeeId});

  @override
  State<EmployeeSnackOrderPage> createState() => _EmployeeSnackOrderPageState();
}

class _EmployeeSnackOrderPageState extends State<EmployeeSnackOrderPage> {
  final TextEditingController _roomController = TextEditingController();
  bool _isSubmitting = false;

  List<String> _availableSnacks = [];
  Map<String, String> _snackEmojis = {};
  Map<String, int> _snackCosts = {};
  Map<String, int> _selectedSnacks = {};

  @override
  void initState() {
    super.initState();
    _loadAvailableSnacks();
  }

  Future<void> _loadAvailableSnacks() async {
    try {
      final response = await http.get(Uri.parse(AppConfig.snacks));
      if (response.statusCode == 200) {
        final List data = jsonDecode(response.body);
        setState(() {
          _availableSnacks = data.map((e) => e['name'] as String).toList();
          _snackEmojis = {for (var s in data) s['name']: s['emoji'] ?? '🍴'};
          _snackCosts = {for (var s in data) s['name']: s['cost'] ?? 0};
        });
      } else {
        throw Exception("Failed to load snacks");
      }
    } catch (e) {
      _showError("Error loading snacks: $e");
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("❌ $message")),
    );
  }

  int _calculateTotalPrice() {
    return _selectedSnacks.entries.fold(
      0,
          (sum, entry) => sum + (_snackCosts[entry.key] ?? 0) * entry.value,
    );
  }

  Future<void> _submitOrder() async {
    final room = _roomController.text.trim();
    if (room.isEmpty || _selectedSnacks.isEmpty) {
      _showError("Please enter your room number and select snacks.");
      return;
    }

    final total = _calculateTotalPrice();

    final items = _selectedSnacks.entries.map((entry) {
      final snack = entry.key;
      final quantity = entry.value;
      final cost = (_snackCosts[snack] ?? 0) * quantity;
      return {
        'snack': snack,
        'quantity': quantity,
        'cost': cost,
      };
    }).toList();

    try {
      setState(() => _isSubmitting = true);

      final response = await http.post(
        Uri.parse(AppConfig.snackOrders),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'employeeId': widget.employeeId,
          'room': room,
          'items': items,
          'total': total,
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        _roomController.clear();
        _selectedSnacks.clear();

        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => SnackOrderStatusPage(employeeId: widget.employeeId),
          ),
        );
      } else {
        throw Exception("Failed to submit order: ${response.body}");
      }
    } catch (e) {
      _showError(e.toString());
    } finally {
      setState(() => _isSubmitting = false);
    }
  }

  Widget _buildSnackCard(String snack) {
    final emoji = _snackEmojis[snack] ?? "🍴";
    final cost = _snackCosts[snack] ?? 0;
    final quantity = _selectedSnacks[snack] ?? 0;

    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: ListTile(
        leading: Text(emoji, style: const TextStyle(fontSize: 20)),
        title: Text(snack),
        subtitle: Text("₹$cost"),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.remove),
              onPressed: quantity > 0
                  ? () {
                setState(() {
                  if (quantity > 1) {
                    _selectedSnacks[snack] = quantity - 1;
                  } else {
                    _selectedSnacks.remove(snack);
                  }
                });
              }
                  : null,
            ),
            Text('$quantity'),
            IconButton(
              icon: const Icon(Icons.add),
              onPressed: () {
                setState(() {
                  _selectedSnacks[snack] = quantity + 1;
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final total = _calculateTotalPrice();

    return Scaffold(
      appBar: AppBar(
        title: const Text("Order Snacks"),
        backgroundColor: Colors.deepOrange,
      ),
      body: _availableSnacks.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            ..._availableSnacks.map(_buildSnackCard),
            const SizedBox(height: 24),
            TextField(
              controller: _roomController,
              decoration: const InputDecoration(
                labelText: "Room Number",
                border: OutlineInputBorder(),
                filled: true,
              ),
            ),
            const SizedBox(height: 20),
            if (_selectedSnacks.isNotEmpty)
              Text(
                "Total: ₹$total",
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _isSubmitting ? null : _submitOrder,
              icon: const Icon(Icons.send),
              label: _isSubmitting
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text("Submit Order"),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
                backgroundColor: Colors.green,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
