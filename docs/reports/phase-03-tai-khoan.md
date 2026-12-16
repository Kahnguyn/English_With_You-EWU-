# Báo cáo Phase 3: Tài khoản (đăng ký, đăng nhập, quên mật khẩu, phân quyền)

## 1. Tóm tắt
Đã viết xong toàn bộ phần code của phase: lớp bọc Supabase Auth, provider phiên đăng nhập và hồ sơ, 3 màn hình Đăng nhập / Đăng ký / Quên mật khẩu (mã 6 số), hàm đổi lỗi sang tiếng Việt, chặn đường dẫn bằng `redirect` của go_router và màn hình Tài khoản. `flutter analyze` sạch, 12/12 test qua. **Chưa chạy thử trên máy ảo hay điện thoại thật** nên các tiêu chí cần thao tác thật (đăng ký, quên mật khẩu, mở lại app) còn là "chưa kiểm chứng"; chưa làm đăng nhập Google.

## 2. Thông tin chung
| Mục | Nội dung |
|---|---|
| Phase | Phase 3: Tài khoản (đăng ký, đăng nhập, quên mật khẩu, phân quyền) |
| Bắt đầu | 16/12/2026 (commit `8b4d321`) |
| Kết thúc | Chưa kết thúc: còn bước thử trên thiết bị và chụp ảnh |
| Người thực hiện | **(cần bổ sung họ tên, MSSV)**, tài khoản Git `nguyenkha07112006` |
| Nhánh | `feature/auth-account` (tách từ `feature/phase-02-rls-seed`) |
| Pull request | Chưa có |

Commit chính:
| Hash | Thông điệp |
|---|---|
| `8b4d321` | feat: sign in, sign up and password reset screens |
| `e5ac09e` | feat: auth-aware routing, account screen and admin guard |
| `62253e1` | fix: require 8-character passwords on sign up and reset |
| `3a7df26` | feat: show role, confirm sign-out and reserve reminder row on account screen |
| (commit báo cáo) | docs: bao cao phase-03 |

## 3. Việc đã làm
| Việc | Trạng thái | File chính | Ghi chú |
|---|---|---|---|
| `AuthRepository`: đăng ký (tên hiển thị vào metadata), đăng nhập, đăng xuất, gửi mã, xác minh mã, đổi mật khẩu | Xong | `lib/features/auth/data/auth_repository.dart` | Tên hiển thị gửi trong `data: {'display_name': ...}`, trigger `handle_new_user` đọc khóa này |
| Provider trạng thái đăng nhập (nghe `onAuthStateChange`) | Xong | `lib/features/auth/providers/auth_providers.dart` | `sessionProvider` lấy phiên đã lưu ngay lúc mở app nên không nháy màn Đăng nhập; `currentUserIdProvider` chỉ đổi khi đăng nhập/đăng xuất |
| Provider hồ sơ `profiles` (có role) | Xong | `lib/features/account/providers/profile_provider.dart`, `lib/features/account/data/profile_repository.dart` | |
| Màn Đăng nhập, Đăng ký, Quên mật khẩu (email → mã 6 số + mật khẩu mới) | Xong (code) | `lib/features/auth/presentation/` | Bước 2 và 3 của quên mật khẩu gộp trên một màn: mã + mật khẩu mới + nhập lại |
| Kiểm tra nhập: email hợp lệ, mật khẩu ≥ 8, nhập lại khớp, mã đủ 6 số | Xong | `lib/features/auth/presentation/auth_form.dart` | Màn Đăng nhập chỉ kiểm tra không để trống mật khẩu (xem mục 4) |
| Nút khóa + vòng tải khi đang gửi | Xong | `auth_form.dart` (`SubmitButton`, `AuthFormState`) | Bấm nhiều lần không gửi trùng |
| Đổi lỗi Supabase sang tiếng Việt ở một hàm | Xong | `authErrorMessage()` trong `auth_repository.dart` | Sai mật khẩu, email đã dùng, email chưa xác nhận, mật khẩu yếu, trùng mật khẩu cũ, mã sai/hết hạn, email sai, quá nhiều yêu cầu, mất mạng, lỗi khác |
| `redirect` một chỗ + `refreshListenable` | Xong | `lib/core/router/app_router.dart` | Chưa đăng nhập → `/login`; đã đăng nhập vào `/login`, `/signup` → `/today`; `/admin...` chỉ role admin |
| Màn Tài khoản: tên (sửa được), email, vai trò, đăng xuất có xác nhận, chỗ chừa nhắc học | Xong (code) | `lib/features/account/presentation/account_screen.dart` | Dòng "Nhắc học hằng ngày – Sắp có" đang tắt, chờ Phase 8.1 |
| Màn admin giữ chỗ | Xong | `lib/features/admin/presentation/admin_screen.dart` | Chỉ để thử chặn quyền; màn thật ở Phase 8.5 |
| Test kiểm tra nhập và hàm đổi lỗi | Xong | `test/features/auth_test.dart`, `test/widget_test.dart` | |
| (Tùy chọn) Đăng nhập Google | Chưa | | Cần SHA-1 khóa debug/release; để "Chưa hoàn thiện" |

