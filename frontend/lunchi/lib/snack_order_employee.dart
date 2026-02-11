import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'snack_order_status_page.dart';
import 'config.dart';
import 'room_dropdown.dart'; // ✅ ADDED

class EmployeeSnackOrderPage extends StatefulWidget {
  final String employeeId;

  const EmployeeSnackOrderPage({
    super.key,
    required this.employeeId,
  });

  @override
  State<EmployeeSnackOrderPage> createState() =>
      _EmployeeSnackOrderPageState();
}

class _EmployeeSnackOrderPageState
    extends State<EmployeeSnackOrderPage> {

  // ❌ OLD text controller kept but NOT used anymore (safe to keep)
  final TextEditingController _roomController = TextEditingController();

  // ✅ NEW: selected room id from dropdown
  int? _selectedRoomId;

  bool _isSubmitting = false;
  String _session = 'morning'; // morning | evening

  List<String> _availableSnacks = [];
  Map<String, String> _snackEmojis = {};
  Map<String, int> _snackCosts = {};
  final Map<String, int> _selectedSnacks = {};

  @override
  void initState() {
    super.initState();
    _loadAvailableSnacks();
  }

  String _today() {
    final d = DateTime.now();
    return "${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}";
  }

  Future<void> _loadAvailableSnacks() async {
    try {
      final response = await http.get(
        Uri.parse(
          AppConfig.snacksMenu(_today(), _session),
        ),
      );

      if (response.statusCode == 200) {
        final List data = jsonDecode(response.body);

        setState(() {
          _availableSnacks =
              data.map((e) => e['name'] as String).toList();

          _snackEmojis = {
            for (var s in data)
              s['name']: s['emoji'] ?? '🍴'
          };

          _snackCosts = {
            for (var s in data)
              s['name']: s['cost'] ?? 0
          };

          _selectedSnacks.clear();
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
          (sum, e) =>
      sum + (_snackCosts[e.key] ?? 0) * e.value,
    );
  }

  Future<void> _submitOrder() async {

    // ✅ UPDATED VALIDATION
    if (_selectedRoomId == null || _selectedSnacks.isEmpty) {
      _showError("Select room & snacks");
      return;
    }

    final items = _selectedSnacks.entries.map((e) {
      return {
        "snack": e.key,
        "quantity": e.value,
        "cost": (_snackCosts[e.key] ?? 0) * e.value,
      };
    }).toList();

    try {
      setState(() => _isSubmitting = true);

      final res = await http.post(
        Uri.parse(AppConfig.snackOrders),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          "employeeId": widget.employeeId,
          "roomId": _selectedRoomId, // ✅ UPDATED
          "session": _session,
          "items": items,
          "total": _calculateTotalPrice(),
        }),
      );

      if (res.statusCode == 200 || res.statusCode == 201) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) =>
                SnackOrderStatusPage(employeeId: widget.employeeId),
          ),
        );
      } else {
        throw Exception(res.body);
      }
    } catch (e) {
      _showError(e.toString());
    } finally {
      setState(() => _isSubmitting = false);
    }
  }

  Widget _sessionToggle() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        ChoiceChip(
          label: const Text("Morning"),
          selected: _session == 'morning',
          onSelected: (_) {
            setState(() => _session = 'morning');
            _loadAvailableSnacks();
          },
        ),
        const SizedBox(width: 12),
        ChoiceChip(
          label: const Text("Evening"),
          selected: _session == 'evening',
          onSelected: (_) {
            setState(() => _session = 'evening');
            _loadAvailableSnacks();
          },
        ),
      ],
    );
  }

  Widget _buildSnackCard(String snack) {
    final qty = _selectedSnacks[snack] ?? 0;

    return Card(
      child: ListTile(
        leading: Text(_snackEmojis[snack] ?? '🍴'),
        title: Text(snack),
        subtitle: Text("₹${_snackCosts[snack]}"),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.remove),
              onPressed: qty > 0
                  ? () => setState(() =>
              qty == 1
                  ? _selectedSnacks.remove(snack)
                  : _selectedSnacks[snack] = qty - 1)
                  : null,
            ),
            Text('$qty'),
            IconButton(
              icon: const Icon(Icons.add),
              onPressed: () =>
                  setState(() => _selectedSnacks[snack] = qty + 1),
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
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _sessionToggle(),
          const SizedBox(height: 16),

          ..._availableSnacks.map(_buildSnackCard),

          const SizedBox(height: 20),

          // ✅ ROOM DROPDOWN ADDED
          RoomDropdown(
            onSelected: (id) {
              _selectedRoomId = id;
            },
          ),

          const SizedBox(height: 16),

          Text(
            "Total: ₹$total",
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 16),

          ElevatedButton(
            onPressed: _isSubmitting ? null : _submitOrder,
            child: _isSubmitting
                ? const CircularProgressIndicator(color: Colors.white)
                : const Text("Submit Order"),
          ),
        ],
      ),
    );
  }
}
