# Báo cáo Phase 8.1: Nhắc học hằng ngày

## 1. Tóm tắt
Người dùng bật nhắc học và chọn giờ ở tab Tài khoản; tới giờ, điện thoại hiện thông báo nếu còn thẻ cần ôn, chạm vào thì mở thẳng màn hình ôn. Đã chạy đúng trên **máy ảo** Android 17 bằng APK release, kể cả khi app đã tắt và sau khi khởi động lại máy. **Chưa thử trên điện thoại thật**, nên tiêu chí "hiện đúng giờ trên máy thật" chưa đạt.

## 2. Thông tin chung
| Mục | Nội dung |
|---|---|
| Phase | Phase 8.1: Nhắc học hằng ngày |
| Bắt đầu – kết thúc | 17/12/2026 (code và báo cáo); còn bước thử trên điện thoại thật |
| Người thực hiện | **(cần bổ sung họ tên, MSSV)**, tên Git trên máy: `Minh`. Code và báo cáo có trợ giúp của Claude Code |
| Nhánh | `feature/reminder` |
| Pull request | **Chưa mở** (nhánh chưa push) |

**Khác với prompt:** nhánh tách từ `feature/phase-07-on-dinh-loi` vì tag `v1.0-core` chưa có. Phải merge Phase 7 trước, Phase 8.1 sau.

| Hash | Thông điệp |
|---|---|
| `4c49fa5` | feat: daily study reminder with local notifications |
| `6f0a3ac` | fix: 24-hour time picker and honest wording about late reminders |
| (commit báo cáo) | docs: bao cao phase-08-1 |

## 3. Việc đã làm
| Việc | Trạng thái | File chính | Ghi chú |
|---|---|---|---|
| Cài gói thông báo, múi giờ | Xong | `pubspec.yaml` | `timezone` và việc nạp múi giờ đã có từ trước |
| Công tắc bật/tắt, chọn giờ | Xong | `lib/features/reminder/presentation/reminder_tile.dart` | Lần đầu bật lấy 20:00 |
| Lưu trên máy và `profiles.reminder_time` | Xong | `lib/features/reminder/data/reminder_repository.dart` | Mất mạng thì vẫn lưu trên máy và báo cho người dùng |
| Xin quyền lúc bật, xử lý khi từ chối | Xong | `reminder_tile.dart`, `MainActivity.kt` | Có nút mở trang cài đặt thông báo |
| Đặt lại lịch khi mở app và sau khi ôn | Xong | `lib/features/reminder/providers/reminder_providers.dart` | Không sửa màn hình ôn thẻ |
| Chạm thông báo mở màn ôn | Xong | `lib/app.dart` | Cả khi app đã tắt |
| Khai báo AndroidManifest | Xong | `android/app/src/main/AndroidManifest.xml` | 1 quyền, 2 receiver theo tài liệu gói 23.2.0 |
| Nút "Gửi thử nhắc học sau 10 giây" | Một phần | `reminder_tile.dart` | Chỉ có trong bản debug; chưa bấm thử vì máy ảo chạy bản release |
| Thử trên điện thoại thật có tiết kiệm pin | Chưa | | Cần người có điện thoại |

## 4. Quyết định kỹ thuật
| Quyết định | Lý do | Phương án đã cân nhắc nhưng không chọn |
|---|---|---|
| Tính trước "còn thẻ hay không" rồi mới đặt lịch | Lúc thông báo hiện, app không chạy nên không hỏi máy chủ được | Gửi từ máy chủ (FCM): ngoài phạm vi |
| Đặt sẵn 7 ngày liên tiếp | Lịch chỉ tính lại khi mở app. Chỉ đặt ngày mai thì người quên học 2 ngày sẽ không được nhắc nữa | Chỉ đặt ngày mai (đúng chữ trong prompt); lịch tự lặp mỗi ngày: gói tự tính ngày đầu tiên nên có thể nhắc hôm nay dù đã ôn hết |
| Còn thẻ hôm nay và chưa tới giờ thì nhắc ngay hôm nay | Đúng mục tiêu "nhắc khi còn từ cần ôn" | Luôn chờ tới ngày mai |
| Một provider theo dõi số thẻ và giờ nhắc để tự đặt lịch | Không phải sửa từng màn hình lõi | Gọi hàm đặt lịch ở từng chỗ lưu: dễ sót |
| Hẹn giờ không chính xác | Không phải xin quyền báo thức | Báo thức chính xác: đúng phút nhưng phải xin thêm quyền |
| Viết vài dòng Kotlin để mở Cài đặt | Không thêm thư viện cho một nút bấm | Gói `app_settings` |