## 4. Quyết định kỹ thuật
| Quyết định | Lý do | Phương án đã cân nhắc nhưng không chọn |
|---|---|---|
| Quên mật khẩu bằng mã 6 số: `resetPasswordForEmail` → `verifyOTP(type: OtpType.recovery)` → `updateUser(password)` | Không cần deep link Android | Gửi link đặt lại mật khẩu |
| Mã chỉ xác minh một lần (`_verified`); nếu bước đổi mật khẩu lỗi thì lần bấm sau chỉ đổi mật khẩu | Mã đã dùng thì hết hiệu lực, gửi lại sẽ báo "mã sai" | Bắt người dùng xin mã mới |
| `/forgot-password` mở được cả khi đã đăng nhập | Mã đúng sẽ đăng nhập người dùng giữa chừng; nếu chặn thì router đẩy đi trước khi kịp đặt mật khẩu mới | |
| Mật khẩu tối thiểu 8 ký tự ở Đăng ký và Đặt lại mật khẩu; `supabase/config.jsonc` cũng đặt 8 | Đúng yêu cầu phase | Giữ 6 như mặc định của Supabase |
| Màn Đăng nhập chỉ kiểm tra mật khẩu không trống | Tài khoản cũ (tạo khi còn giới hạn 6) vẫn đăng nhập được; máy chủ tự kiểm tra đúng sai | Áp ≥ 8 cho cả đăng nhập |
| Router nghe `currentUserIdProvider` và `profileProvider` qua một `ValueNotifier` làm `refreshListenable` | Đăng nhập/đăng xuất và khi role tải xong đều chạy lại redirect | Mỗi màn tự kiểm tra rồi `context.go` |
| Quyền admin thật nằm ở RLS (`is_admin()`, Phase 2); router và việc ẩn nút chỉ là lớp thứ hai | Theo quyết định đã chốt | |
| Lỗi mạng nhận qua `AuthRetryableFetchException` (gotrue 2.27.3 gói mọi lỗi kết nối vào lớp này) và `SocketException` | Kiểm tra trong mã nguồn gotrue đúng phiên bản trong `pubspec.lock` | So khớp chuỗi thông báo lỗi |
| Khóa Supabase tên `SUPABASE_PUBLISHABLE_KEY` (không phải `SUPABASE_ANON_KEY`) | Dự án Supabase mới cấp khóa publishable; đã chốt từ Phase 1, ghi trong README | |

## 5. Thay đổi cơ sở dữ liệu
Không có migration mới. Dùng bảng `profiles`, trigger `handle_new_user` và hàm `is_admin()` của Phase 2.

