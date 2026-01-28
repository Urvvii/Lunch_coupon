import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../config.dart'; // Adjust the path if needed

class SnackRequestsPage extends StatefulWidget {
  const SnackRequestsPage({super.key});

  @override
  State<SnackRequestsPage> createState() => _SnackRequestsPageState();
}

class _SnackRequestsPageState extends State<SnackRequestsPage> {
  bool _isLoading = false;
  List<Map<String, dynamic>> _requests = [];
  String? _error;

  final Color accentOrange = const Color(0xFFFF715B);

  @override
  void initState() {
    super.initState();
    _fetchRequests();
  }

  Future<void> _fetchRequests() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final res = await http.get(Uri.parse(AppConfig.snackOrders));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);

        setState(() {
          if (data is Map<String, dynamic> && data.containsKey('data')) {
            _requests = List<Map<String, dynamic>>.from(data['data']);
          } else if (data is List) {
            _requests = List<Map<String, dynamic>>.from(data);
          } else {
            throw Exception('Invalid response format');
          }
          _isLoading = false;
        });
      } else {
        throw Exception('Failed with status code ${res.statusCode}');
      }
    } catch (e) {
      setState(() {
        _error = '❌ Failed to load snack requests: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _updateStatus(String id, String newStatus) async {
    try {
      setState(() => _isLoading = true);
      final res = await http.put(
        Uri.parse('${AppConfig.snackOrders}/$id'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'status': newStatus}),
      );
      if (res.statusCode == 200) {
        await _fetchRequests();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("✅ Status updated to $newStatus"),
              backgroundColor: accentOrange,
            ),
          );
        }
      } else {
        throw Exception('Failed to update');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("❌ $e")),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteRequest(String id) async {
    try {
      setState(() => _isLoading = true);
      final res = await http.delete(Uri.parse('${AppConfig.snackOrders}/$id'));
      if (res.statusCode == 200) {
        await _fetchRequests();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text("🗑️ Request deleted"),
              backgroundColor: accentOrange,
            ),
          );
        }
      } else {
        throw Exception('Delete failed');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("❌ $e")),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  TextStyle getStatusTextStyle(String status) {
    switch (status) {
      case 'accepted':
        return const TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 14);
      case 'declined':
        return const TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 14);
      default:
        return TextStyle(color: accentOrange, fontStyle: FontStyle.italic, fontSize: 14);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Manage Snack Requests"),
        backgroundColor: accentOrange,
        elevation: 0,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [accentOrange.withOpacity(0.85), Colors.deepOrange.shade400],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Container(
          color: Colors.black.withOpacity(0.5),
          child: _isLoading
              ? const Center(child: CircularProgressIndicator(color: Colors.amber))
              : _error != null
              ? Center(
            child: Text(
              _error!,
              style: const TextStyle(color: Colors.redAccent, fontSize: 16),
              textAlign: TextAlign.center,
            ),
          )
              : _requests.isEmpty
              ? const Center(
            child: Text(
              "No snack requests found.",
              style: TextStyle(color: Colors.white, fontSize: 18),
            ),
          )
              : ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _requests.length,
            itemBuilder: (context, index) {
              final req = _requests[index];
              final id = req['id'].toString();
              final employeeId = req['employeeId'] ?? 'Unknown';
              final room = req['room'] ?? 'N/A';
              final status = req['status'] ?? 'pending';
              final total = req['total'] ?? 0;
              final items = List<Map<String, dynamic>>.from(req['items'] ?? []);

              return Card(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                margin: const EdgeInsets.symmetric(vertical: 8),
                elevation: 6,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "👤 $employeeId   •   🏠 $room",
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ...items.map((i) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          "${i['snack']} × ${i['quantity']} = ₹${i['cost']}",
                          style: const TextStyle(fontSize: 14),
                        ),
                      )),
                      const SizedBox(height: 10),
                      Text(
                        "Total: ₹$total",
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text("Status: $status", style: getStatusTextStyle(status)),
                          Row(
                            children: [
                              if (status == 'pending') ...[
                                IconButton(
                                  icon: const Icon(Icons.check, color: Colors.green),
                                  onPressed: () => _updateStatus(id, 'accepted'),
                                  tooltip: 'Accept',
                                ),
                                IconButton(
                                  icon: const Icon(Icons.close, color: Colors.red),
                                  onPressed: () => _updateStatus(id, 'declined'),
                                  tooltip: 'Decline',
                                ),
                              ] else if (status == 'declined') ...[
                                IconButton(
                                  icon: const Icon(Icons.delete, color: Colors.red),
                                  onPressed: () => _deleteRequest(id),
                                  tooltip: 'Delete',
                                ),
                              ] else if (status == 'accepted') ...[
                                const Icon(Icons.verified, color: Colors.green),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
