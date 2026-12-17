# Báo cáo Phase 7: Ổn định phần lõi

## 1. Tóm tắt
Đã rà toàn bộ phần lõi, sửa 11 lỗi, thêm cấu hình ký và build được APK release ký bằng khóa của nhóm. Vòng học đầy đủ (đăng ký, học bộ từ, ôn thẻ, ngữ pháp, tiến độ, đăng xuất, đăng nhập lại) đã chạy bằng APK release trên **máy ảo** với **máy chủ mô phỏng**; với Supabase thật mới kiểm tra được là app kết nối thành công. **Chưa chạy trên điện thoại thật, chưa gắn tag `v1.0-core`**, nên Phase 7 chưa đạt đủ tiêu chí.

## 2. Thông tin chung
| Mục | Nội dung |
|---|---|
| Phase | Phase 7: Ổn định phần lõi |
| Bắt đầu | 17/12/2026 |
| Kết thúc | Phần code và báo cáo xong ngày 17/12/2026; còn bước thử trên điện thoại thật, merge, gắn tag |
| Người thực hiện | **(cần bổ sung họ tên, MSSV)**, tên Git trên máy: `Minh`. Code và báo cáo có trợ giúp của Claude Code |
| Nhánh | `feature/phase-07-on-dinh-loi` (tách từ `main`, commit `f4e68d7`) |
| Pull request | **Chưa mở** (nhánh chưa push) |

| Hash | Thông điệp |
|---|---|
| `871d058` | fix: show network errors instead of an endless spinner |
| `293a376` | fix: refresh numbers on a new study day and retry the English voice |
| `03e2fdc` | fix: due count follows the new card limit, closing a screen while saving, form overflow |
| `7cffb63` | fix: a review saved on a slow network is not counted twice |
| `67bc68c` | chore: sign the release build with the team key |
| `4175102` | fix: list decks, lessons, exercises and due cards in ascending order |
| `e26abbc` | fix: chart axis labels overlapping on the Progress tab |
| (commit báo cáo) | docs: bao cao phase-07 |

## 3. Việc đã làm
| Việc | Trạng thái | File chính | Ghi chú |
|---|---|---|---|
| Vòng học đầy đủ bằng tài khoản mới | Một phần | | Đã chạy trên máy ảo + máy chủ mô phỏng. Chưa chạy trên điện thoại thật và Supabase thật |
| Màn nhỏ 360 dp, chữ phóng to, máy tính bảng | Xong | `test/features/layout_test.dart` | Test 14 màn ở 360×640 (chữ 1.0, 1.3, 2.0) và 1280×800; máy ảo xem 1 màn ở 360 dp, chữ 1.3 |
| Chế độ tối | Không áp dụng | | App chỉ có giao diện sáng; bật chế độ tối của máy thì app vẫn sáng và đọc được |
| Mất mạng ở mọi màn hình | Một phần | `lib/core/supabase/timeout_http_client.dart`, `lib/core/utils/no_auto_retry.dart` | Đã thử cả 5 tab khi máy chủ ngắt kết nối và tab Hôm nay khi máy chủ không trả lời. Chưa thử chế độ máy bay trên máy thật |
| `flutter analyze`, `flutter test` | Xong | | Sạch; 152/152 |
| Quyền INTERNET | Xong | `android/app/src/main/AndroidManifest.xml` | Đã có từ trước, xác nhận lại trong APK |
| Khóa ký release | Xong | `android/app/build.gradle.kts` | Khóa ở ngoài repo; `android/key.properties` bị Git bỏ qua |
| Build APK release | Xong | | 54,1 MB, ký bởi `CN=EWU Nhom 4` |
| Cài APK lên điện thoại thật | Chưa | | Cần người có điện thoại làm |
| README | Xong | `README.md` | Thêm build APK, khóa ký, cách xử lý mất mạng |
| Ảnh màn hình lõi | Xong | `docs/screenshots/phase-07/` | Chụp trên máy ảo, xem mục 10 |
| Bảng chức năng | Xong | `docs/bang-chuc-nang.md` | Thêm 4 dòng (Phase 5 và 7) |
| Tag `v1.0-core` | Chưa | | Chờ thử trên điện thoại thật rồi merge vào `main` |

