
import 'package:material_ui/material_ui.dart';
import '../database/database_helper.dart';

class AddCarScreen extends StatefulWidget {
  const AddCarScreen({super.key});

  @override
  State<AddCarScreen> createState() => _AddCarScreenState();
}

class _AddCarScreenState extends State<AddCarScreen> {
  final _formKey = GlobalKey<FormState>();

  final nameController = TextEditingController();
  final modelController = TextEditingController();
  final yearController = TextEditingController();
  final plateController = TextEditingController();
  final kilometersController = TextEditingController();

  bool isSaving = false;

  Future<void> saveCar() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => isSaving = true);

    try {
      final db = await DatabaseHelper.instance.database;

      await db.insert('cars', {
        'name': nameController.text.trim(),
        'model': modelController.text.trim(),
        'year': int.parse(yearController.text),
        'plate_number': plateController.text.trim(),
        'kilometers': int.parse(kilometersController.text),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تمت إضافة السيارة بنجاح'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('حدث خطأ: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => isSaving = false);
      }
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    modelController.dispose();
    yearController.dispose();
    plateController.dispose();
    kilometersController.dispose();
    super.dispose();
  }

  Widget buildField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    bool number = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        keyboardType:
            number ? TextInputType.number : TextInputType.text,
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return 'من فضلك أدخل $label';
          }

          if (number && int.tryParse(value) == null) {
            return 'أدخل رقم صحيح';
          }

          return null;
        },
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F7FA),
        appBar: AppBar(
          title: const Text('إضافة سيارة'),
          backgroundColor: Colors.white,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'بيانات السيارة',
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'أدخل بيانات سيارتك لحفظها ومتابعة صيانتها',
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 25),

                buildField(
                  label: 'اسم السيارة',
                  controller: nameController,
                  icon: Icons.directions_car,
                ),
                buildField(
                  label: 'الموديل',
                  controller: modelController,
                  icon: Icons.car_repair,
                ),
                buildField(
                  label: 'سنة الصنع',
                  controller: yearController,
                  icon: Icons.calendar_today,
                  number: true,
                ),
                buildField(
                  label: 'رقم اللوحة',
                  controller: plateController,
                  icon: Icons.confirmation_number,
                ),
                buildField(
                  label: 'عدد الكيلومترات',
                  controller: kilometersController,
                  icon: Icons.speed,
                  number: true,
                ),

                const SizedBox(height: 10),

                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton.icon(
                    onPressed: isSaving ? null : saveCar,
                    icon: const Icon(Icons.save),
                    label: Text(
                      isSaving ? 'جاري الحفظ...' : 'حفظ السيارة',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1769AA),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