## 5. Thay đổi cơ sở dữ liệu
Không. Cột `profiles.reminder_time` và quyền sửa cột này đã có từ Phase 2.

## 6. Thư viện mới
| Thành phần | Gói (phiên bản) | Mục đích |
|---|---|---|
| Thông báo | `flutter_local_notifications` (^23.2.0) | Hẹn giờ và hiện thông báo |
| Build Android | `desugar_jdk_libs` (2.1.4) | Gói thông báo yêu cầu để chạy trên Android cũ |

Gói này cũng yêu cầu `compileSdk = 37` (trước là 36). `minSdk` và `targetSdk` không đổi. APK tăng từ 54,1 MB lên 55,4 MB.

## 7. Kiểm thử
| Lệnh | Kết quả |
|---|---|
| `flutter analyze` | No issues found |
| `flutter test` | 166/166 qua (152 cũ + 14 mới trong `test/features/reminder_test.dart`) |
| `flutter build apk --release` | Built app-release.apk (55.4MB) |

**Thử trên máy ảo** (Android 17, APK release, máy chủ mô phỏng như ở báo cáo Phase 7). Số lịch lấy từ `adb shell dumpsys alarm`.
| Phép thử | Kết quả |
|---|---|
| Từ chối quyền | Công tắc vẫn tắt, hiện giải thích, nút mở đúng trang cài đặt của EWU |
| Bật | 7 lịch; `profiles.reminder_time = 20:00:00` |
| Đặt 14:53 rồi tắt tiến trình app | Thông báo có mặt khi kiểm tra lúc 14:53:30 |
| Chạm thông báo | Mở thẳng màn Ôn tập |
| Ôn hết thẻ hôm nay, mai còn 1 thẻ | Lịch dời sang ngày mai |
| Hôm nay và mai đều hết thẻ | 0 lịch |
| Tắt nhắc học | 0 lịch, `reminder_time` trống |
| Đăng xuất | 0 lịch |
| Cập nhật app, khởi động lại máy (chưa mở app) | Vẫn đủ 7 lịch |

**Độ trễ:** Android cho phép trễ khoảng 35 giây khi hẹn trước 1 phút, và tới 1 giờ khi hẹn trước nhiều giờ (số đọc từ `dumpsys alarm`).

**Điện thoại thật, từng hãng, bật tiết kiệm pin:** chưa kiểm chứng.

**Trạng thái của phần nhắc học:** đang tải: công tắc bị khóa (chưa xem trên máy); lỗi: "Chạm để thử lại" (chưa xem trên máy); mất mạng khi lưu: test tự động; có dữ liệu: đạt.

**Chạy lại phần lõi với bản 8.1:** đăng nhập, ôn 10 thẻ, mở 5 tab, đăng xuất đều chạy trên máy ảo. Chưa làm lại bài ngữ pháp và đăng ký trên bản này (hai phần đó không bị sửa, test tự động vẫn qua). APK release với Supabase thật: in "kết nối thành công", chưa đăng nhập.

## 8. Khó khăn
| Vấn đề | Nguyên nhân | Cách xử lý | Bài học |
|---|---|---|---|
| Build hỏng sau khi thêm gói | Gói cần build bằng Android SDK 37 | Đặt `compileSdk = 37` | Đọc kỹ dòng "requires ... version 37" trong lỗi Gradle |
| Báo trễ hơn giờ đã chọn | Hẹn giờ không chính xác để tiết kiệm pin | Ghi rõ trong app là có thể trễ | Phải đo, không đoán: lúc đầu app ghi "trễ vài phút" là sai |
| Đếm lịch ra 0 dù app đã đặt | Lệnh đếm khi thử viết sai | Xem dữ liệu gốc, sửa lệnh, làm lại cả loạt | Kết quả lạ thì kiểm tra cách đo trước |

## 9. Đối chiếu tiêu chí
| Tiêu chí | Kết quả | Bằng chứng |
|---|---|---|
| Thông báo hiện đúng giờ trên máy thật; tắt thì không hiện | **Chưa đạt** | Mới đạt trên máy ảo |
| Hết thẻ đến hạn thì không nhắc | Đạt trên máy ảo | Mục 7, có test tự động |
| Từ chối quyền được xử lý | Đạt trên máy ảo | Ảnh 03, 04; có test tự động |
| Lõi không hỏng | Đạt | 152 test cũ vẫn qua; mục 7 |