### Danh sách lỗi đã sửa
| # | Lỗi | Cách sửa | Commit |
|---|---|---|---|
| 1 | Mất mạng thì vòng tải quay gần 2 phút | Tắt tự thử lại của Riverpod, giảm số lần thử lại của Supabase còn 1 | `871d058` |
| 2 | Có wifi nhưng không có Internet thì chờ mãi | Mỗi yêu cầu chờ tối đa 12 giây | `871d058` |
| 3 | Mở app lúc mất mạng, có mạng lại bấm "Thử lại" vẫn lỗi | Tải lại cả hồ sơ người dùng nếu hồ sơ đang lỗi | `871d058` |
| 4 | Chạy app thiếu `env.json` thì không rõ lý do | Hiện màn hình hướng dẫn | `871d058` |
| 5 | Để app qua đêm vẫn hiện số liệu hôm qua | Mở lại app mà đã sang ngày học mới thì tải lại | `293a376` |
| 6 | Cài giọng tiếng Anh xong app vẫn báo chưa có giọng | Chỉ ghi nhớ kết quả khi đã tìm thấy giọng | `293a376` |
| 7 | Báo số thẻ cần ôn nhiều hơn số thẻ thật sự được ôn | Áp giới hạn 10 thẻ mới mỗi ngày vào số đếm | `03e2fdc` |
| 8 | Đóng màn hình lúc đang lưu thì app báo lỗi; ô "Loại từ" tràn ở màn 360 dp | Kiểm tra `mounted` sau khi chờ mạng; cho ô co theo bề ngang | `03e2fdc` |
| 9 | Mạng chậm: máy chủ đã lưu nhưng app báo lỗi, bấm lại thì một lượt ôn tính thành hai | Trước khi gửi lại thì hỏi máy chủ lần trước đã lưu chưa | `7cffb63` |
| 10 | Bộ từ, bài ngữ pháp, câu hỏi và thẻ ôn xếp ngược thứ tự; "Bài ngữ pháp hôm nay" gợi ý bài cuối | Ghi rõ `ascending: true` ở 5 câu truy vấn | `4175102` |
| 11 | Biểu đồ: số trên trục đè lên nhau, chữ "Nay" bị cắt chân | Bỏ số ở đỉnh trục, tăng chỗ cho nhãn dưới | `e26abbc` |

## 4. Quyết định kỹ thuật
| Quyết định | Lý do | Phương án đã cân nhắc nhưng không chọn |
|---|---|---|
| Đặt thời gian chờ ở một chỗ (lớp gửi yêu cầu) | Mọi màn hình được bảo vệ, không sửa từng màn | Thêm `.timeout()` vào từng câu truy vấn: dễ quên |
| Tắt tự thử lại của Riverpod | Trong lúc tự thử lại, màn hình vẫn quay như đang tải; app đã có nút "Thử lại" | Giữ lại và giảm số lần: vẫn chậm báo lỗi |
| Hỏi lại `user_cards.due_at` trước khi gửi lại lượt ôn | Không phải đổi cơ sở dữ liệu | Thêm mã riêng cho từng lượt ôn: chắc chắn hơn nhưng cần migration và sửa hàm SQL |
| Không có `key.properties` thì ký bằng khóa debug kèm cảnh báo | Thành viên khác vẫn build thử được | Báo lỗi và dừng: mọi người đều phải có khóa |
| Chỉ sửa chỗ có lỗi | Phần lõi do nhiều người viết, phase này không thêm tính năng | Viết lại cho đồng nhất: dễ sinh lỗi mới |

## 5. Thay đổi cơ sở dữ liệu
Không.

## 6. Thư viện mới
| Thành phần | Gói (phiên bản) | Mục đích |
|---|---|---|
| Gửi yêu cầu mạng | `http` (^1.7.0) | Viết lớp giới hạn thời gian chờ. Gói này vốn đã có sẵn do Supabase kéo theo, giờ khai báo trực tiếp |

## 7. Kiểm thử
| Lệnh | Kết quả |
|---|---|
| `flutter analyze` | No issues found |
| `flutter test` | 152/152 qua (trước Phase 7 là 75) |
| `flutter build apk --release --dart-define-from-file=env.json` | Built app-release.apk (54.1MB) |
| `apksigner verify --print-certs` | `CN=EWU Nhom 4` |