Cấu hình Auth:
- `supabase/config.jsonc`: `minimum_password_length` từ 6 lên 8 (chỉ có tác dụng khi chạy Supabase cục bộ).
- Trên dashboard dự án chung (làm tay, ghi trong README): đặt *Minimum password length* = 8; mẫu email *Reset Password* gửi `{{ .Token }}`; tắt *Confirm email* khi phát triển. **Chưa kiểm chứng** các cài đặt này đã được bật trên dự án chung hay chưa.
- Email đang dùng: email có sẵn của Supabase (giới hạn rất ít thư mỗi giờ). Chưa cấu hình SMTP riêng.

## 6. Thư viện và công nghệ mới dùng
| Thành phần | Gói (phiên bản) | Mục đích |
|---|---|---|
| Đăng nhập | supabase_flutter 2.18.5 (gotrue 2.27.3) | Đăng ký, đăng nhập, mã đặt lại mật khẩu, lưu phiên giữa các lần mở app |
| Điều hướng, chặn quyền | go_router (bản trong `pubspec.lock`) | `redirect` + `refreshListenable` |
| State management | flutter_riverpod (bản trong `pubspec.lock`) | `NotifierProvider` phiên đăng nhập, `FutureProvider` hồ sơ |

Không thêm gói mới so với Phase 1.

## 7. Kiểm thử
Lệnh đã chạy (16/12/2026, Flutter 3.50.1, Windows):
- `flutter analyze` → `No issues found!`
- `flutter test` → `+12: All tests passed!` (12/12)

Các test liên quan phase này:
| File | Test |
|---|---|
| `test/features/auth_test.dart` | Kiểm tra email; mật khẩu (7 ký tự sai, 8 đúng), mã 6 số, nhập lại khớp; nút hiện mật khẩu, lỗi nằm ngay dưới nút và được đọc cho trình đọc màn hình; đổi lỗi Supabase sang tiếng Việt |
| `test/widget_test.dart` | Chưa đăng nhập mở `/login` và không vào được tab; đã đăng nhập đi được 5 tab, màn Tài khoản hiện tên + "Người học", ẩn mục quản trị; bấm Đăng xuất hiện hộp xác nhận, bấm Hủy vẫn ở lại; người học gõ `/admin` bị đưa về `/today`; admin mở được `/admin`; đã đăng nhập vào `/login` bị đưa về `/today` |

Thử thủ công: **chưa thử trên máy ảo hay điện thoại thật** (chưa kiểm chứng).

Bảng kiểm trạng thái (theo code và test; cột "Thiết bị" là thử tay):
| Màn hình | Đang tải | Trống | Lỗi mạng | Nhập sai | Màn nhỏ 360 px | Thiết bị |
|---|---|---|---|---|---|---|
| Đăng nhập | Vòng tải trên nút, nút khóa | Không áp dụng | Câu "Không có kết nối mạng..." | Lỗi dưới ô + lỗi máy chủ dưới nút | Cuộn được, rộng tối đa 420 | Chưa kiểm chứng |
| Đăng ký | Như trên | Không áp dụng | Như trên | Tên trống, email sai, mật khẩu < 8, nhập lại không khớp | Như trên | Chưa kiểm chứng |
| Quên mật khẩu | Như trên | Không áp dụng | Như trên | Email sai, mã không đủ 6 số, mã sai/hết hạn, mật khẩu < 8 | Như trên | Chưa kiểm chứng |
| Tài khoản | `AsyncView` vòng tải | Không áp dụng (đã đăng nhập luôn có hồ sơ) | `AsyncView` báo lỗi + nút Thử lại; lưu tên lỗi → SnackBar | Tên trống không lưu, tối đa 40 ký tự | `ListView` | Chưa kiểm chứng |

