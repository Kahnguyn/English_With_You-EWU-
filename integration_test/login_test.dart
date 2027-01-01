import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:nhom4_ewu/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('mở app thì thấy màn đăng nhập', (tester) async {
    await app.main();
    await tester.pumpAndSettle();
    expect(find.text('Đăng nhập'), findsWidgets);
  });
}