Các test cho lỗi 5, 6, 8, 9, 10 đã chạy thử trên code cũ và **hỏng đúng như mong đợi**, nên chúng thật sự bắt được lỗi.

**Thiết bị đã thử**
| Thiết bị | Android | Kích thước | Kết quả |
|---|---|---|---|
| Máy ảo `Medium_Phone_API_37.0` | 17 | 1080×2400 (411 dp) | Chạy được vòng học |
| Cùng máy ảo, chỉnh 360 dp và chữ 1.3 | 17 | 360 dp | Tab Hôm nay không tràn; nhãn "Tài khoản" ở thanh dưới sát mép phải |
| Điện thoại thật | **(chưa thử: cần ghi hãng, Android, kích thước)** | | |

**Máy chủ mô phỏng là gì?** Lúc thử chưa có `env.json` và không nên ghi dữ liệu thử lên Supabase chung. Một chương trình nhỏ trên máy tính chạy PostgreSQL trong bộ nhớ, nạp đúng migration, RLS và dữ liệu mẫu của repo. Nó không phải Supabase thật nên **không thay được** bước thử với dự án thật. Với Supabase thật, APK mở lên và in `Supabase: kết nối thành công`; chưa đăng nhập.

**Vòng học trên máy ảo:** ôn 10 thẻ (Khó 3, Vừa 3, Dễ 4), làm bài ngữ pháp đúng 7/8 câu. Cơ sở dữ liệu ghi `cards_reviewed = 10`, `exercises_done = 8`, `correct_answers = 7`, 10 dòng nhật ký ôn, 8 lần làm bài: khớp với màn hình.

**Trạng thái từng màn hình**
| Màn hình | Đang tải | Trống | Lỗi / mất mạng | Có dữ liệu |
|---|---|---|---|---|
| Đăng nhập | Chưa xem trên máy | Không có | Sai mật khẩu: đạt. Mất mạng: chưa kiểm chứng | Đạt |
| Đăng ký | Chưa xem trên máy | Không có | Chưa kiểm chứng trên máy | Đạt |
| Quên mật khẩu | Chưa kiểm chứng | Không có | Chưa kiểm chứng | Chưa kiểm chứng (cần email thật) |
| Hôm nay | Đạt | Đạt (tài khoản mới) | Đạt | Đạt |
| Từ vựng | Đạt | Không có | Đạt | Đạt |
| Ôn thẻ | Test tự động | Test tự động | Test tự động | Đạt |
| Ngữ pháp, làm bài | Đạt | Không có | Danh sách: đạt. Làm bài: chưa kiểm chứng trên máy | Đạt |
| Tiến độ | Đạt | Chưa xem trên máy | Đạt | Đạt |
| Tài khoản | Đạt | Không có | Đạt | Đạt |

Máy chủ ngắt kết nối: báo lỗi trong vài giây. Máy chủ im lặng: báo lỗi sau khoảng 28 giây (hai lần chờ 12 giây cộng thời gian mở app).

## 8. Khó khăn
| Vấn đề | Nguyên nhân | Cách xử lý | Bài học |
|---|---|---|---|
| Danh sách xếp ngược mà 75 test cũ không phát hiện | `.order()` của Supabase cho Dart mặc định giảm dần, ngược với SQL; test dùng dữ liệu giả đã xếp sẵn | Thêm test xem địa chỉ app thật sự gửi đi | Phải chạy app với cơ sở dữ liệu thật, test với dữ liệu giả là chưa đủ |
| Chế độ máy bay trên máy ảo không cắt được đường tới máy tính | Máy ảo nối tới máy tính qua đường riêng | Không tính lần thử đó, cho máy chủ mô phỏng tự ngắt kết nối | Kiểm tra xem phép thử có thật sự tạo ra tình huống cần thử không |
| Máy ảo không tìm thấy địa chỉ Supabase | Máy ảo lấy nhầm máy chủ DNS | Bật máy ảo kèm `-dns-server 8.8.8.8,1.1.1.1` | Lỗi mạng chưa chắc do app |