## 8. Khó khăn và cách xử lý
| Vấn đề | Nguyên nhân | Cách xử lý | Bài học |
|---|---|---|---|
| Mã đặt lại đúng nhưng lần bấm thứ hai báo "mã sai" | Mã recovery chỉ dùng được một lần; nếu đổi mật khẩu lỗi (ví dụ trùng mật khẩu cũ) mà gửi lại mã thì máy chủ từ chối | Ghi nhớ đã xác minh, lần sau chỉ gọi đổi mật khẩu | Đọc kỹ vòng đời của mã OTP |
| Router đẩy khỏi màn Quên mật khẩu giữa chừng | `verifyOTP` đăng nhập người dùng → redirect coi như "đã đăng nhập" | Để `/forgot-password` ngoài mọi điều kiện chặn | Redirect toàn cục phải tính tới các luồng đăng nhập giữa chừng |
| Yêu cầu mật khẩu ≥ 8 nhưng code ban đầu dùng 6 | Code ban đầu bám theo mặc định của Supabase | Đổi lên 8 ở app và `config.jsonc`, ghi bước đổi trên dashboard vào README; màn Đăng nhập không áp giới hạn | Giới hạn ở app và máy chủ phải khớp nhau |

## 9. Đối chiếu tiêu chí hoàn thành
| Tiêu chí | Kết quả | Minh chứng |
|---|---|---|
| Đăng ký mới → `profiles` tự tạo; đăng xuất; đăng nhập lại; tắt app mở lại vẫn đăng nhập | **Chưa kiểm chứng** | Trigger đã thử ở Phase 2 (RLS check); phiên được supabase_flutter lưu sẵn; cần thử trên thiết bị và chụp bảng `profiles` |
| Quên mật khẩu bằng mã chạy trọn đến khi đăng nhập bằng mật khẩu mới | **Chưa kiểm chứng** | Cần mẫu email dùng `{{ .Token }}` trên dashboard và thử trên thiết bị |
| Người học gõ `/admin...` bị chặn; admin vào được | Đạt trong widget test; trên thiết bị **chưa kiểm chứng** | `test/widget_test.dart` (2 test) |
| Mọi lỗi hiện tiếng Việt; xử lý đang tải và mất mạng; `flutter analyze` sạch, test qua | Đạt phần code và test; lỗi mạng trên thiết bị **chưa kiểm chứng** | `flutter analyze` sạch, 12/12 test |

## 10. Minh chứng cần có
Lưu ở `docs/screenshots/phase-03/`. Chụp bằng nút camera trên thanh công cụ của máy ảo, hoặc với điện thoại thật:
`adb exec-out screencap -p > docs/screenshots/phase-03/01-dang-nhap.png`

**Chưa chụp ảnh nào**: tất cả dưới đây bạn cần tự chụp.

| Tên file | Màn hình hoặc thao tác cần chụp | Dùng cho mục |
|---|---|---|
| `01-dang-nhap.png` | Màn Đăng nhập trống | 2.2 Đăng nhập |
| `02-dang-nhap-loi.png` | Nhập sai mật khẩu → dòng đỏ "Email hoặc mật khẩu không đúng." | 2.2 Đăng nhập |
| `03-dang-nhap-dang-tai.png` | Vòng tải trên nút khi đang gửi (bật chế độ máy bay hoặc mạng chậm sẽ dễ chụp) | 2.2 Đăng nhập |
| `04-mat-mang.png` | Tắt mạng rồi bấm Đăng nhập → "Không có kết nối mạng..." | 2.2 Đăng nhập |
| `05-dang-ky.png` | Màn Đăng ký đã điền | 2.2 Đăng ký |
| `06-dang-ky-loi-nhap.png` | Bấm Tạo tài khoản khi email sai, mật khẩu < 8, nhập lại không khớp | 2.2 Đăng ký |
| `07-dang-ky-email-da-dung.png` | Đăng ký lại email đã có → "Email này đã được đăng ký." | 2.2 Đăng ký |
| `08-quen-mk-nhap-email.png` | Quên mật khẩu bước 1 | 2.2 Quên mật khẩu |
| `09-email-ma-6-so.png` | Email nhận được có mã 6 số (che địa chỉ email) | 2.2 Quên mật khẩu |
| `10-quen-mk-nhap-ma.png` | Bước 2: mã + mật khẩu mới | 2.2 Quên mật khẩu |
| `11-quen-mk-ma-sai.png` | Nhập mã sai → "Mã không đúng hoặc đã hết hạn." | 2.2 Quên mật khẩu |
| `12-tai-khoan-nguoi-hoc.png` | Màn Tài khoản của người học (vai trò "Người học", không có mục quản trị) | 2.2 Tài khoản |
| `13-tai-khoan-admin.png` | Màn Tài khoản của admin (có mục "Quản trị nội dung") | 2.2 Phân quyền |
| `14-sua-ten.png` | Hộp sửa tên hiển thị | 2.2 Tài khoản |
| `15-xac-nhan-dang-xuat.png` | Hộp "Đăng xuất?" | 2.2 Đăng xuất |
| `16-admin-vao-duoc.png` | Admin mở màn Quản trị | 2.2 Phân quyền |
| `17-nguoi-hoc-bi-chan.png` | Người học mở `/admin` bị đưa về Hôm nay (xem cách thử ở mục 12) | 2.2 Phân quyền |
| `18-supabase-profiles.png` | Supabase → Table Editor → `profiles` có dòng của tài khoản vừa đăng ký | 2.2 Đăng ký |
| `19-flutter-test.png` | Kết quả `flutter analyze` và `flutter test` | Kết luận / vấn đáp |

