import 'package:flutter/material.dart';
import 'food_lunch_orders_page.dart';
import 'fruit_lunch_orders_page.dart';
import 'snacks_orders_page.dart';

class AdminOrdersPage extends StatefulWidget {
  const AdminOrdersPage({super.key});

  @override
  State<AdminOrdersPage> createState() => _AdminOrdersPageState();
}

class _AdminOrdersPageState extends State<AdminOrdersPage> {
  String selectedType = 'Food';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Orders"),
      ),
      body: Column(
        children: [
          const SizedBox(height: 16),

          // 🔽 DROPDOWN
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: DropdownButtonFormField<String>(
              value: selectedType,
              items: const [
                DropdownMenuItem(value: 'Food', child: Text('Food Orders')),
                DropdownMenuItem(value: 'Fruit', child: Text('Fruit Orders')),
                DropdownMenuItem(value: 'Snacks', child: Text('Snacks Orders')),
              ],
              onChanged: (value) {
                setState(() {
                  selectedType = value!;
                });
              },
              decoration: const InputDecoration(
                labelText: "Select Order Type",
                border: OutlineInputBorder(),
              ),
            ),
          ),

          const SizedBox(height: 16),

          // 🔄 CONTENT SWITCH
          Expanded(child: _buildOrdersView()),
        ],
      ),
    );
  }

  Widget _buildOrdersView() {
    switch (selectedType) {
      case 'Fruit':
        return const FruitLunchOrdersPage();
      case 'Snacks':
        return const SnackOrderPage();
      case 'Food':
      default:
        return const FoodLunchOrdersPage();
    }
  }
}