## 9. Đối chiếu tiêu chí
| Tiêu chí | Kết quả | Bằng chứng |
|---|---|---|
| APK release chạy trọn vòng học trên điện thoại thật | **Chưa đạt** | Mới chạy trên máy ảo với máy chủ mô phỏng |
| Có tag `v1.0-core` trên `main` | **Chưa đạt** | Chờ tiêu chí trên |
| README đủ để người ngoài nhóm chạy được | Chưa kiểm chứng | Đã viết đủ bước; chưa có người ngoài làm thử |
| Đủ ảnh màn hình lõi | Đạt một phần | 25 ảnh trên máy ảo; thiếu Quên mật khẩu, Quản trị |

## 10. Minh chứng cần có
Thư mục `docs/screenshots/phase-07/`. Ảnh dưới đây **đã chụp** trên máy ảo, dữ liệu từ máy chủ mô phỏng (cùng dữ liệu mẫu của repo). Muốn thay bằng ảnh điện thoại thật thì cắm máy và chạy `adb exec-out screencap -p > docs/screenshots/phase-07/<tên file>` trong **Git Bash** (PowerShell làm hỏng file ảnh).

| Tên file | Màn hình hoặc thao tác | Dùng cho mục |
|---|---|---|
| `01-dang-nhap.png`, `21-dang-nhap-sai.png` | Đăng nhập; sai mật khẩu | 2.2 Đăng nhập |
| `02-dang-ky.png` | Đăng ký đã điền | 2.2 Đăng ký |
| `03-hom-nay-tai-khoan-moi.png`, `03-hom-nay-dang-hoc.png`, `03b-hom-nay-sau-khi-on.png` | Hôm nay: tài khoản mới, có thẻ cần ôn, đã ôn xong | 2.2 Hôm nay |
| `04-tu-vung-chua-hoc.png`, `05-tu-vung-da-hoc.png` | Danh sách bộ từ. `04` chụp **trước** khi sửa lỗi thứ tự nên cần chụp lại | 2.2 Từ vựng |
| `06-on-the-mat-truoc.png`, `07-on-the-mat-sau.png`, `08-tong-ket-luot-on.png` | Ôn thẻ | 2.2 Flashcard |
| `09-ngu-phap-danh-sach.png`, `10-ngu-phap-ly-thuyet.png` | Danh sách bài, lý thuyết | 2.2 Ngữ pháp |
| `11-tra-loi-sai-giai-thich.png`, `12-bai-dien-tu-dung.png`, `13-bai-trac-nghiem.png`, `14-bai-sap-xep-cau.png`, `15-ket-qua-ngu-phap.png` | Làm bài và kết quả | 2.2 Ngữ pháp |
| `16-tien-do.png` | Tiến độ, biểu đồ 7 ngày | 2.2 Tiến độ |
| `17-them-the.png`, `18-tu-vung-sau-khi-them.png` | Tự tạo thẻ | 2.2 Thẻ của tôi |
| `19-tai-khoan.png`, `20-xac-nhan-dang-xuat.png` | Tài khoản, đăng xuất | 2.2 Tài khoản |
| `22-mat-mang.png` | Mất mạng, nút "Thử lại" | 2.2 Xử lý lỗi |
| `23-man-nho-chu-lon.png` | Màn 360 dp, chữ 1.3 | Kiểm thử |

**Bạn cần tự chụp:** Quên mật khẩu (nhập email, email có mã, nhập mã), tài khoản admin và màn Quản trị, ảnh app chạy trên điện thoại thật.

## 11. Dòng cho bảng 2.1b
| STT | Module | Chức năng | Trạng thái |
|---|---|---|---|
| 24 | Hôm nay | Chuỗi ngày học (streak), số thẻ cần ôn, nút "Bắt đầu học" | Chưa hoàn thiện |
| 25 | Tiến độ | Streak hiện tại, streak dài nhất, số từ đã thuộc, tổng thời gian học | Chưa hoàn thiện |
| 26 | Tiến độ | Biểu đồ cột 7 ngày gần đây | Chưa hoàn thiện |
| 27 | Toàn app | Báo lỗi và nút "Thử lại" khi mất mạng hoặc máy chủ không trả lời | Chưa hoàn thiện |