## 11. Dòng cho bảng chức năng 2.1b
Ghi "Chưa hoàn thiện" vì chưa chạy trên thiết bị; thử xong thì đổi sang "Hoàn thành".

| STT | Module | Chức năng | Trạng thái |
|---|---|---|---|
| 5 | Tài khoản | Đăng ký bằng email, mật khẩu, tên hiển thị | Chưa hoàn thiện |
| 6 | Tài khoản | Đăng nhập, giữ đăng nhập khi mở lại app | Chưa hoàn thiện |
| 7 | Tài khoản | Quên mật khẩu bằng mã 6 số qua email | Chưa hoàn thiện |
| 8 | Tài khoản | Xem, sửa hồ sơ (tên hiển thị), đăng xuất | Chưa hoàn thiện |
| 9 | Tài khoản | Phân quyền người học / admin (chặn trang quản trị) | Chưa hoàn thiện |
| 10 | Tài khoản | Đăng nhập Google | Chưa hoàn thiện |

## 12. Nháp mục 2.2
**Chức năng:** Đăng ký → [ảnh: `05-dang-ky.png`, `06-dang-ky-loi-nhap.png`, `07-dang-ky-email-da-dung.png`, `18-supabase-profiles.png`] → **Mô tả:** Ở màn Đăng nhập, người dùng bấm "Chưa có tài khoản? Đăng ký", nhập tên hiển thị, email, mật khẩu và nhập lại mật khẩu rồi bấm "Tạo tài khoản". App kiểm tra tên không trống, email đúng dạng, mật khẩu ít nhất 8 ký tự và hai lần nhập khớp nhau; ô nào sai thì hiện lỗi đỏ ngay dưới ô đó. Khi gửi, nút bị khóa và hiện vòng tải. Thành công thì app tự đăng nhập và mở tab Hôm nay; hồ sơ của người dùng được tạo tự động trong CSDL với vai trò "Người học". Nếu email đã có người dùng, app báo "Email này đã được đăng ký."; mất mạng thì báo "Không có kết nối mạng. Kiểm tra mạng rồi thử lại."

**Chức năng:** Đăng nhập → [ảnh: `01-dang-nhap.png`, `02-dang-nhap-loi.png`, `03-dang-nhap-dang-tai.png`, `04-mat-mang.png`] → **Mô tả:** Người dùng nhập email và mật khẩu rồi bấm "Đăng nhập" (hoặc phím Xong trên bàn phím). App kiểm tra email đúng dạng và mật khẩu không trống, khóa nút và hiện vòng tải khi gửi. Đúng thì vào tab Hôm nay; app lưu phiên đăng nhập nên lần sau mở app vào thẳng, không phải đăng nhập lại. Sai email hoặc mật khẩu thì hiện "Email hoặc mật khẩu không đúng." ngay dưới nút; bấm quá nhiều lần thì báo đợi vài phút; mất mạng thì báo kiểm tra kết nối. Biểu tượng con mắt để hiện/ẩn mật khẩu.

