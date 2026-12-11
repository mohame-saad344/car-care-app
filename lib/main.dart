import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'database/database_helper.dart';
import 'screens/add_car_screen.dart';
import 'screens/add_repair_screen.dart';
import 'screens/cars_screen.dart';
import 'screens/parts_screen.dart';
import 'screens/repairs_screen.dart';
import 'screens/workshops_screen.dart';
import 'utils.dart';
import 'package:material_ui/material_ui.dart' as material_ui;
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await DatabaseHelper.instance.database;

  runApp(const CarCareApp());
}

class CarCareApp extends StatelessWidget {
  const CarCareApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Car Care',
      locale: const Locale('ar', 'EG'),
      supportedLocales: const [
        Locale('ar', 'EG'),
        Locale('en', 'US'),
      ],
      localizationsDelegates: [
  ...material_ui.GlobalMaterialLocalizations.delegates,

  GlobalMaterialLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
],
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Roboto',
        colorScheme: ColorScheme.fromSeed(seedColor: kPrimary),
        scaffoldBackgroundColor: const Color(0xFFF5F7FA),
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int tab = 0;

  void goTo(int index) => setState(() => tab = index);

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      DashboardTab(onGo: goTo),
      const CarsScreen(),
      const RepairsScreen(),
       PartsScreen(),
       WorkshopsScreen(),
    ];

    return Scaffold(
      // الـ key بيخلي الصفحة تتحمّل من جديد كل ما تبدّل التبويب
      body: KeyedSubtree(key: ValueKey(tab), child: pages[tab]),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: tab,
        onTap: goTo,
        selectedItemColor: kPrimary,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'الرئيسية'),
          BottomNavigationBarItem(
            icon: Icon(Icons.directions_car),
            label: 'سياراتي',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.build), label: 'الصيانة'),
          BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'القطع'),
          BottomNavigationBarItem(
            icon: Icon(Icons.home_repair_service),
            label: 'الورش',
          ),
        ],
      ),
    );
  }
}

// ---------- الصفحة الرئيسية ----------
class DashboardTab extends StatefulWidget {
  const DashboardTab({super.key, required this.onGo});

  final void Function(int) onGo;

  @override
  State<DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<DashboardTab> {
  final db = DatabaseHelper.instance;

  late Future<Map<String, dynamic>> future = loadStats();

  Future<Map<String, dynamic>> loadStats() async {
    final rows = await db.raw('''
      SELECT
        (SELECT COUNT(*) FROM cars) AS cars,
        (SELECT COUNT(*) FROM repairs) AS repairs,
        (SELECT COUNT(*) FROM parts) AS parts,
        (SELECT COUNT(*) FROM workshops) AS workshops,
        IFNULL((SELECT SUM($repairTotalSql) FROM repairs r), 0) AS total,
        IFNULL((SELECT SUM($repairTotalSql) FROM repairs r WHERE r.date LIKE ?), 0) AS year_total
    ''', ['${DateTime.now().year}%']);

    final latest = await db.raw('SELECT * FROM cars ORDER BY id DESC LIMIT 1');

    return {...rows.first, 'latest': latest.isEmpty ? null : latest.first};
  }

  void refresh() => setState(() => future = loadStats());

  Future<void> addCar() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const AddCarScreen()),
    );
    refresh();
  }

  Future<void> addRepair(int? carId, int carsCount) async {
    if (carsCount == 0) {
      toast(context, 'ضيف عربية الأول');
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddRepairScreen(initialCarId: carId),
      ),
    );
    refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Car Care',
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.bold,
            color: kPrimary,
          ),
        ),
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: future,
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(child: Text('حصل خطأ: ${snap.error}'));
          }

          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final s = snap.data!;
          final latest = s['latest'] as Map<String, dynamic>?;
          final carsCount = s['cars'] as int;

          return RefreshIndicator(
            onRefresh: () async => refresh(),
            child: ListView(
              padding: const EdgeInsets.all(18),
              children: [
                const Text(
                  'أهلاً بيك 👋',
                  style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                const Text(
                  'تابع حالة عربيتك ومصاريف الصيانة',
                  style: TextStyle(color: Colors.grey, fontSize: 15),
                ),
                const SizedBox(height: 24),

                // Car card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF1769AA), Color(0xFF103D68)],
                    ),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.directions_car,
                              color: Colors.white, size: 32),
                          Spacer(),
                          Text('سيارتي',
                              style: TextStyle(color: Colors.white70)),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Text(
                        latest == null
                            ? 'لم تضف سيارة بعد'
                            : '${latest['name']} ${latest['model'] ?? ''}'
                                .trim(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        latest == null
                            ? 'أضف سيارتك لتبدأ متابعة الصيانة'
                            : 'العداد: ${money(latest['kilometers'])} كم',
                        style: const TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(height: 18),
                      ElevatedButton.icon(
                        onPressed: latest == null
                            ? addCar
                            : () => addRepair(latest['id'] as int, carsCount),
                        icon: Icon(latest == null ? Icons.add : Icons.build),
                        label: Text(
                          latest == null ? 'إضافة سيارة' : 'تسجيل صيانة',
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: kPrimary,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // إجمالي المصاريف
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'إجمالي اللي دفعته',
                        style: TextStyle(color: Colors.grey),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${money(s['total'])} جنيه',
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: kPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'السنة دي: ${money(s['year_total'])} جنيه',
                        style: const TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                const Text(
                  'ملخص الصيانة',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 15),

                Row(
                  children: [
                    Expanded(
                      child: _SummaryCard(
                        title: 'السيارات',
                        count: '${s['cars']}',
                        icon: Icons.directions_car,
                        color: Colors.blue,
                        onTap: () => widget.onGo(1),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _SummaryCard(
                        title: 'عمليات الصيانة',
                        count: '${s['repairs']}',
                        icon: Icons.build,
                        color: Colors.orange,
                        onTap: () => widget.onGo(2),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: _SummaryCard(
                        title: 'قطع الغيار',
                        count: '${s['parts']}',
                        icon: Icons.settings,
                        color: Colors.green,
                        onTap: () => widget.onGo(3),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _SummaryCard(
                        title: 'مراكز الصيانة',
                        count: '${s['workshops']}',
                        icon: Icons.home_repair_service,
                        color: Colors.purple,
                        onTap: () => widget.onGo(4),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 28),

                const Text(
                  'الخدمات السريعة',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 15),

                _QuickAction(
                  title: 'إضافة عملية صيانة',
                  subtitle: 'سجل صيانة جديدة لسيارتك',
                  icon: Icons.add_circle_outline,
                  onTap: () => addRepair(null, carsCount),
                ),
                _QuickAction(
                  title: 'سجل الصيانة',
                  subtitle: 'راجع عمليات الصيانة السابقة',
                  icon: Icons.history,
                  onTap: () => widget.onGo(2),
                ),
                _QuickAction(
                  title: 'مراكز الصيانة',
                  subtitle: 'إدارة بيانات الورش ومراكز الخدمة',
                  icon: Icons.home_repair_service,
                  onTap: () => widget.onGo(4),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// Summary Card
class _SummaryCard extends StatelessWidget {
  final String title;
  final String count;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _SummaryCard({
    required this.title,
    required this.count,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 14),
            Text(
              count,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 5),
            Text(title, style: const TextStyle(color: Colors.grey)),
          ],
        ),
      ),
    );
  }
}

// Quick Action
class _QuickAction extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const _QuickAction({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFE8F2FC),
          child: Icon(icon, color: kPrimary),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      ),
    );
  }
}