**Tổng hợp toàn bộ chức năng lõi**
| Nhóm | STT | Tình trạng thật |
|---|---|---|
| Hoàn thành | 1, 2, 3 | Đã kiểm tra trên cơ sở dữ liệu thật ở Phase 2 |
| Chạy được trên máy ảo, chờ điện thoại thật | 5, 6, 8, 11–14, 16–27 | 16: mới thử tạo thẻ. 8: chưa thử sửa tên |
| Chưa thử trên máy | 4, 7, 9, 15 | Tài khoản demo, quên mật khẩu, phân quyền admin, phát âm |
| Chưa làm | 10 | Đăng nhập Google |

## 12. Nháp mục 2.2
Bản nháp chi tiết của Tài khoản, Flashcard, Ngữ pháp nằm ở mục 12 của báo cáo Phase 3, 4, 6. Dưới đây gắn ảnh đã có và bổ sung phần còn thiếu.

**Chức năng:** Đăng ký → [ảnh: `02-dang-ky.png`] → **Mô tả:** Người dùng nhập tên hiển thị, email, mật khẩu (ít nhất 8 ký tự) và nhập lại mật khẩu, rồi bấm "Tạo tài khoản". Ô sai được báo ngay dưới ô đó. Nếu dự án Supabase tắt xác nhận email thì app vào thẳng tab Hôm nay; nếu bật thì app nhắc mở email để xác nhận rồi đăng nhập.

**Chức năng:** Đăng nhập → [ảnh: `01-dang-nhap.png`, `21-dang-nhap-sai.png`] → **Mô tả:** Người dùng nhập email, mật khẩu rồi bấm "Đăng nhập". Sai thì app báo "Email hoặc mật khẩu không đúng.". Đúng thì vào tab Hôm nay, và lần sau mở app không phải đăng nhập lại.

**Chức năng:** Quên mật khẩu → [ảnh: cần chụp] → **Mô tả:** Dùng bản nháp ở báo cáo Phase 3.

**Chức năng:** Tài khoản và đăng xuất → [ảnh: `19-tai-khoan.png`, `20-xac-nhan-dang-xuat.png`] → **Mô tả:** Tab Tài khoản hiện tên hiển thị (chạm để sửa), email và vai trò. Bấm "Đăng xuất" thì app hỏi lại trước khi đăng xuất.

**Chức năng:** Hôm nay → [ảnh: `03-hom-nay-tai-khoan-moi.png`, `03-hom-nay-dang-hoc.png`, `03b-hom-nay-sau-khi-on.png`] → **Mô tả:** Màn hình đầu tiên sau khi đăng nhập. Phần trên hiện số ngày học liên tiếp và nhắc đã học hôm nay hay chưa. Phần giữa hiện số thẻ cần ôn, bấm "Bắt đầu học" để ôn ngay. Phần dưới gợi ý bài ngữ pháp đầu tiên chưa làm xong. Người dùng mới chưa học bộ nào thì thấy nút "Chọn bộ từ để bắt đầu".

**Chức năng:** Từ vựng → [ảnh: `04-tu-vung-chua-hoc.png`, `05-tu-vung-da-hoc.png`] → **Mô tả:** Danh sách gồm "Thẻ của tôi" và các bộ từ chung, mỗi bộ có trình độ, số từ và số thẻ đến hạn. Bấm "Học bộ này" để đưa cả bộ vào lịch ôn và bắt đầu ôn ngay.

**Chức năng:** Ôn flashcard → [ảnh: `06-on-the-mat-truoc.png`, `07-on-the-mat-sau.png`, `08-tong-ket-luot-on.png`] → **Mô tả:** Mặt trước hiện từ, phiên âm, loại từ. Chạm, vuốt hoặc bấm "Lật thẻ xem nghĩa" để xem nghĩa và câu ví dụ. Người dùng chọn Khó, Vừa hoặc Dễ; mỗi nút ghi sẵn số ngày sẽ ôn lại. Ôn hết thì app hiện số thẻ, thời gian và số lần chọn từng mức.

**Chức năng:** Thẻ của tôi → [ảnh: `17-them-the.png`, `18-tu-vung-sau-khi-them.png`] → **Mô tả:** Người dùng nhập từ tiếng Anh, nghĩa tiếng Việt, có thể thêm loại từ và câu ví dụ. Thẻ mới tự vào danh sách ôn, vẫn theo giới hạn 10 thẻ mới mỗi ngày.

