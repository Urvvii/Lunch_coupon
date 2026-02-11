import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'config.dart';

class SnackOrderStatusPage extends StatefulWidget {
  final String employeeId;

  const SnackOrderStatusPage({
    super.key,
    required this.employeeId,
  });

  @override
  State<SnackOrderStatusPage> createState() => _SnackOrderStatusPageState();
}

class _SnackOrderStatusPageState extends State<SnackOrderStatusPage> {
  late Future<List<Map<String, dynamic>>> _ordersFuture;

  @override
  void initState() {
    super.initState();
    _ordersFuture = _fetchOrders();
  }

  List<dynamic> _decodeJsonListOrThrow(http.Response res, {String? hint}) {
    final raw = res.body.trimLeft();

    if (raw.startsWith('<')) {
      throw Exception('${hint ?? "API"} returned HTML instead of JSON');
    }

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('${hint ?? "API"} failed (${res.statusCode})');
    }

    final decoded = jsonDecode(res.body);
    if (decoded is List) return decoded;

    throw Exception('${hint ?? "API"} expected a JSON list');
  }

  Future<List<Map<String, dynamic>>> _fetchOrders() async {
    final response = await http.get(
      Uri.parse(
        '${AppConfig.snackOrders}?employeeId=${widget.employeeId}',
      ),
      headers: const {'Accept': 'application/json'},
    );

    final data = _decodeJsonListOrThrow(response, hint: 'Snack Orders');
    return data.cast<Map<String, dynamic>>();
  }

  Future<void> _confirmReceived(int orderId) async {
    try {
      final response = await http.delete(
        Uri.parse('${AppConfig.snackOrders}/$orderId'),
        headers: const {'Accept': 'application/json'},
      );

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Order marked as received")),
        );

        setState(() {
          _ordersFuture = _fetchOrders();
        });
      } else {
        throw Exception("Failed to update order");
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Snack Orders"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: _ordersFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return Center(
                child: Text(
                  snapshot.error.toString(),
                  style: const TextStyle(color: Colors.red),
                ),
              );
            }

            final orders = snapshot.data ?? [];

            if (orders.isEmpty) {
              return const Center(
                child: Text("No snack orders found"),
              );
            }

            return ListView.builder(
              itemCount: orders.length,
              itemBuilder: (context, index) {
                final order = orders[index];
                final items = order['items'] ?? [];
                final status = order['status'] ?? 'pending';
                final total = order['total'] ?? 0;
                final id = order['id'];

                final isAccepted = status == 'accepted';

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isAccepted ? "Status: Accepted" : "Status: Requested",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: isAccepted ? Colors.green : Colors.orange,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...items.map<Widget>((item) {
                          return Text(
                            "${item['snack']} × ${item['quantity']} = ₹${item['cost']}",
                          );
                        }).toList(),
                        const SizedBox(height: 8),
                        Text(
                          "Total: ₹$total",
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        if (isAccepted && id != null)
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              icon: const Icon(Icons.check),
                              label: const Text("Mark as received"),
                              onPressed: () => _confirmReceived(id),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