**Chức năng:** Quên mật khẩu → [ảnh: `08-quen-mk-nhap-email.png`, `09-email-ma-6-so.png`, `10-quen-mk-nhap-ma.png`, `11-quen-mk-ma-sai.png`] → **Mô tả:** Ở màn Đăng nhập, người dùng bấm "Quên mật khẩu?", nhập email đã đăng ký và bấm "Gửi mã". App gửi email chứa mã 6 số (hiệu lực 1 giờ) và chuyển sang bước 2: nhập mã, mật khẩu mới và nhập lại mật khẩu mới. App kiểm tra mã đủ 6 chữ số, mật khẩu mới ít nhất 8 ký tự và khớp nhau, rồi xác minh mã với máy chủ và đổi mật khẩu. Thành công thì báo "Đã đổi mật khẩu." và vào thẳng app; lần sau đăng nhập bằng mật khẩu mới. Mã sai hoặc hết hạn thì báo "Mã không đúng hoặc đã hết hạn."; chưa nhận được mã thì bấm "Không nhận được mã? Gửi lại"; gửi quá nhiều lần thì báo đợi vài phút.

**Chức năng:** Tài khoản và Đăng xuất → [ảnh: `12-tai-khoan-nguoi-hoc.png`, `14-sua-ten.png`, `15-xac-nhan-dang-xuat.png`] → **Mô tả:** Tab Tài khoản hiện tên hiển thị, email, vai trò (Người học hoặc Quản trị viên) và mục "Nhắc học hằng ngày" (sắp có). Bấm vào tên để mở hộp sửa tên, tối đa 40 ký tự, bỏ trống thì không lưu; lưu xong tên mới hiện ngay, lỗi mạng thì báo "Không lưu được tên...". Khi đang tải hồ sơ app hiện vòng tải; tải lỗi thì hiện thông báo và nút "Thử lại". Bấm "Đăng xuất" thì app hỏi xác nhận; chọn "Đăng xuất" sẽ về màn Đăng nhập, chọn "Hủy" thì ở lại.

**Chức năng:** Phân quyền admin → [ảnh: `13-tai-khoan-admin.png`, `16-admin-vao-duoc.png`, `17-nguoi-hoc-bi-chan.png`] → **Mô tả:** Mỗi tài khoản có vai trò Người học hoặc Quản trị viên (chỉ đổi được bằng SQL, người dùng không tự sửa được). Tài khoản admin thấy mục "Quản trị nội dung" trong tab Tài khoản và mở được trang quản trị. Người học không thấy mục này; nếu cố mở đường dẫn `/admin` thì app tự đưa về tab Hôm nay. Ngoài lớp chặn trong app, CSDL (Row Level Security) cũng từ chối mọi thao tác sửa nội dung chung của người không phải admin. *Lưu ý khi quay video:* app trên điện thoại không có ô gõ địa chỉ, nên chưa có cách minh họa "gõ thẳng `/admin`" trên thiết bị (xem mục 13); hiện việc chặn được kiểm chứng bằng widget test.

## 13. Hạn chế và việc còn nợ
- Chưa thử trên máy ảo và điện thoại thật; chưa chụp ảnh.
- Chưa kiểm chứng trên dashboard dự án chung: mẫu email *Reset Password* đã dùng `{{ .Token }}`, *Minimum password length* = 8, *Confirm email* đang tắt.
- Đang dùng email có sẵn của Supabase (vài thư/giờ); trước khi quay video nên cấu hình SMTP riêng.
- Không có cách gõ thẳng `/admin` trên điện thoại để minh họa việc bị chặn (app chưa bật deep link). Việc chặn đã kiểm chứng bằng widget test.
- Admin mở thẳng `/admin` ngay khi app vừa khởi động (hồ sơ chưa tải xong) sẽ bị đưa về Hôm nay; vào từ tab Tài khoản thì không bị. Chỉ ảnh hưởng nếu sau này có deep link.
- Lỗi máy chủ 5xx cũng được báo là "Không có kết nối mạng" (gotrue gộp chung vào một loại lỗi).
- Đăng nhập Google chưa làm.

