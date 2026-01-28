import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:intl/intl.dart';
import 'dart:convert';
import 'config.dart';

class QRScannerPage extends StatefulWidget {
  final String scannerId; // ✅ Admin ID

  const QRScannerPage({super.key, required this.scannerId});

  @override
  State<QRScannerPage> createState() => _QRScannerPageState();
}

class _QRScannerPageState extends State<QRScannerPage> {
  String? scannedData;
  bool isProcessing = false;

  void onDetect(BarcodeCapture capture) async {
    if (isProcessing || capture.barcodes.isEmpty) return;

    setState(() {
      isProcessing = true;
      scannedData = capture.barcodes.first.rawValue;
    });

    final code = scannedData;
    if (code == null || !code.startsWith('QR_')) {
      showSnack("❌ Invalid QR code.");
      return resetProcessing();
    }

    final parts = code.split('|');
    if (parts.length != 4) {
      showSnack("❌ Invalid QR format.");
      return resetProcessing();
    }

    final qrData = code;

    final qrDate = parts[3];
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    if (qrDate != today) {
      showSnack("❌ QR is not valid for today.");
      return resetProcessing();
    }

    // 🔁 Send to backend
    try {
      final response = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/api/qr/scan'),
        // ✅ Replace with AppConfig if needed
        headers: {
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'qrData': qrData,
          'scannerId': widget.scannerId,
        }),
      );

      final body = json.decode(response.body);
      if (response.statusCode == 200) {
        showSnack("✅ ${body['message']}");
      } else {
        showSnack("❌ ${body['message'] ?? 'Scan failed'}");
      }
    } catch (e) {
      showSnack("❌ Network error: $e");
    }

    resetProcessing();
  }

  void showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.teal),
    );
  }

  void resetProcessing() async {
    await Future.delayed(const Duration(seconds: 2));
    setState(() => isProcessing = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Scan QR to Record Lunch"),
        backgroundColor: Colors.teal,
      ),
      body: Column(
        children: [
          Expanded(
            flex: 4,
            child: MobileScanner(
              controller: MobileScannerController(facing: CameraFacing.back),
              onDetect: onDetect,
            ),
          ),
          Expanded(
            flex: 1,
            child: Center(
              child: scannedData == null
                  ? const Text("Scan a QR code")
                  : Text("Scanned: $scannedData"),
            ),
          ),
        ],
      ),
    );
  }
}
