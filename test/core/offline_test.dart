import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nhom4_ewu/core/supabase/timeout_http_client.dart';
import 'package:nhom4_ewu/core/utils/no_auto_retry.dart';
import 'package:nhom4_ewu/core/widgets/async_view.dart';
import 'package:nhom4_ewu/features/account/data/profile_repository.dart';
import 'package:nhom4_ewu/features/account/providers/profile_provider.dart';
import 'package:nhom4_ewu/features/auth/providers/auth_providers.dart';

// Provider giả: lần nào tải cũng báo lỗi, giống như khi điện thoại mất mạng.
final brokenProvider = FutureProvider<String>((ref) async {
  throw Exception('mất mạng');
});

// Màn hình nhỏ chỉ để thử: đọc provider ở trên và hiện bằng AsyncView như các màn hình thật.
class BrokenScreen extends ConsumerWidget {
  const BrokenScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AsyncView<String>(
      value: ref.watch(brokenProvider),
      onRetry: () => ref.invalidate(brokenProvider),
      builder: (String text) => Text(text),
    );
  }
}

// Kho hồ sơ giả: bật [offline] thì báo lỗi, tắt thì trả về hồ sơ.
class FakeProfileRepository implements ProfileRepository {
  bool offline = true;

  @override
  Future<Profile> fetch(String userId) async {
    if (offline) {
      throw Exception('mất mạng');
    }
    return Profile(id: userId, displayName: 'An', role: 'learner');
  }

  @override
  Future<void> updateDisplayName(String userId, String displayName) async {}
}

void main() {
  testWidgets('mất mạng: hiện lỗi sớm chứ không quay vòng tải mãi', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        retry: noAutoRetry, // giống hệt main.dart
        child: MaterialApp(home: BrokenScreen()),
      ),
    );

    // Chờ 2 giây. Người dùng phải thấy nút "Thử lại" rồi.
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Thử lại'), findsOneWidget);
  });

  test('máy chủ không trả lời: báo lỗi TimeoutException thay vì chờ mãi', () async {
    // Máy chủ giả này không bao giờ trả lời, vì Completer không bao giờ hoàn thành.
    final http.Client silentServer = MockClient((http.Request request) {
      return Completer<http.Response>().future;
    });
    final TimeoutHttpClient client = TimeoutHttpClient(
      innerClient: silentServer,
      timeLimit: const Duration(milliseconds: 50),
    );

    await expectLater(client.get(Uri.parse('https://example.test')), throwsA(isA<TimeoutException>()));
  });

  test('máy chủ trả lời bình thường: nội dung và mã trạng thái giữ nguyên', () async {
    final http.Client normalServer = MockClient((http.Request request) async {
      return http.Response('xin chao', 201, headers: {'x-test': 'co'});
    });
    final TimeoutHttpClient client = TimeoutHttpClient(innerClient: normalServer);

    final http.Response response = await client.get(Uri.parse('https://example.test'));
    expect(response.body, 'xin chao');
    expect(response.statusCode, 201);
    expect(response.headers['x-test'], 'co');
  });

  testWidgets('mở app lúc mất mạng: có mạng lại thì "Thử lại" tải được cả hồ sơ', (WidgetTester tester) async {
    final FakeProfileRepository repository = FakeProfileRepository();
    late WidgetRef screenRef;

    await tester.pumpWidget(
      ProviderScope(
        retry: noAutoRetry,
        overrides: [
          currentUserIdProvider.overrideWithValue('u1'),
          profileRepositoryProvider.overrideWithValue(repository),
        ],
        child: Consumer(
          builder: (BuildContext context, WidgetRef ref, Widget? child) {
            screenRef = ref;
            ref.watch(profileProvider);
            return const SizedBox();
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(screenRef.read(profileProvider).hasError, isTrue);

    repository.offline = false;
    reloadProfileIfFailed(screenRef);
    await tester.pumpAndSettle();
    expect(screenRef.read(profileProvider).value?.displayName, 'An');
  });
}
