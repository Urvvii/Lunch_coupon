import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:lunchi/config.dart'; // ✅ Ensure this exists

class QrGeneratePage extends StatefulWidget {
  const QrGeneratePage({Key? key}) : super(key: key);

  @override
  State<QrGeneratePage> createState() => _QrGeneratePageState();
}

class _QrGeneratePageState extends State<QrGeneratePage> {
  final TextEditingController employeeIdController = TextEditingController();
  String selectedType = 'food';
  String qrData = '';
  String message = '';
  bool isLoading = false;

  Future<void> generateQR() async {
    final String employeeId = employeeIdController.text.trim();
    final String qrDate = DateFormat('yyyy-MM-dd').format(DateTime.now());

    if (employeeId.isEmpty) {
      setState(() {
        message = "❗ Please enter Employee ID";
        qrData = '';
      });
      return;
    }

    setState(() {
      isLoading = true;
      message = '';
      qrData = '';
    });

    try {
      final response = await http.post(
        Uri.parse(AppConfig.generateQr),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'employeeId': employeeId,
          'type': selectedType,
          'date': qrDate,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['qrData'] != null) {
        setState(() {
          qrData = data['qrData'];
          message = '✅ QR Generated Successfully';
        });
      } else {
        setState(() {
          message = '❌ ${data['message'] ?? "Failed to generate QR"}';
        });
      }
    } catch (e) {
      setState(() {
        message = '❌ Error: ${e.toString()}';
      });
    } finally {
      setState(() => isLoading = false);
    }
  }

  @override
  void dispose() {
    employeeIdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Generate QR Code')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: employeeIdController,
              decoration: const InputDecoration(
                labelText: 'Employee ID',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: selectedType,
              items: const [
                DropdownMenuItem(value: 'food', child: Text('Normal Lunch')),
                DropdownMenuItem(value: 'fruit', child: Text('Fruit Lunch')),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() => selectedType = value);
                }
              },
              decoration: const InputDecoration(
                labelText: 'Lunch Type',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              icon: const Icon(Icons.qr_code),
              label: isLoading
                  ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
              )
                  : const Text('Generate QR'),
              onPressed: isLoading ? null : generateQR,
            ),
            const SizedBox(height: 20),
            if (message.isNotEmpty)
              Text(
                message,
                style: TextStyle(
                  fontSize: 16,
                  color: message.startsWith('✅') ? Colors.green : Colors.red,
                ),
                textAlign: TextAlign.center,
              ),
            const SizedBox(height: 20),
            if (qrData.isNotEmpty)
              QrImageView(
                data: qrData,
                version: QrVersions.auto,
                size: 200.0,
              ),
          ],
        ),
      ),
    );
  }
}
