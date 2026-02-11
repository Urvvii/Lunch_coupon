import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../config.dart';

class TodayMenuPage extends StatefulWidget {
  const TodayMenuPage({super.key});

  @override
  State<TodayMenuPage> createState() => _TodayMenuPageState();
}

class _TodayMenuPageState extends State<TodayMenuPage> {
  String _today() {
    final now = DateTime.now();
    return "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
  }

  dynamic _safeJsonDecode(http.Response res) {
    final raw = res.body.trimLeft();
    if (raw.startsWith('<')) return null;
    try {
      return jsonDecode(res.body);
    } catch (_) {
      return null;
    }
  }

  List<String> _parse(dynamic body) {
    if (body == null) return [];
    if (body is List) return body.map((e) => e.toString()).toList();
    if (body is Map && body['items'] is List) {
      return List<String>.from(body['items']);
    }
    if (body is Map && body['fruits'] is List) {
      return List<String>.from(body['fruits']);
    }
    return [];
  }

  Map<String, List<String>> editable = {
    "food": [],
    "fruit": [],
    "morning": [],
    "evening": [],
  };

  Future<Map<String, List<String>>> _fetchMenu() async {
    final date = _today();

    final res = await Future.wait([
      http.get(Uri.parse(AppConfig.foodMenuByDate(date))),
      http.get(Uri.parse(AppConfig.fruitMenuByDate(date))),
      http.get(Uri.parse(AppConfig.snacksMenu(date, "morning"))),
      http.get(Uri.parse(AppConfig.snacksMenu(date, "evening"))),
    ]);

    editable["food"] = res[0].statusCode == 200 ? _parse(_safeJsonDecode(res[0])) : [];
    editable["fruit"] = res[1].statusCode == 200 ? _parse(_safeJsonDecode(res[1])) : [];
    editable["morning"] = res[2].statusCode == 200 ? _parse(_safeJsonDecode(res[2])) : [];
    editable["evening"] = res[3].statusCode == 200 ? _parse(_safeJsonDecode(res[3])) : [];

    return editable;
  }

  Future<void> _saveFood() async {
    await http.post(
      Uri.parse(AppConfig.saveFoodMenu),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        "menu_date": _today(),
        "items": editable["food"],
      }),
    );
    _toast("🍱 Food menu saved");
  }

  Future<void> _saveFruit() async {
    await http.post(
      Uri.parse(AppConfig.saveFruitMenu),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        "menu_date": _today(),
        "fruits": editable["fruit"],
      }),
    );
    _toast("🍓 Fruit menu saved");
  }

  Future<void> _saveSnacks(String session) async {
    await http.post(
      Uri.parse(AppConfig.saveSnacksMenu),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        "menu_date": _today(),
        "session": session,
        "items": editable[session],
      }),
    );
    _toast("✅ $session snacks saved");
  }

  Future<List<String>> _fetchActiveSnacks() async {
    final res = await http.get(Uri.parse(AppConfig.activeSnacksItems));
    if (res.statusCode != 200) return [];
    final data = jsonDecode(res.body);
    return List<String>.from(data.map((e) => e['name']));
  }

  void _editList(String key, String title, {bool fromSnacks = false}) async {
    final controller = TextEditingController();
    final selected = Set<String>.from(editable[key]!);

    final source = fromSnacks ? await _fetchActiveSnacks() : [];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => StatefulBuilder(
        builder: (context, setModal) => Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),

              if (fromSnacks)
                ...source.map((item) => CheckboxListTile(
                  title: Text(item),
                  value: selected.contains(item),
                  onChanged: (v) {
                    setModal(() {
                      v! ? selected.add(item) : selected.remove(item);
                    });
                  },
                ))
              else
                TextField(
                  controller: controller,
                  decoration: const InputDecoration(labelText: "Add item"),
                  onSubmitted: (v) {
                    if (v.trim().isNotEmpty) {
                      setModal(() {
                        selected.add(v.trim());
                        controller.clear();
                      });
                    }
                  },
                ),

              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () {
                  setState(() => editable[key] = selected.toList());
                  Navigator.pop(context);
                },
                child: const Text("Done"),
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _editableSection(
      String title,
      String key,
      VoidCallback onSave, {
        bool fromSnacks = false,
      }) {
    final items = editable[key]!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),

        if (items.isEmpty) const Text("No items"),

        ...items.map((item) => Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.orange.shade100,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(item),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => setState(() => items.remove(item)),
              ),
            ],
          ),
        )),

        Row(
          children: [
            ElevatedButton.icon(
              icon: const Icon(Icons.edit),
              label: const Text("Edit"),
              onPressed: () => _editList(key, title, fromSnacks: fromSnacks),
            ),
            const SizedBox(width: 12),
            ElevatedButton.icon(
              icon: const Icon(Icons.save),
              label: const Text("Save"),
              onPressed: onSave,
            ),
          ],
        ),
        const SizedBox(height: 26),
      ],
    );
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF7ED),
      appBar: AppBar(
        title: const Text("Today's Menu"),
        backgroundColor: Colors.orange,
      ),
      body: FutureBuilder<Map<String, List<String>>>(
        future: _fetchMenu(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snap.hasData) {
            return const Center(child: Text("❌ Failed to load menu"));
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _editableSection("🍱 Food Menu", "food", _saveFood),
              _editableSection("🍓 Fruit Menu", "fruit", _saveFruit),
              _editableSection("☕ Morning Snacks", "morning", () => _saveSnacks("morning"), fromSnacks: true),
              _editableSection("🌙 Evening Snacks", "evening", () => _saveSnacks("evening"), fromSnacks: true),
            ],
          );
        },
      ),
    );
  }
}
