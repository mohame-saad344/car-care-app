import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../utils.dart';

class AddRepairScreen extends StatefulWidget {
  const AddRepairScreen({
    super.key,
    this.repair,
    this.initialCarId,
    this.initialWorkshopId,
  });

  final Map<String, dynamic>? repair;
  final int? initialCarId;
  final int? initialWorkshopId;

  @override
  State<AddRepairScreen> createState() => _AddRepairScreenState();
}

class _AddRepairScreenState extends State<AddRepairScreen> {
  final db = DatabaseHelper.instance;

  final descriptionController = TextEditingController();
  final laborCostController = TextEditingController();
  final kilometersController = TextEditingController();

  List<Map<String, dynamic>> cars = [];
  List<Map<String, dynamic>> workshops = [];

  int? selectedCarId;
  int? selectedWorkshopId;
  DateTime selectedDate = DateTime.now();

  bool isLoading = true;
  bool isSaving = false;

  bool get isEdit => widget.repair != null;

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    final carsData = await db.query('cars', orderBy: 'name');
    final workshopsData = await db.query('workshops', orderBy: 'name');

    final r = widget.repair;
    if (r != null) {
      selectedCarId = r['car_id'] as int?;
      selectedWorkshopId = r['workshop_id'] as int?;
      selectedDate = DateTime.tryParse('${r['date']}') ?? DateTime.now();
      descriptionController.text = '${r['description'] ?? ''}';
      laborCostController.text = num2str(r['labor_cost']);
      kilometersController.text =
          r['kilometers'] == null ? '' : '${r['kilometers']}';
    } else {
      selectedCarId = widget.initialCarId;
      selectedWorkshopId = widget.initialWorkshopId;
    }

    if (!mounted) return;

    setState(() {
      cars = carsData;
      workshops = workshopsData;
      isLoading = false;
    });
  }

  Future<void> chooseDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (date != null) {
      setState(() => selectedDate = date);
    }
  }

  Future<void> saveRepair() async {
    if (selectedCarId == null) {
      toast(context, 'من فضلك اختار السيارة');
      return;
    }

    if (descriptionController.text.trim().isEmpty) {
      toast(context, 'من فضلك اكتب وصف الصيانة');
      return;
    }

    final laborText = digits(laborCostController.text);
    final laborCost = laborText.isEmpty ? 0.0 : double.tryParse(laborText);

    final kmText = digits(kilometersController.text);
    final kilometers = kmText.isEmpty ? null : int.tryParse(kmText);

    if (laborCost == null ||
        laborCost < 0 ||
        (kmText.isNotEmpty && (kilometers == null || kilometers < 0))) {
      toast(context, 'تأكد من صحة التكلفة وعدد الكيلومترات');
      return;
    }

    setState(() => isSaving = true);

    try {
      final data = {
        'car_id': selectedCarId,
        'workshop_id': selectedWorkshopId,
        'date': selectedDate.toIso8601String().substring(0, 10),
        'description': descriptionController.text.trim(),
        'labor_cost': laborCost,
        'kilometers': kilometers,
      };

      if (isEdit) {
        await db.update(
          'repairs',
          data,
          where: 'id = ?',
          whereArgs: [widget.repair!['id']],
        );
      } else {
        await db.insert('repairs', data);
      }

      if (kilometers != null) {
        await db.raiseCarKilometers(selectedCarId!, kilometers);
      }

      if (!mounted) return;

      toast(context, 'تم حفظ الصيانة بنجاح');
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
    descriptionController.dispose();
    laborCostController.dispose();
    kilometersController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: Text(isEdit ? 'تعديل الصيانة' : 'إضافة صيانة جديدة'),
        backgroundColor: kPrimary,
        foregroundColor: Colors.white,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : cars.isEmpty
              ? const Center(
                  child: Text('لا توجد سيارات. أضف سيارة أولاً.'),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DropdownButtonFormField<int>(
                        initialValue: selectedCarId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'اختر السيارة',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.directions_car),
                        ),
                        items: cars.map((car) {
                          return DropdownMenuItem<int>(
                            value: car['id'] as int,
                            child: Text('${car['name']} ${car['model'] ?? ''}'),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() => selectedCarId = value);
                        },
                      ),
                      const SizedBox(height: 18),
                      DropdownButtonFormField<int?>(
                        initialValue: selectedWorkshopId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'الورشة (اختياري)',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.home_repair_service),
                        ),
                        items: [
                          const DropdownMenuItem<int?>(
                            value: null,
                            child: Text('بدون'),
                          ),
                          ...workshops.map((workshop) {
                            return DropdownMenuItem<int?>(
                              value: workshop['id'] as int,
                              child: Text(workshop['name'].toString()),
                            );
                          }),
                        ],
                        onChanged: (value) {
                          setState(() => selectedWorkshopId = value);
                        },
                      ),
                      const SizedBox(height: 18),
                      OutlinedButton.icon(
                        onPressed: chooseDate,
                        icon: const Icon(Icons.calendar_month),
                        label: Text(
                          'تاريخ الصيانة: ${selectedDate.day}/${selectedDate.month}/${selectedDate.year}',
                        ),
                      ),
                      const SizedBox(height: 18),
                      TextField(
                        controller: descriptionController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'وصف الصيانة',
                          hintText: 'مثال: تغيير زيت المحرك',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.description),
                        ),
                      ),
                      const SizedBox(height: 18),
                      TextField(
                        controller: laborCostController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'تكلفة المصنعية (جنيه)',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.attach_money),
                        ),
                      ),
                      const SizedBox(height: 18),
                      TextField(
                        controller: kilometersController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'عداد الكيلومترات (اختياري)',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.speed),
                        ),
                      ),
                      const SizedBox(height: 28),
                      ElevatedButton(
                        onPressed: isSaving ? null : saveRepair,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kPrimary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: isSaving
                            ? const CircularProgressIndicator(
                                color: Colors.white,
                              )
                            : const Text(
                                'حفظ الصيانة',
                                style: TextStyle(fontSize: 16),
                              ),
                      ),
                    ],
                  ),
                ),
    );
  }
}