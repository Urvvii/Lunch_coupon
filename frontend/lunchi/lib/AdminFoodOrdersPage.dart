import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:lunchi/config.dart';

class AdminFoodOrdersPage extends StatefulWidget {
  const AdminFoodOrdersPage({super.key});

  @override
  State<AdminFoodOrdersPage> createState() => _AdminFoodOrdersPageState();
}

class _AdminFoodOrdersPageState extends State<AdminFoodOrdersPage> {
  List<dynamic> requests = [];
  bool isLoading = false;

  Future<void> _loadRequests() async {
    setState(() => isLoading = true);

    final url = Uri.parse('${AppConfig.apiBaseUrl}/api/food-lunch-orders/room-requests');
    final res = await http.get(url);

    if (res.statusCode == 200) {
      setState(() => requests = jsonDecode(res.body));
    }

    setState(() => isLoading = false);
  }

  Future<void> _approve(String requestId) async {
    final url = Uri.parse('${AppConfig.apiBaseUrl}/api/food-lunch-orders/approve-room-order');
    final res = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'requestId': requestId}),
    );

    if (res.statusCode == 200) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✅ Request approved')),
      );
      _loadRequests();
    }
  }

  @override
  void initState() {
    super.initState();
    _loadRequests();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Admin - Food Room Orders')),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
        itemCount: requests.length,
        itemBuilder: (_, index) {
          final req = requests[index];
          return ListTile(
            title: Text('${req['employeeId']} - ${req['quantity']} lunch(es)'),
            subtitle: Text('Requested at: ${req['requestedAt']}'),
            trailing: ElevatedButton(
              child: const Text('Approve'),
              onPressed: () => _approve(req['_id']),
            ),
          );
        },
      ),
    );
  }
}
