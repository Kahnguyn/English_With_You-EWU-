import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nhom4_ewu/app.dart';

void main() {
  testWidgets('opens on Hôm nay and switches between the 5 tabs', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: EwuApp()));

    expect(find.byType(NavigationDestination), findsNWidgets(5));
    expect(find.text('Hôm nay – đang xây dựng'), findsOneWidget);

    for (final (icon, label) in [
      (Icons.style, 'Từ vựng'),
      (Icons.menu_book, 'Ngữ pháp'),
      (Icons.insights, 'Tiến độ'),
      (Icons.person, 'Tài khoản'),
    ]) {
      await tester.tap(find.byIcon(icon));
      await tester.pumpAndSettle();
      expect(find.text('$label – đang xây dựng'), findsOneWidget);
    }
  });
}
