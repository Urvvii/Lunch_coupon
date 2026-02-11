//qr_buy_lunch_page.dart
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:typed_data';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:lunchi/config.dart';
import 'dart:async';

class BuyLunchQrPage extends StatefulWidget {
  final String employeeId;
  final String employeeName;

  const BuyLunchQrPage({
    Key? key,
    required this.employeeId,
    required this.employeeName,
  }) : super(key: key);

  @override
  State<BuyLunchQrPage> createState() => _BuyLunchQrPageState();
}

class _BuyLunchQrPageState extends State<BuyLunchQrPage>
    with SingleTickerProviderStateMixin {
  bool isLoading = false;
  String? qrToken;
  Uint8List? serverQrImage;
  DateTime? qrExpiresAt;
  Timer? _statusTimer;

  // Fruit Lunch order details
  int fruitLunchQuantity = 1;
  String? fruitOrderType;
  String? fruitRoomNumber;
  TimeOfDay? fruitDeliveryTime;

  // Food Lunch order details
  int foodLunchQuantity = 1;
  String? foodOrderType;
  String? foodRoomNumber;
  TimeOfDay? foodDeliveryTime;

  final accentOrange = const Color(0xFFFF715B);

  String _url(String path) => '${AppConfig.apiBaseUrl}$path';

  @override
  void dispose() {
    _statusTimer?.cancel();
    super.dispose();
  }

  // ============================
  // ✅ SAFE JSON PARSER (FIX)
  // ============================
  Map<String, dynamic> _decodeJsonOrThrow(http.Response resp,
      {String? endpointHint}) {
    final ct = (resp.headers['content-type'] ?? '').toLowerCase();
    final bodyText = resp.body;
    final preview = bodyText.substring(0, bodyText.length > 300 ? 300 : bodyText.length);

    debugPrint('--- API RESPONSE ${endpointHint ?? ""} ---');
    debugPrint('STATUS: ${resp.statusCode}');
    debugPrint('CONTENT-TYPE: $ct');
    debugPrint('BODY(0..300): $preview');
    debugPrint('-------------------------------');

    // If server returned error status, throw meaningful exception
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw Exception('HTTP ${resp.statusCode}: $preview');
    }

    // If server returned HTML or non-JSON, throw meaningful exception
    if (!ct.contains('application/json')) {
      throw Exception('Expected JSON but got "$ct". Body: $preview');
    }

    final decoded = jsonDecode(bodyText);

    if (decoded is Map<String, dynamic>) return decoded;

    // If API returns JSON but not an object, still handle
    throw Exception('Expected JSON object but got: ${decoded.runtimeType}');
  }

  // --- Main UI Build ---
  @override
  Widget build(BuildContext context) {
    final expired = qrExpiresAt != null && DateTime.now().isAfter(qrExpiresAt!);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Buy Lunch'),
        backgroundColor: accentOrange,
        elevation: 0,
      ),
      backgroundColor: const Color(0xFFFFF7ED),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Center(
          child: isLoading
              ? const CircularProgressIndicator(color: Color(0xFFFF715B))
              : SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ElevatedButton.icon(
                  icon: const Icon(Icons.emoji_food_beverage),
                  label: const Text('Fruit Lunch'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accentOrange,
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    elevation: 6,
                  ),
                  onPressed: _showFruitLunchOrderDialog,
                ),
                const SizedBox(height: 20),
                if (qrToken == null) ...[
                  ElevatedButton.icon(
                    icon: const Icon(Icons.restaurant),
                    label: const Text('Food Lunch'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accentOrange,
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                      elevation: 6,
                    ),
                    onPressed: _showFoodLunchOrderDialog,
                  ),
                ] else ...[
                  ElevatedButton.icon(
                    icon: const Icon(Icons.refresh),
                    label: const Text('Regenerate QR'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accentOrange,
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                      elevation: 6,
                    ),
                    onPressed: _generateOrRegenerateQr,
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Show this QR to admin. It is valid for one scan only.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 8),
                  if (qrExpiresAt != null)
                    Text(
                      'Expires at: ${DateFormat.yMd().add_jm().format(qrExpiresAt!)}',
                      style: const TextStyle(
                          fontSize: 13, color: Colors.black54),
                    ),
                  const SizedBox(height: 12),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: const [
                        BoxShadow(
                            color: Colors.black12,
                            blurRadius: 10,
                            offset: Offset(0, 6))
                      ],
                    ),
                    padding: const EdgeInsets.all(16),
                    child: serverQrImage != null
                        ? Image.memory(serverQrImage!,
                        width: 220, height: 220)
                        : QrImageView(
                      data: qrToken ?? '',
                      version: QrVersions.auto,
                      size: 220,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ElevatedButton.icon(
                        onPressed: expired ? null : _checkQrStatus,
                        icon: const Icon(Icons.check),
                        label: const Text('Check Status'),
                        style: ElevatedButton.styleFrom(
                            backgroundColor: accentOrange),
                      ),
                      const SizedBox(width: 14),
                      TextButton(
                        onPressed: _cancelQr,
                        child: const Text(
                          'Cancel QR',
                          style:
                          TextStyle(color: Color(0xFFFF715B)),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --- Logic & Helper Methods ---

  Future<void> _generateOrRegenerateQr() async {
    setState(() => isLoading = true);
    try {
      final todayDate = DateFormat('yyyy-MM-dd').format(DateTime.now());
      final resp = await http
          .post(
        Uri.parse(_url('/api/qr/generate-qr')),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json', // ✅ FIX
        },
        body: jsonEncode({
          'employeeId': widget.employeeId,
          'type': 'food',
          'date': todayDate,
        }),
      )
          .timeout(const Duration(seconds: 10));

      final body = _decodeJsonOrThrow(resp, endpointHint: '/api/qr/generate-qr');

      if (body['success'] == true) {
        setState(() {
          qrToken = body['qrData'];
          if (body['qrImage'] != null) {
            final qrImageVal = body['qrImage'].toString();
            // Handles: "data:image/png;base64,AAAA..." or plain base64
            final base64String = qrImageVal.contains(',')
                ? qrImageVal.split(',').last
                : qrImageVal;
            serverQrImage = base64Decode(base64String);
          } else {
            serverQrImage = null;
          }
          qrExpiresAt = DateTime.now().add(const Duration(hours: 1));
        });
        _startStatusPolling();
      } else {
        _showInfoDialog('Failed', body['message'] ?? 'Could not generate QR.');
      }
    } catch (e) {
      _showInfoDialog('Error', 'Request failed: $e');
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> _showFruitLunchOrderDialog() async {
    setState(() {
      fruitLunchQuantity = 1;
      fruitOrderType = null;
      fruitRoomNumber = null;
      fruitDeliveryTime = null;
    });

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Fruit Lunch Order'),
        content: StatefulBuilder(
          builder: (context, setState) => SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _quantitySelector(
                    value: fruitLunchQuantity,
                    onChanged: (v) => setState(() => fruitLunchQuantity = v)),
                _orderTypeSelector(
                    value: fruitOrderType,
                    onChanged: (v) => setState(() => fruitOrderType = v)),
                if (fruitOrderType == 'cabin') ...[
                  TextField(
                      decoration:
                      const InputDecoration(labelText: 'Room Number'),
                      onChanged: (val) => fruitRoomNumber = val),
                  _timePickerRow(
                      label: 'Delivery Time',
                      time: fruitDeliveryTime,
                      onPick: (t) => setState(() => fruitDeliveryTime = t)),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (!_validateFruitOrder()) return;
              Navigator.pop(ctx);
              await _placeFruitLunchOrder();
            },
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }

  Future<void> _placeFruitLunchOrder() async {
    setState(() => isLoading = true);
    try {
      final resp = await http.post(
        Uri.parse(_url('/api/fruit-lunch-orders/order-fruit-lunch')),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json', // ✅ FIX
        },
        body: jsonEncode({
          'employeeId': widget.employeeId,
          'name': widget.employeeName,
          'quantity': fruitLunchQuantity,
          'orderType': fruitOrderType,
          'roomNumber': fruitRoomNumber,
          'deliveryTime': fruitDeliveryTime != null
              ? _format24Hour(fruitDeliveryTime!)
              : null,
          'date': DateFormat('yyyy-MM-dd').format(DateTime.now()),
        }),
      );

      final body = _decodeJsonOrThrow(resp,
          endpointHint: '/api/fruit-lunch-orders/order-fruit-lunch');

      _showInfoDialog(body['success'] == true ? 'Success' : 'Failed',
          body['message']?.toString() ?? '');
    } catch (e) {
      _showInfoDialog('Error', e.toString());
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> _showFoodLunchOrderDialog() async {
    setState(() {
      foodLunchQuantity = 1;
      foodOrderType = null;
      foodRoomNumber = null;
      foodDeliveryTime = null;
    });

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Food Lunch Order'),
        content: StatefulBuilder(
          builder: (context, setState) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _quantitySelector(
                  value: foodLunchQuantity,
                  onChanged: (v) => setState(() => foodLunchQuantity = v)),
              _orderTypeSelector(
                  value: foodOrderType,
                  onChanged: (v) => setState(() => foodOrderType = v)),
              if (foodOrderType == 'cabin') ...[
                TextField(
                    decoration:
                    const InputDecoration(labelText: 'Room Number'),
                    onChanged: (val) => foodRoomNumber = val),
                _timePickerRow(
                    label: 'Delivery Time',
                    time: foodDeliveryTime,
                    onPick: (t) => setState(() => foodDeliveryTime = t)),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (!_validateFoodOrder()) return;
              Navigator.pop(ctx);
              if (foodOrderType == 'cabin') {
                await _placeFoodLunchOrder();
              } else {
                await _generateOrRegenerateQr();
              }
            },
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }

  Future<void> _placeFoodLunchOrder() async {
    setState(() => isLoading = true);
    try {
      final resp = await http.post(
        Uri.parse(_url('/api/food-lunch-orders/order-food-lunch')),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json', // ✅ FIX
        },
        body: jsonEncode({
          'employeeId': widget.employeeId,
          'name': widget.employeeName,
          'quantity': foodLunchQuantity,
          'orderType': foodOrderType,
          'roomNumber': foodRoomNumber,
          'deliveryTime': foodDeliveryTime != null
              ? _format24Hour(foodDeliveryTime!)
              : null,
          'date': DateFormat('yyyy-MM-dd').format(DateTime.now()),
        }),
      );

      final body = _decodeJsonOrThrow(resp,
          endpointHint: '/api/food-lunch-orders/order-food-lunch');

      _showInfoDialog(body['success'] == true ? 'Success' : 'Failed',
          body['message']?.toString() ?? '');
    } catch (e) {
      _showInfoDialog('Error', e.toString());
    } finally {
      setState(() => isLoading = false);
    }
  }

  // --- Utility Methods ---
  bool _validateFruitOrder() =>
      fruitOrderType != null &&
          (fruitOrderType != 'cabin' ||
              (fruitRoomNumber != null && fruitDeliveryTime != null));

  bool _validateFoodOrder() =>
      foodOrderType != null &&
          (foodOrderType != 'cabin' ||
              (foodRoomNumber != null && foodDeliveryTime != null));

  void _startStatusPolling() {
    _statusTimer?.cancel();
    _statusTimer =
        Timer.periodic(const Duration(seconds: 5), (_) => _checkQrStatus());
  }

  Future<void> _checkQrStatus() async {
    if (qrToken == null) return;
    try {
      final resp = await http.post(
        Uri.parse(_url('/api/lunch/food-qr/status')),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json', // ✅ FIX
        },
        body: jsonEncode({'qrToken': qrToken}),
      );

      // ✅ Safe decode (won't crash on HTML)
      final body =
      _decodeJsonOrThrow(resp, endpointHint: '/api/lunch/food-qr/status');

      if (body['scanned'] == true) {
        _statusTimer?.cancel();
        setState(() {
          qrToken = null;
          serverQrImage = null;
        });
        _showInfoDialog('Scanned', 'Your QR was accepted.');
      }
    } catch (e) {
      // Keep silent to avoid spamming user, but you can debugPrint if needed
      debugPrint('Status check failed: $e');
    }
  }

  Future<void> _cancelQr() async {
    setState(() => isLoading = true);
    try {
      final resp = await http.post(
        Uri.parse(_url('/api/lunch/food-qr/cancel')),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json', // ✅ FIX
        },
        body: jsonEncode({'employeeId': widget.employeeId, 'qrToken': qrToken}),
      );

      // If backend returns HTML or error, we still want to see it
      try {
        _decodeJsonOrThrow(resp, endpointHint: '/api/lunch/food-qr/cancel');
      } catch (e) {
        debugPrint('Cancel QR response issue: $e');
      }

      setState(() {
        qrToken = null;
        serverQrImage = null;
      });
      _statusTimer?.cancel();
    } finally {
      setState(() => isLoading = false);
    }
  }

  Widget _quantitySelector(
      {required int value, required ValueChanged<int> onChanged}) {
    return Row(
      children: [
        const Text('Quantity: '),
        DropdownButton<int>(
          value: value,
          items: List.generate(5, (i) => i + 1)
              .map((n) => DropdownMenuItem(value: n, child: Text('$n')))
              .toList(),
          onChanged: (v) => onChanged(v!),
        )
      ],
    );
  }

  Widget _orderTypeSelector(
      {String? value, required ValueChanged<String?> onChanged}) {
    return Row(
      children: [
        const Text('Type: '),
        DropdownButton<String>(
          value: value,
          hint: const Text('Choose'),
          items: const [
            DropdownMenuItem(value: 'dineIn', child: Text('Dine In')),
            DropdownMenuItem(value: 'cabin', child: Text('Cabin')),
          ],
          onChanged: onChanged,
        )
      ],
    );
  }

  Widget _timePickerRow(
      {required String label,
        required TimeOfDay? time,
        required ValueChanged<TimeOfDay?> onPick}) {
    return Row(
      children: [
        Text(label),
        TextButton(
          onPressed: () async {
            final p = await showTimePicker(
                context: context, initialTime: TimeOfDay.now());
            if (p != null) onPick(p);
          },
          child: Text(time?.format(context) ?? 'Pick'),
        )
      ],
    );
  }

  String _format24Hour(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  Future<void> _showInfoDialog(String title, String message) {
    return showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'))
        ],
      ),
    );
  }
}