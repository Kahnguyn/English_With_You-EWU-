import 'package:http/http.dart' as http;

/// Thời gian chờ tối đa cho một lần gọi lên máy chủ.
const Duration networkTimeout = Duration(seconds: 12);

/// "Người đưa thư" của app: mọi yêu cầu gửi lên Supabase đều đi qua lớp này.
///
/// VÌ SAO CẦN LỚP NÀY?
/// Khi bật chế độ máy bay thì điện thoại báo lỗi ngay, không sao cả.
/// Nhưng khi wifi vẫn bắt được mà không có Internet (wifi quán cà phê, thang máy...),
/// yêu cầu gửi đi sẽ không có ai trả lời và app chờ mãi, vòng tải quay mãi.
///
/// CÁCH SỬA:
/// Chờ quá [timeLimit] thì coi như mất mạng và báo lỗi `TimeoutException`.
/// Các màn hình đã có sẵn chỗ hiện lỗi và nút "Thử lại" nên không phải sửa từng màn.
class TimeoutHttpClient extends http.BaseClient {
  TimeoutHttpClient({http.Client? innerClient, this.timeLimit = networkTimeout})
      : _innerClient = innerClient ?? http.Client();

  /// Đối tượng gửi yêu cầu thật sự. Khi viết test thì thay bằng đối tượng giả.
  final http.Client _innerClient;

  /// Thời gian chờ tối đa.
  final Duration timeLimit;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    // Bước 1: gửi yêu cầu và chờ máy chủ bắt đầu trả lời, không quá timeLimit.
    final http.StreamedResponse response = await _innerClient.send(request).timeout(timeLimit);

    // Bước 2: nội dung trả lời được gửi về thành từng đoạn nhỏ.
    // Đang nhận mà mạng đứt thì cũng có thể chờ mãi, nên giới hạn thời gian chờ giữa hai đoạn.
    final Stream<List<int>> bodyWithTimeout = response.stream.timeout(timeLimit);

    // Bước 3: tạo lại câu trả lời y như cũ, chỉ thay phần nội dung bằng phần đã có giới hạn thời gian.
    return http.StreamedResponse(
      bodyWithTimeout,
      response.statusCode,
      contentLength: response.contentLength,
      request: response.request,
      headers: response.headers,
      isRedirect: response.isRedirect,
      persistentConnection: response.persistentConnection,
      reasonPhrase: response.reasonPhrase,
    );
  }

  @override
  void close() {
    _innerClient.close();
  }
}
