import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../utils.dart';

class AddWorkshopScreen extends StatefulWidget {
  const AddWorkshopScreen({super.key, this.workshop});

  final Map<String, dynamic>? workshop;

  @override
  State<AddWorkshopScreen> createState() => _AddWorkshopScreenState();
}

class _AddWorkshopScreenState extends State<AddWorkshopScreen> {
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final addressController = TextEditingController();

  bool isSaving = false;

  bool get isEdit => widget.workshop != null;

  @override
  void initState() {
    super.initState();

    final w = widget.workshop;
    if (w != null) {
      nameController.text = '${w['name'] ?? ''}';
      phoneController.text = '${w['phone'] ?? ''}';
      addressController.text = '${w['address'] ?? ''}';
    }
  }

  Future<void> save() async {
    if (nameController.text.trim().isEmpty) {
      toast(context, 'من فضلك اكتب اسم الورشة');
      return;
    }

    setState(() => isSaving = true);

    try {
      final db = DatabaseHelper.instance;

      final data = {
        'name': nameController.text.trim(),
        'phone': digits(phoneController.text),
        'address': addressController.text.trim(),
      };

      if (isEdit) {
        await db.update(
          'workshops',
          data,
          where: 'id = ?',
          whereArgs: [widget.workshop!['id']],
        );
      } else {
        await db.insert('workshops', data);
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
    phoneController.dispose();
    addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: Text(isEdit ? 'تعديل الورشة' : 'إضافة ورشة'),
        backgroundColor: kPrimary,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            appField(
              label: 'اسم الورشة',
              controller: nameController,
              icon: Icons.home_repair_service,
            ),
            appField(
              label: 'التليفون',
              controller: phoneController,
              icon: Icons.phone,
              keyboard: TextInputType.phone,
            ),
            appField(
              label: 'العنوان',
              controller: addressController,
              icon: Icons.location_on,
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
                  : const Text('حفظ الورشة', style: TextStyle(fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }
}