## 14. Bàn giao cho phase sau
| Thành phần | Đường dẫn | Dùng thế nào |
|---|---|---|
| `currentUserIdProvider` | `lib/features/auth/providers/auth_providers.dart` | Id người đang đăng nhập (null khi đăng xuất). Provider dữ liệu theo người dùng nên `ref.watch` nó để tự tải lại khi đổi tài khoản |
| `sessionProvider` | cùng file | Phiên hiện tại (email ở `session.user.email`) |
| `profileProvider`, `Profile` (`isAdmin`) | `lib/features/account/providers/profile_provider.dart`, `.../data/profile_repository.dart` | Hồ sơ + vai trò. Phase 8.1 thêm `timezone`, `reminder_time` vào `Profile` và câu select |
| `authRepositoryProvider`, `authErrorMessage()` | `lib/features/auth/data/auth_repository.dart` | Mọi thao tác đăng nhập đi qua đây; lỗi auth hiển thị qua hàm này |
| Widget form: `AuthScaffold`, `SubmitButton`, `EmailField`, `PasswordField`, các hàm `validate...` | `lib/features/auth/presentation/auth_form.dart` | Dùng lại cho form khác nếu cần |
| Route `/admin` + chặn quyền | `lib/core/router/app_router.dart` | Phase 8.5 thay `AdminScreen` bằng màn thật; route con đặt dưới `/admin/...` sẽ tự được chặn |
| Dòng "Nhắc học hằng ngày" | `account_screen.dart` | Phase 8.1 thay bằng màn cài đặt nhắc học |
| Test router giả lập phiên | `test/widget_test.dart` (`_pumpApp`) | Ghi đè `sessionProvider`, `profileProvider`, không cần Supabase |

Trước khi sang phase sau:
1. Trên dashboard Supabase: kiểm tra 3 cài đặt Auth ở mục 13.
2. Thử trọn luồng trên thiết bị, chụp ảnh mục 10, đổi trạng thái trong `docs/bang-chuc-nang.md`.
3. Mở pull request `feature/phase-02-rls-seed` → `main` rồi `feature/auth-account` → `main` (merge commit).

## 15. Chuẩn bị vấn đáp
1. **Ẩn nút admin đã đủ để phân quyền chưa?** Chưa. Quyền thật nằm ở RLS trong CSDL: hàm `is_admin()` và chính sách trên từng bảng, cột `role` người dùng không sửa được. Router chặn đường dẫn `/admin` chỉ là lớp thứ hai; dù có gọi API trực tiếp cũng bị CSDL từ chối.
2. **Vì sao quên mật khẩu dùng mã 6 số mà không dùng link?** Link cần cấu hình deep link Android để mở lại đúng app, dễ lỗi. Mã chỉ cần sửa mẫu email để gửi `{{ .Token }}`; app gọi `verifyOTP` loại recovery rồi `updateUser` để đặt mật khẩu mới.
3. **Tắt app mở lại vẫn đăng nhập là nhờ đâu?** supabase_flutter lưu phiên (access + refresh token) trên máy và tự làm mới token. `sessionProvider` đọc phiên đã lưu ngay khi mở app nên router vào thẳng app, không nháy màn Đăng nhập.
4. **Router biết khi nào phải chuyển màn?** `refreshListenable` là một `ValueNotifier` tăng giá trị mỗi khi id người dùng hoặc hồ sơ đổi; go_router chạy lại `redirect` (đặt ở một chỗ duy nhất) để quyết định đi đâu.
5. **Lỗi Supabase được đổi sang tiếng Việt thế nào?** Một hàm `authErrorMessage()` đọc `error.code` của `AuthException` (ví dụ `invalid_credentials`, `otp_expired`, `over_request_rate_limit`) và loại lỗi mạng; có unit test kiểm tra.
