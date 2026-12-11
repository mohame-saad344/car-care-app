import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../utils.dart';

class PartsScreen extends StatefulWidget {
  const PartsScreen({super.key});

  @override
  State<PartsScreen> createState() => _PartsScreenState();
}

class _PartsScreenState extends State<PartsScreen> {
  final db = DatabaseHelper.instance;

  List<Map<String, dynamic>> parts = [];
  bool isLoading = true;
  String searchText = '';

  @override
  void initState() {
    super.initState();
    loadParts();
  }

  Future<void> loadParts() async {
    final data = await db.raw('''
      SELECT p.*,
        (SELECT COUNT(*) FROM repair_parts WHERE part_id = p.id) AS uses
      FROM parts p
      ORDER BY p.name
    ''');

    if (!mounted) return;

    setState(() {
      parts = data;
      isLoading = false;
    });
  }

  List<Map<String, dynamic>> get filtered {
    final search = searchText.trim().toLowerCase();
    if (search.isEmpty) return parts;

    return parts
        .where((p) => '${p['name']}'.toLowerCase().contains(search))
        .toList();
  }

  Future<void> openForm([Map<String, dynamic>? part]) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => AddPartScreen(part: part)),
    );

    if (result == true) await loadParts();
  }

  Future<void> openHistory(Map<String, dynamic> part) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => PartHistoryScreen(part: part)),
    );
  }

  Future<void> deletePart(Map<String, dynamic> part) async {
    if ((part['uses'] as int? ?? 0) > 0) {
      toast(context, 'القطعة مستخدمة في صيانة، امسحها من الصيانة الأول');
      return;
    }

    final confirm = await confirmDelete(
      context,
      'حذف ${part['name']}؟',
      'مش هتقدر ترجع البيانات بعد الحذف.',
    );

    if (!confirm) return;

    await db.delete('parts', where: 'id = ?', whereArgs: [part['id']]);
    await loadParts();
  }

  @override
  Widget build(BuildContext context) {
    final displayed = filtered;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('قطع الغيار'),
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
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: TextField(
                    onChanged: (v) => setState(() => searchText = v),
                    decoration: InputDecoration(
                      hintText: 'ابحث عن قطعة...',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: displayed.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.settings_outlined,
                                  size: 72, color: Colors.grey),
                              const SizedBox(height: 12),
                              Text(
                                searchText.isEmpty
                                    ? 'لا توجد قطع غيار حتى الآن'
                                    : 'لا توجد نتائج للبحث',
                                style: const TextStyle(fontSize: 16),
                              ),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: loadParts,
                          child: ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
                            itemCount: displayed.length,
                            itemBuilder: (context, index) {
                              final p = displayed[index];

                              return Card(
                                margin: const EdgeInsets.only(bottom: 12),
                                child: ListTile(
                                  onTap: () => openHistory(p),
                                  leading: const CircleAvatar(
                                    backgroundColor: Color(0xFFE3F2FD),
                                    child: Icon(Icons.settings, color: kPrimary),
                                  ),
                                  title: Text(
                                    '${p['name']}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  subtitle: Text(
                                    'اتغيرت ${p['uses']} مرة',
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        '${money(p['price'])} ج',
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
                                            deletePart(p);
                                          }
                                        },
                                        itemBuilder: (_) => const [
                                          PopupMenuItem(
                                            value: 'edit',
                                            child: Text('تعديل'),
                                          ),
                                          PopupMenuItem(
                                            value: 'delete',
                                            child: Text('حذف'),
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
              ],
            ),
    );
  }
}

// ---------- إضافة / تعديل قطعة ----------
class AddPartScreen extends StatefulWidget {
  const AddPartScreen({super.key, this.part});

  final Map<String, dynamic>? part;

  @override
  State<AddPartScreen> createState() => _AddPartScreenState();
}

class _AddPartScreenState extends State<AddPartScreen> {
  final nameController = TextEditingController();
  final priceController = TextEditingController();

  bool isSaving = false;

  bool get isEdit => widget.part != null;

  @override
  void initState() {
    super.initState();

    final p = widget.part;
    if (p != null) {
      nameController.text = '${p['name']}';
      priceController.text = num2str(p['price']);
    }
  }

  Future<void> save() async {
    final name = nameController.text.trim();
    final price = double.tryParse(digits(priceController.text));

    if (name.isEmpty) {
      toast(context, 'من فضلك اكتب اسم القطعة');
      return;
    }

    if (price == null || price < 0) {
      toast(context, 'اكتب سعر صحيح');
      return;
    }

    setState(() => isSaving = true);

    try {
      final db = DatabaseHelper.instance;
      final data = {'name': name, 'price': price};

      if (isEdit) {
        await db.update(
          'parts',
          data,
          where: 'id = ?',
          whereArgs: [widget.part!['id']],
        );
      } else {
        await db.insert('parts', data);
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) toast(context, 'حدث خطأ أثناء الحفظ: $e');
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    priceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: Text(isEdit ? 'تعديل القطعة' : 'إضافة قطعة'),
        backgroundColor: kPrimary,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            appField(
              label: 'اسم القطعة',
              controller: nameController,
              icon: Icons.settings,
            ),
            appField(
              label: 'السعر (جنيه)',
              controller: priceController,
              icon: Icons.attach_money,
              keyboard: const TextInputType.numberWithOptions(decimal: true),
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
                  : const Text('حفظ القطعة', style: TextStyle(fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------- كل مرة اتغيرت فيها القطعة ----------
class PartHistoryScreen extends StatefulWidget {
  const PartHistoryScreen({super.key, required this.part});

  final Map<String, dynamic> part;

  @override
  State<PartHistoryScreen> createState() => _PartHistoryScreenState();
}

class _PartHistoryScreenState extends State<PartHistoryScreen> {
  final db = DatabaseHelper.instance;

  List<Map<String, dynamic>> rows = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final data = await db.raw('''
      SELECT x.quantity, x.price_at_replacement,
             x.quantity * x.price_at_replacement AS total,
             r.date, c.name AS car_name, w.name AS workshop_name
      FROM repair_parts x
      JOIN repairs r ON r.id = x.repair_id
      JOIN cars c ON c.id = r.car_id
      LEFT JOIN workshops w ON w.id = r.workshop_id
      WHERE x.part_id = ?
      ORDER BY r.date DESC
    ''', [widget.part['id']]);

    if (!mounted) return;

    setState(() {
      rows = data;
      isLoading = false;
    });
  }

  num get total =>
      rows.fold<num>(0, (sum, r) => sum + ((r['total'] as num?) ?? 0));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: Text('تغييرات ${widget.part['name']}'),
        backgroundColor: kPrimary,
        foregroundColor: Colors.white,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : rows.isEmpty
              ? const Center(child: Text('القطعة دي لسه ما اتغيرتش'))
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'إجمالي اللي دفعته: ${money(total)} جنيه',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        itemCount: rows.length,
                        itemBuilder: (context, index) {
                          final r = rows[index];

                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: ListTile(
                              title: Text(
                                '${r['car_name']}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(
                                '${dateOnly(r['date'])}، الكمية ${r['quantity']}'
                                '${r['workshop_name'] == null ? '' : '، ${r['workshop_name']}'}',
                              ),
                              trailing: Text(
                                '${money(r['total'])} ج',
                                style: const TextStyle(
                                  color: kPrimary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
    );
  }
}