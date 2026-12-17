/// Hàm này được đưa vào `ProviderScope(retry: noAutoRetry)` ở file main.dart.
///
/// VÌ SAO CẦN HÀM NÀY?
/// Riverpod bản 3 có sẵn tính năng: provider tải dữ liệu bị lỗi thì tự tải lại, tối đa 10 lần.
/// Trong lúc tự tải lại, Riverpod vẫn báo trạng thái là "đang tải".
/// Vì vậy khi điện thoại mất mạng, người dùng chỉ thấy vòng tải quay gần 2 phút,
/// không thấy câu báo lỗi và cũng không thấy nút "Thử lại".
///
/// CÁCH SỬA:
/// Riverpod hỏi hàm này: "Đợi bao lâu thì tải lại?". Trả về `null` nghĩa là "không tải lại nữa".
/// Khi đó màn hình hiện lỗi ngay, và người dùng tự bấm nút "Thử lại" khi đã có mạng.
///
/// [retryCount] là số lần đã thử lại, [error] là lỗi vừa xảy ra.
/// Hai tham số này bắt buộc phải có vì Riverpod quy định như vậy, dù ở đây mình không dùng tới.
Duration? noAutoRetry(int retryCount, Object error) {
  return null;
}
