import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'config.dart';

class SnackOrderStatusPage extends StatelessWidget {
  final String employeeId;

  const SnackOrderStatusPage({super.key, required this.employeeId});

  Future<void> _confirmReceived(BuildContext context, int orderId) async {
    try {
      final response = await http.delete(
        Uri.parse('${AppConfig.snackOrders}/$orderId'),
      );

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("✅ Order marked as received!")),
        );
      } else {
        throw Exception('Failed to delete order');
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("❌ Error: $e")),
      );
    }
  }

  Future<List<Map<String, dynamic>>> _fetchOrders() async {
    final response = await http.get(
      Uri.parse('${AppConfig.snackOrders}?employeeId=$employeeId'),
    );

    if (response.statusCode == 200) {
      final List data = jsonDecode(response.body);
      return data.cast<Map<String, dynamic>>();
    } else {
      throw Exception('Failed to load orders');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: AssetImage("assets/images/B05B1052-49AE-412B-822C-32F833771C6D.jpeg"),
                fit: BoxFit.cover,
              ),
            ),
          ),
          Container(color: Colors.black.withOpacity(0.65)),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const Text(
                    "Your Snack Orders",
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      fontFamily: 'PlayfairDisplay',
                    ),
                  ),
                  const SizedBox(height: 20),
                  Expanded(
                    child: FutureBuilder<List<Map<String, dynamic>>>(
                      future: _fetchOrders(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Center(child: CircularProgressIndicator());
                        }

                        if (snapshot.hasError) {
                          return Center(
                            child: Text(
                              "Something went wrong: ${snapshot.error}",
                              style: const TextStyle(color: Colors.red),
                            ),
                          );
                        }

                        final orders = snapshot.data ?? [];

                        if (orders.isEmpty) {
                          return const Center(
                            child: Text(
                              "No active snack orders found.",
                              style: TextStyle(color: Colors.white70),
                            ),
                          );
                        }

                        return ListView.builder(
                          itemCount: orders.length,
                          itemBuilder: (context, index) {
                            final order = orders[index];
                            final items = order['items'] as List<dynamic>? ?? [];
                            final total = order['total'] ?? 0;
                            final status = order['status'] ?? 'pending';
                            final id = order['id'];

                            final isAccepted = status == 'accepted';
                            final statusText = isAccepted ? "✅ Confirmed" : "⏳ Requested";

                            return Card(
                              color: Colors.white.withOpacity(0.95),
                              elevation: 4,
                              margin: const EdgeInsets.only(bottom: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text("Status: $statusText",
                                        style: const TextStyle(fontWeight: FontWeight.bold)),
                                    const SizedBox(height: 8),
                                    ...items.map((item) {
                                      final snack = item['snack'] ?? 'Unknown';
                                      final quantity = item['quantity'] ?? 0;
                                      final cost = item['cost'] ?? 0;
                                      return Text("$snack × $quantity = ₹$cost");
                                    }),
                                    const SizedBox(height: 8),
                                    Text("Total: ₹$total",
                                        style: const TextStyle(fontWeight: FontWeight.bold)),
                                    if (isAccepted && id != null)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 12),
                                        child: ElevatedButton.icon(
                                          icon: const Icon(Icons.check),
                                          label: const Text("Mark as Received"),
                                          onPressed: () => _confirmReceived(context, id),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.amber.shade100,
                                            foregroundColor: Colors.black,
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                          ),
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
                  )
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
