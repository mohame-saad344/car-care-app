


import 'package:material_ui/material_ui.dart';
import '../database/database_helper.dart';
import 'add_car_screen.dart';

class CarsScreen extends StatefulWidget {
  const CarsScreen({super.key});

  @override
  State<CarsScreen> createState() => _CarsScreenState();
}

class _CarsScreenState extends State<CarsScreen> {
  List<Map<String, dynamic>> cars = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadCars();
  }

  Future<void> loadCars() async {
    try {
      final db = await DatabaseHelper.instance.database;
      final result = await db.query('cars', orderBy: 'id DESC');

      if (!mounted) return;

      setState(() {
        cars = result;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('حدث خطأ أثناء تحميل السيارات: $e')),
      );
    }
  }

  Future<void> openAddCar() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const AddCarScreen(),
      ),
    );

    loadCars();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F7FA),
        appBar: AppBar(
          title: const Text(
            'سياراتي',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          backgroundColor: Colors.white,
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: openAddCar,
          backgroundColor: const Color(0xFF1769AA),
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add),
          label: const Text('إضافة سيارة'),
        ),
        body: isLoading
            ? const Center(child: CircularProgressIndicator())
            : cars.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.directions_car_outlined,
                          size: 85,
                          color: Colors.grey,
                        ),
                        const SizedBox(height: 15),
                        const Text(
                          'لا توجد سيارات حتى الآن',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'أضف سيارتك لتبدأ متابعة صيانتها',
                          style: TextStyle(color: Colors.grey),
                        ),
                        const SizedBox(height: 20),
                        ElevatedButton.icon(
                          onPressed: openAddCar,
                          icon: const Icon(Icons.add),
                          label: const Text('إضافة سيارة'),
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: loadCars,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: cars.length,
                      itemBuilder: (context, index) {
                        final car = cars[index];

                        return Card(
                          color: Colors.white,
                          elevation: 1,
                          margin: const EdgeInsets.only(bottom: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(13),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFE8F2FC),
                                        borderRadius:
                                            BorderRadius.circular(14),
                                      ),
                                      child: const Icon(
                                        Icons.directions_car,
                                        color: Color(0xFF1769AA),
                                        size: 30,
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${car['name']}',
                                            style: const TextStyle(
                                              fontSize: 19,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          Text(
                                            '${car['model']}',
                                            style: const TextStyle(
                                              color: Colors.grey,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      '${car['year']}',
                                      style: const TextStyle(
                                        color: Color(0xFF1769AA),
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                const Divider(height: 28),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.confirmation_number_outlined,
                                      color: Colors.grey,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'رقم اللوحة: ${car['plate_number']}',
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.speed,
                                      color: Colors.grey,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'الكيلومترات: ${car['kilometers']} كم',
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
    );
  }
}
