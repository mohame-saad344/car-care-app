import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../utils.dart';
import 'add_workshop_screen.dart';
import 'repairs_screen.dart';

class WorkshopsScreen extends StatefulWidget {
  const WorkshopsScreen({super.key});

  @override
  State<WorkshopsScreen> createState() => _WorkshopsScreenState();
}

class _WorkshopsScreenState extends State<WorkshopsScreen> {
  final db = DatabaseHelper.instance;

  List<Map<String, dynamic>> workshops = [];
  bool isLoading = true;
  String searchText = '';

  @override
  void initState() {
    super.initState();
    loadWorkshops();
  }

  Future<void> loadWorkshops() async {
    final data = await db.raw('''
      SELECT w.*,
        (SELECT COUNT(*) FROM repairs WHERE workshop_id = w.id) AS repairs_count,
        IFNULL((SELECT SUM($repairTotalSql) FROM repairs r WHERE r.workshop_id = w.id), 0) AS spent
      FROM workshops w
      ORDER BY w.name
    ''');

    if (!mounted) return;

    setState(() {
      workshops = data;
      isLoading = false;
    });
  }

  List<Map<String, dynamic>> get filtered {
    final search = searchText.trim().toLowerCase();
    if (search.isEmpty) return workshops;

    return workshops.where((w) {
      final text = '${w['name']} ${w['phone']} ${w['address']}'.toLowerCase();
      return text.contains(search);
    }).toList();
  }

  Future<void> openForm([Map<String, dynamic>? workshop]) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddWorkshopScreen(workshop: workshop),
      ),
    );

    if (result == true) await loadWorkshops();
  }

  Future<void> openRepairs(Map<String, dynamic> workshop) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => RepairsScreen(
          workshopId: workshop['id'] as int,
          title: '${workshop['name']}',
        ),
      ),
    );

    await loadWorkshops();
  }

  Future<void> deleteWorkshop(Map<String, dynamic> workshop) async {
    final confirm = await confirmDelete(
      context,
      'حذف ${workshop['name']}؟',
      'الصيانات المسجلة عليها هتفضل موجودة بدون ورشة.',
    );

    if (!confirm) return;

    await db.deleteWorkshop(workshop['id'] as int);
    await loadWorkshops();
  }

  @override
  Widget build(BuildContext context) {
    final displayed = filtered;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('الورش'),
        backgroundColor: kPrimary,
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => openForm(),
        backgroundColor: kPrimary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('إضافة ورشة'),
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
                      hintText: 'ابحث عن ورشة...',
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
                              const Icon(Icons.home_repair_service_outlined,
                                  size: 72, color: Colors.grey),
                              const SizedBox(height: 12),
                              Text(
                                searchText.isEmpty
                                    ? 'لا توجد ورش حتى الآن'
                                    : 'لا توجد نتائج للبحث',
                                style: const TextStyle(fontSize: 16),
                              ),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: loadWorkshops,
                          child: ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
                            itemCount: displayed.length,
                            itemBuilder: (context, index) {
                              final w = displayed[index];
                              final phone = '${w['phone'] ?? ''}'.trim();
                              final address = '${w['address'] ?? ''}'.trim();

                              return Card(
                                margin: const EdgeInsets.only(bottom: 12),
                                child: ListTile(
                                  onTap: () => openRepairs(w),
                                  contentPadding: const EdgeInsets.all(14),
                                  leading: const CircleAvatar(
                                    backgroundColor: Color(0xFFE3F2FD),
                                    child: Icon(
                                      Icons.home_repair_service,
                                      color: kPrimary,
                                    ),
                                  ),
                                  title: Text(
                                    '${w['name']}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      if (phone.isNotEmpty) Text(phone),
                                      if (address.isNotEmpty) Text(address),
                                      Text(
                                        '${w['repairs_count']} صيانة، ${money(w['spent'])} جنيه',
                                      ),
                                    ],
                                  ),
                                  trailing: PopupMenuButton<String>(
                                    onSelected: (value) {
                                      if (value == 'edit') {
                                        openForm(w);
                                      } else {
                                        deleteWorkshop(w);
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