**Chức năng:** Ngữ pháp → [ảnh: `09-ngu-phap-danh-sach.png` đến `15-ket-qua-ngu-phap.png`] → **Mô tả:** Người dùng chọn bài, đọc lý thuyết ngắn rồi làm 8 câu thuộc ba dạng: điền từ, trắc nghiệm, sắp xếp câu. Trả lời sai thì app hiện đáp án đúng và giải thích tiếng Việt. Cuối bài hiện số câu đúng và thời gian.

**Chức năng:** Tiến độ → [ảnh: `16-tien-do.png`] → **Mô tả:** Bốn ô số liệu: streak hiện tại, streak dài nhất, số từ đã thuộc (khoảng ôn từ 21 ngày trở lên) và tổng thời gian học. Bên dưới là biểu đồ cột 7 ngày gần đây, mỗi cột là số thẻ đã ôn cộng số câu ngữ pháp đã làm; chạm vào cột để xem chi tiết.

**Chức năng:** Xử lý mất mạng → [ảnh: `22-mat-mang.png`] → **Mô tả:** Không tải được dữ liệu thì màn hình báo kiểm tra kết nối và có nút "Thử lại". Lưu không được thì app giữ nguyên thẻ hoặc câu trả lời để người dùng bấm lại.

## 13. Hạn chế và việc còn nợ
- Chưa thử trên điện thoại thật, chưa đăng nhập với Supabase thật, chưa nghe thử phát âm.
- Supabase của nhóm đang **bật** xác nhận email. Đăng ký mới sẽ phải mở email; nên tắt khi phát triển như README hướng dẫn.
- Câu ngữ pháp và thẻ tự tạo: nếu máy chủ đã lưu mà app báo lỗi, bấm lại có thể bị ghi hai lần (lỗi 9 mới sửa cho lượt ôn thẻ).
- Thông báo lỗi khi ôn thẻ che 3 nút đánh giá trong khoảng 4 giây.
- Supabase trả tối đa 1000 dòng mỗi lần. Người dùng có hơn 1000 thẻ hoặc 1000 lần làm bài sẽ thấy số đếm thiếu.
- App chỉ có giao diện sáng. Màn Quản trị mới là khung trống (Phase 8.5). Đăng nhập Google chưa làm.

## 14. Bàn giao cho phase sau
- Trước khi gắn tag: cài APK lên điện thoại thật, chạy vòng học, thử chế độ máy bay, bổ sung tên, MSSV và thiết bị vào báo cáo. Sau đó mở PR, merge bằng merge commit và gắn tag `v1.0-core` trên `main`.
- Khóa ký và `android/key.properties` phải được sao lưu ở nơi an toàn ngoài repo.
- Sau một lượt ôn, gọi `refreshAfterReview(container)`. Số thẻ đến hạn lấy từ `totalDue()`. Đổi ngày chỉ qua `lib/core/utils/study_day.dart`.
- Gọi `.order()` phải ghi rõ `ascending`.

## 15. Chuẩn bị vấn đáp
1. **Vì sao trước đây mất mạng thì app quay mãi?** Riverpod tự thử lại 10 lần và Supabase thử lại 3 lần cho mỗi lần đó, trong lúc ấy màn hình vẫn ở trạng thái đang tải. Nhóm tắt phần tự thử lại và đặt giới hạn 12 giây.
2. **Mạng chậm, bấm lưu hai lần thì có bị tính hai lượt ôn không?** Không. Trước khi gửi lại, app hỏi máy chủ ngày ôn của thẻ; nếu đã đúng bằng ngày vừa gửi thì lần trước đã lưu, app không gửi nữa.
3. **Vì sao APK release phải ký bằng khóa riêng?** Android chỉ cho cài đè bản mới khi cùng chữ ký với bản cũ. Khóa debug mỗi máy một khác nên không dùng để phát hành.
4. **Khóa Supabase nằm trong APK có nguy hiểm không?** Đó là khóa publishable, được phép công khai. Dữ liệu được bảo vệ bằng RLS: mỗi người chỉ đọc được dòng của mình. Khóa `service_role` không bao giờ đưa vào app.
5. **Test tự động qua hết mà vẫn có lỗi thứ tự, vì sao?** Test cũ dùng dữ liệu giả đã xếp sẵn nên không chạm tới câu truy vấn thật. Nhóm thêm test kiểm tra đúng yêu cầu app gửi đi.
