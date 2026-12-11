import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../utils.dart';

class RepairDetailsScreen extends StatefulWidget {
  const RepairDetailsScreen({super.key, required this.repair});

  final Map<String, dynamic> repair;

  @override
  State<RepairDetailsScreen> createState() => _RepairDetailsScreenState();
}

class _RepairDetailsScreenState extends State<RepairDetailsScreen> {
  final db = DatabaseHelper.instance;

  List<Map<String, dynamic>> parts = [];
  bool isLoading = true;

  num get labor => (widget.repair['labor_cost'] as num?) ?? 0;

  num get partsTotal => parts.fold<num>(
        0,
        (sum, p) =>
            sum + (p['quantity'] as num) * (p['price_at_replacement'] as num),
      );

  @override
  void initState() {
    super.initState();
    loadParts();
  }

  Future<void> loadParts() async {
    final data = await db.raw('''
      SELECT x.*, p.name AS part_name
      FROM repair_parts x
      JOIN parts p ON p.id = x.part_id
      WHERE x.repair_id = ?
      ORDER BY x.id
    ''', [widget.repair['id']]);

    if (!mounted) return;

    setState(() {
      parts = data;
      isLoading = false;
    });
  }

  Future<void> openForm([Map<String, dynamic>? usedPart]) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddUsedPartScreen(
          repairId: widget.repair['id'] as int,
          usedPart: usedPart,
        ),
      ),
    );

    if (result == true) {
      await loadParts();
    }
  }

  Future<void> deleteUsedPart(Map<String, dynamic> usedPart) async {
    final confirm = await confirmDelete(
      context,
      'حذف القطعة',
      'هتتشال ${usedPart['part_name']} من الصيانة دي.',
    );

    if (!confirm) return;

    await db.delete(
      'repair_parts',
      where: 'id = ?',
      whereArgs: [usedPart['id']],
    );

    await loadParts();
  }

  Widget infoRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.grey),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repair = widget.repair;
    final carName =
        '${repair['car_name'] ?? ''} ${repair['car_model'] ?? ''}'.trim();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: Text('${repair['description'] ?? 'تفاصيل الصيانة'}'),
        backgroundColor: kPrimary,
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => openForm(),
        backgroundColor: kPrimary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('إضافة قطعة'),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        infoRow(Icons.directions_car, carName),
                        infoRow(
                          Icons.calendar_today,
                          dateOnly(repair['date']),
                        ),
                        infoRow(
                          Icons.home_repair_service,
                          repair['workshop_name'] == null
                              ? 'بدون ورشة'
                              : '${repair['workshop_name']}',
                        ),
                        if (repair['kilometers'] != null)
                          infoRow(
                            Icons.speed,
                            '${repair['kilometers']} كم',
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'قطع الغيار',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                if (parts.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: Text('لم تُسجل قطع غيار لهذه الصيانة')),
                  ),
                for (final p in parts)
                  Card(
                    child: ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: Color(0xFFE3F2FD),
                        child: Icon(Icons.settings, color: kPrimary),
                      ),
                      title: Text(
                        '${p['part_name']}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        '${p['quantity']} × ${money(p['price_at_replacement'])} جنيه',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${money((p['quantity'] as num) * (p['price_at_replacement'] as num))} ج',
                            style: const TextStyle(
                              color: kPrimary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          PopupMenuButton<String>(
                            onSelected: (value) {
                              if (value == 'edit') {
                                openForm(p);
                              } else {
                                deleteUsedPart(p);
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(value: 'edit', child: Text('تعديل')),
                              PopupMenuItem(value: 'delete', child: Text('حذف')),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                Card(
                  color: kPrimary,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Text(
                          'المصنعية ${money(labor)} + القطع ${money(partsTotal)}',
                          style: const TextStyle(color: Colors.white70),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'الإجمالي ${money(labor + partsTotal)} جنيه',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

// ---------- إضافة / تعديل قطعة داخل صيانة ----------
class AddUsedPartScreen extends StatefulWidget {
  const AddUsedPartScreen({
    super.key,
    required this.repairId,
    this.usedPart,
  });

  final int repairId;
  final Map<String, dynamic>? usedPart;

  @override
  State<AddUsedPartScreen> createState() => _AddUsedPartScreenState();
}

class _AddUsedPartScreenState extends State<AddUsedPartScreen> {
  final db = DatabaseHelper.instance;

  final newNameController = TextEditingController();
  final quantityController = TextEditingController(text: '1');
  final priceController = TextEditingController();

  List<Map<String, dynamic>> parts = [];
  int? selectedPartId;

  bool isLoading = true;
  bool isSaving = false;

  bool get isEdit => widget.usedPart != null;

  @override
  void initState() {
    super.initState();
    loadParts();
  }

  Future<void> loadParts() async {
    final data = await db.query('parts', orderBy: 'name');

    final u = widget.usedPart;
    if (u != null) {
      selectedPartId = u['part_id'] as int?;
      quantityController.text = '${u['quantity']}';
      priceController.text = num2str(u['price_at_replacement']);
    }

    if (!mounted) return;

    setState(() {
      parts = data;
      isLoading = false;
    });
  }

  Future<void> save() async {
    final newName = newNameController.text.trim();

    if (newName.isEmpty && selectedPartId == null) {
      toast(context, 'اختار قطعة أو اكتب اسمها');
      return;
    }

    final quantity = int.tryParse(digits(quantityController.text));
    final price = double.tryParse(digits(priceController.text));

    if (quantity == null || quantity <= 0 || price == null || price < 0) {
      toast(context, 'تأكد من الكمية والسعر');
      return;
    }

    setState(() => isSaving = true);

    try {
      int partId;

      if (newName.isNotEmpty) {
        final same = await db.raw(
          'SELECT id FROM parts WHERE name = ?',
          [newName],
        );

        partId = same.isNotEmpty
            ? same.first['id'] as int
            : await db.insert('parts', {'name': newName, 'price': price});
      } else {
        partId = selectedPartId!;
      }

      final data = {
        'repair_id': widget.repairId,
        'part_id': partId,
        'quantity': quantity,
        'price_at_replacement': price,
      };

      if (isEdit) {
        await db.update(
          'repair_parts',
          data,
          where: 'id = ?',
          whereArgs: [widget.usedPart!['id']],
        );
      } else {
        await db.insert('repair_parts', data);
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) toast(context, 'حدث خطأ أثناء الحفظ: $e');
    } finally {
      if (mounted) {
        setState(() => isSaving = false);
      }
    }
  }

  @override
  void dispose() {
    newNameController.dispose();
    quantityController.dispose();
    priceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: Text(isEdit ? 'تعديل القطعة' : 'إضافة قطعة غيار'),
        backgroundColor: kPrimary,
        foregroundColor: Colors.white,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (parts.isNotEmpty) ...[
                    DropdownButtonFormField<int>(
                      initialValue: selectedPartId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'اختار قطعة مسجلة',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.settings),
                      ),
                      items: parts.map((p) {
                        return DropdownMenuItem<int>(
                          value: p['id'] as int,
                          child: Text('${p['name']}'),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() => selectedPartId = value);

                        if (priceController.text.isEmpty) {
                          final part = parts.firstWhere((p) => p['id'] == value);
                          priceController.text = num2str(part['price']);
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                  ],
                  appField(
                    label: parts.isEmpty
                        ? 'اسم القطعة'
                        : 'أو اكتب قطعة جديدة (بتغلب على الاختيار)',
                    controller: newNameController,
                    icon: Icons.add_box,
                  ),
                  appField(
                    label: 'الكمية',
                    controller: quantityController,
                    icon: Icons.numbers,
                    keyboard: TextInputType.number,
                  ),
                  appField(
                    label: 'سعر الواحدة (جنيه)',
                    controller: priceController,
                    icon: Icons.attach_money,
                    keyboard: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: isSaving ? null : save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kPrimary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: isSaving
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text('حفظ', style: TextStyle(fontSize: 16)),
                  ),
                ],
              ),
            ),
    );
  }
}