## 10. Minh chứng cần có
Thư mục `docs/screenshots/phase-08-1/`. **Đã chụp** trên máy ảo:
| Tên file | Màn hình hoặc thao tác | Dùng cho mục |
|---|---|---|
| `01-nhac-hoc-dang-tat.png` | Tài khoản, nhắc học đang tắt | 2.2 Nhắc học |
| `02-hoi-quyen-thong-bao.png` | Android hỏi quyền | 2.2 Nhắc học |
| `03-tu-choi-quyen.png`, `04-cai-dat-thong-bao.png` | Từ chối quyền, trang cài đặt | 2.2 Nhắc học |
| `05-nhac-hoc-dang-bat.png`, `06-chon-gio.png` | Đang bật, chọn giờ | 2.2 Nhắc học |
| `07-thong-bao-nhac-hoc.png` | Thông báo hiện ra | 2.2 Nhắc học |
| `08-cham-thong-bao-mo-on-tap.png` | Màn Ôn tập mở từ thông báo | 2.2 Nhắc học |

**Bạn cần tự chụp:** `09-thong-bao-may-that.png`: đặt giờ trước 2–3 phút, tắt app, đợi thông báo trên điện thoại thật rồi chụp (nút nguồn + giảm âm lượng).

## 11. Dòng cho bảng 2.1b
| STT | Module | Chức năng | Trạng thái |
|---|---|---|---|
| 28 | Nhắc học | Bật/tắt nhắc học, chọn giờ; điện thoại nhắc khi còn thẻ cần ôn, chạm vào mở thẳng màn ôn | Chưa hoàn thiện |

## 12. Nháp mục 2.2
**Chức năng:** Nhắc học hằng ngày → [ảnh: `01-nhac-hoc-dang-tat.png`, `02-hoi-quyen-thong-bao.png`, `05-nhac-hoc-dang-bat.png`, `06-chon-gio.png`, `07-thong-bao-nhac-hoc.png`, `08-cham-thong-bao-mo-on-tap.png`] → **Mô tả:** Ở tab Tài khoản, người dùng gạt công tắc "Nhắc học hằng ngày". Lần đầu, Android hỏi quyền gửi thông báo; đồng ý thì app đặt giờ nhắc là 20:00, chạm vào dòng giờ để đổi. Tới giờ, nếu còn thẻ cần ôn thì điện thoại hiện "Đến giờ học rồi!", kể cả khi app đã tắt. Chạm vào thông báo thì app mở thẳng màn hình ôn. Đã ôn hết thẻ thì app không nhắc. Nếu người dùng từ chối quyền, app giải thích lý do và có nút "Mở Cài đặt" để bật lại [ảnh: `03-tu-choi-quyen.png`, `04-cai-dat-thong-bao.png`].

## 13. Hạn chế và việc còn nợ
- Chưa thử trên điện thoại thật. Một số hãng (Xiaomi, Oppo, Vivo...) có thể chặn app chạy ngầm khi tiết kiệm pin.
- Thông báo có thể trễ tới khoảng 1 giờ.
- Không mở app quá 7 ngày thì ngừng nhắc. Hôm nay và mai hết thẻ nhưng ngày kia có thẻ thì chỉ được nhắc sau khi mở lại app.
- Tắt thông báo của EWU trong Cài đặt Android sau khi đã bật: công tắc trong app vẫn hiện "bật".
- Ôn thẻ trên máy khác thì máy này chưa biết cho tới khi mở app.

## 14. Bàn giao cho phase sau
- Cách chạy: như README, không cần migration.
- Trước khi merge: thử trên điện thoại thật, điền hãng máy và kết quả vào mục 7.
- Phase sau cần thêm loại thông báo khác thì viết tiếp trong `ReminderNotifications`. Lưu ý `replaceSchedule()` đang xóa **mọi** thông báo của app.

## 15. Chuẩn bị vấn đáp
1. **App đã tắt thì ai hiện thông báo?** Android. App giao lịch cho Android từ trước, tới giờ Android tự gọi phần nhận lịch của gói thông báo.
2. **Làm sao biết còn thẻ để nhắc khi app không chạy?** App tính trước: mỗi lần mở app hoặc ôn xong một thẻ, app đếm số thẻ đến hạn hôm nay và ngày mai, còn thì đặt lịch, hết thì xóa lịch.
3. **Vì sao không báo đúng từng phút?** App dùng kiểu hẹn không chính xác để tiết kiệm pin và không phải xin quyền báo thức.
4. **Vì sao lưu giờ nhắc ở cả máy và Supabase?** Trên máy để đọc được khi mất mạng; trên Supabase để đổi điện thoại vẫn còn.
5. **Khởi động lại điện thoại có mất lịch không?** Android xóa lịch khi tắt máy, nhưng app khai báo quyền `RECEIVE_BOOT_COMPLETED` nên lịch được đặt lại. Nhóm đã thử trên máy ảo: vẫn đủ 7 lịch.
