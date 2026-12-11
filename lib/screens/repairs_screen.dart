import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../utils.dart';
import 'add_repair_screen.dart';
import 'repair_details_screen.dart';

class RepairsScreen extends StatefulWidget {
  const RepairsScreen({
    super.key,
    this.carId,
    this.workshopId,
    this.title,
  });

  final int? carId;
  final int? workshopId;
  final String? title;

  @override
  State<RepairsScreen> createState() => _RepairsScreenState();
}

class _RepairsScreenState extends State<RepairsScreen> {
  final db = DatabaseHelper.instance;
  final searchController = TextEditingController();

  List<Map<String, dynamic>> repairs = [];

  bool isLoading = true;
  String searchText = '';

  @override
  void initState() {
    super.initState();
    loadRepairs();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> loadRepairs() async {
    final filterId = widget.carId ?? widget.workshopId;
    final where = widget.carId != null
        ? 'WHERE r.car_id = ?'
        : widget.workshopId != null
            ? 'WHERE r.workshop_id = ?'
            : '';

    final data = await db.raw('''
      SELECT r.*,
             c.name AS car_name,
             c.model AS car_model,
             w.name AS workshop_name,
             $repairTotalSql AS total
      FROM repairs r
      LEFT JOIN cars c ON c.id = r.car_id
      LEFT JOIN workshops w ON w.id = r.workshop_id
      $where
      ORDER BY r.date DESC, r.id DESC
    ''', filterId == null ? null : [filterId]);

    if (!mounted) return;

    setState(() {
      repairs = data;
      isLoading = false;
    });
  }

  String carName(Map<String, dynamic> repair) {
    final name = repair['car_name'];
    if (name == null) return 'سيارة غير موجودة';
    return '$name ${repair['car_model'] ?? ''}'.trim();
  }

  List<Map<String, dynamic>> get filteredRepairs {
    final search = searchText.trim().toLowerCase();
    if (search.isEmpty) return repairs;

    return repairs.where((repair) {
      final text = [
        carName(repair),
        repair['description'] ?? '',
        repair['date'],
        repair['workshop_name'] ?? '',
      ].join(' ').toLowerCase();

      return text.contains(search);
    }).toList();
  }

  Future<void> openForm([Map<String, dynamic>? repair]) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddRepairScreen(
          repair: repair,
          initialCarId: widget.carId,
          initialWorkshopId: widget.workshopId,
        ),
      ),
    );

    if (result == true) {
      await loadRepairs();
    }
  }

  Future<void> openDetails(Map<String, dynamic> repair) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => RepairDetailsScreen(repair: repair),
      ),
    );

    await loadRepairs();
  }

  Future<void> deleteRepair(Map<String, dynamic> repair) async {
    final confirm = await confirmDelete(
      context,
      'حذف الصيانة',
      'هيتم حذف الصيانة وقطع الغيار المسجلة فيها. مش هتقدر ترجع البيانات.',
    );

    if (!confirm) return;

    await db.deleteRepair(repair['id'] as int);
    await loadRepairs();

    if (!mounted) return;
    toast(context, 'تم حذف الصيانة');
  }

  @override
  Widget build(BuildContext context) {
    final displayedRepairs = filteredRepairs;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: Text(widget.title ?? 'سجل الصيانة'),
        backgroundColor: kPrimary,
        foregroundColor: Colors.white,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: TextField(
                    controller: searchController,
                    onChanged: (value) => setState(() => searchText = value),
                    decoration: InputDecoration(
                      hintText: 'ابحث عن سيارة أو صيانة أو ورشة أو تاريخ...',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: Colors.white,
                      suffixIcon: searchText.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                searchController.clear();
                                setState(() => searchText = '');
                              },
                              icon: const Icon(Icons.close),
                            )
                          : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: displayedRepairs.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.build_outlined,
                                  size: 72, color: Colors.grey),
                              const SizedBox(height: 12),
                              Text(
                                searchText.isEmpty
                                    ? 'لا توجد عمليات صيانة حتى الآن'
                                    : 'لا توجد نتائج للبحث',
                                style: const TextStyle(fontSize: 16),
                              ),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: loadRepairs,
                          child: ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
                            itemCount: displayedRepairs.length,
                            itemBuilder: (context, index) {
                              final repair = displayedRepairs[index];

                              return Card(
                                margin: const EdgeInsets.only(bottom: 14),
                                elevation: 2,
                                child: ListTile(
                                  onTap: () => openDetails(repair),
                                  contentPadding: const EdgeInsets.all(14),
                                  leading: const CircleAvatar(
                                    backgroundColor: Color(0xFFE3F2FD),
                                    child: Icon(Icons.build, color: kPrimary),
                                  ),
                                  title: Text(
                                    carName(repair),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  subtitle: Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(repair['description'] ?? ''),
                                        const SizedBox(height: 6),
                                        Text(
                                          'التاريخ: ${dateOnly(repair['date'])}',
                                        ),
                                        if (repair['workshop_name'] != null)
                                          Text(
                                            'الورشة: ${repair['workshop_name']}',
                                          ),
                                        if (repair['kilometers'] != null)
                                          Text(
                                            'العداد: ${repair['kilometers']} كم',
                                          ),
                                      ],
                                    ),
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        '${money(repair['total'])} ج',
                                        style: const TextStyle(
                                          color: kPrimary,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      PopupMenuButton<String>(
                                        onSelected: (value) {
                                          if (value == 'edit') {
                                            openForm(repair);
                                          } else {
                                            deleteRepair(repair);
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => openForm(),
        backgroundColor: kPrimary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('إضافة صيانة'),
      ),
    );
  }
}