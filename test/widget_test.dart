
import 'package:flutter_test/flutter_test.dart';
import 'package:my_project/main.dart';

void main() {
  testWidgets('Car Care app test', (WidgetTester tester) async {
    await tester.pumpWidget(const CarCareApp());
  });
}

