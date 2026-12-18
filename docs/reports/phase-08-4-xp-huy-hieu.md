# Báo cáo Phase 8.4: XP và huy hiệu

## 1. Tóm tắt
Ôn một thẻ được 10 XP, trả lời đúng một câu ngữ pháp được 20 XP; XP lưu vào `daily_stats.xp` trong cùng giao dịch với lượt ôn hoặc lần làm bài. Có 6 huy hiệu theo mốc, xét lại sau mỗi buổi học chỉ từ dữ liệu đã lưu, hiện hộp thoại chúc mừng khi nhận và không trao trùng. Đã chạy đúng trên **máy ảo** Android 17 với **Supabase chung của nhóm**, cả bản debug lẫn APK release. **Chưa thử trên điện thoại thật.**

## 2. Thông tin chung
| Mục | Nội dung |
|---|---|
| Phase | Phase 8.4: XP và huy hiệu |
| Bắt đầu – kết thúc | 18/12/2026 (code, thử trên máy ảo, báo cáo); còn bước thử trên điện thoại thật |
| Người thực hiện | **(cần bổ sung họ tên, MSSV)**, Git trên máy: `dangvo0509 <dangvo0509@gmail.com>`. Code và báo cáo có trợ giúp của Claude Code |
| Nhánh | `feature/xp-badges` |
| Pull request | **Chưa mở** (nhánh chưa push) |

**Khác với prompt:** tag `v1.0-core` chưa có (xem báo cáo Phase 7), nên nhánh tách từ `main` (`3adbc84`, gồm Phase 7 và 8.1). Sau đó đã gộp `main` mới (`b894e37`, Phase 8.2 bài đọc và 8.3 từ điển của bạn Kiệt) vào nhánh; bài đọc và tra từ chỉ thêm thẻ riêng nên không cộng XP.

| Hash | Thông điệp |
|---|---|
| `b35c73b` | feat: badges tables and XP in the review and exercise functions |
| `773ade4` | feat: pure XP amounts and badge rules with unit tests |
| `d95561b` | feat: award badges after a session, show XP and badge grid on Progress |
| (commit báo cáo) | docs: bao cao phase-08-4 |

## 3. Việc đã làm
| Việc | Trạng thái | File chính | Ghi chú |
|---|---|---|---|
| Hàm Dart thuần tính XP và điều kiện huy hiệu + unit test | Xong | `lib/features/gamification/domain/gamification.dart`, `test/features/gamification_test.dart` | 10 XP/thẻ, 20 XP/câu đúng, 0 XP/câu sai; 8 test |
| Migration `badges`, `user_badges` + RLS + 6 huy hiệu | Xong | `supabase/migrations/20261218000001_xp_badges.sql` | Khóa chính (user_id, badge_id) chặn nhận trùng; huy hiệu nằm trong migration vì là dữ liệu tham chiếu |
| Cộng XP trong RPC ôn thẻ và làm bài | Xong | cùng migration; `flashcard_repository.dart`, `grammar_repository.dart` | Thêm tham số `p_xp` (mặc định 0); không sửa migration cũ |
| Xét huy hiệu sau mỗi buổi học, hộp thoại chúc mừng | Xong | `lib/features/gamification/providers/badge_providers.dart`, `presentation/badge_widgets.dart` | Gắn vào màn tổng kết ôn thẻ và màn kết quả ngữ pháp |
| Tổng XP, XP hôm nay, lưới huy hiệu ở tab Tiến độ | Xong | `lib/features/progress/presentation/progress_screen.dart` | Đã nhận sáng, chưa nhận mờ; chạm để xem điều kiện |
| Hiện "+N XP" ở màn tổng kết | Xong | `review_screen.dart`, `practice_screen.dart` | Thêm ngoài checklist |
| Tính lại XP cho dữ liệu cũ | Xong | cùng migration (mục 3) | `xp = cards_reviewed*10 + correct_answers*20` cho các dòng `xp = 0` |
| Kiểm tra SQL | Một phần | `supabase/tests/xp_badges_check.sql` | Đã viết; **chưa chạy** trên DB chung |
| Thử trên điện thoại thật | Chưa | | Cần người có điện thoại |

## 4. Quyết định kỹ thuật
| Quyết định | Lý do | Phương án đã cân nhắc nhưng không chọn |
|---|---|---|
| XP tính ở Dart, gửi lên qua `p_xp`; máy chủ chỉ cộng | Đúng quyết định đã chốt ("XP tính ở app"), một chỗ định nghĩa số XP | Máy chủ tự tính XP trong RPC: chống gian lận tốt hơn nhưng trái quyết định đã chốt |
| Máy chủ giới hạn `p_xp` trong 0–100 mỗi lượt | App bị sửa cũng không cộng được số khổng lồ trong một lần | Không giới hạn |
| `drop function` rồi tạo lại với tham số mới có giá trị mặc định | `create or replace` không đổi được danh sách tham số. Có mặc định nên bản app cũ (chưa gửi `p_xp`) vẫn chạy, chỉ không có XP | Giữ hàm cũ và thêm hàm mới tên khác: hai đường ghi song song dễ lệch |
| Huy hiệu streak xét theo **streak dài nhất** | Đã đạt mốc thì giữ huy hiệu dù hôm nay streak về 0 | Streak hiện tại: hôm sau nghỉ học thì điều kiện "mất" dù huy hiệu đã có |
| "Thuộc N từ" dùng `countMastered()` (cùng điều kiện `isMastered()` của Phase 4) | Đúng yêu cầu "một định nghĩa duy nhất" | Đếm riêng trong phần huy hiệu |
| Lưu huy hiệu bằng `upsert ... ignoreDuplicates` và chỉ chúc mừng những dòng thực sự được thêm | Hai máy xét cùng lúc cũng không trao trùng, không chúc mừng hai lần | Kiểm tra trước rồi insert: có khe hở giữa hai bước |
| Lỗi mạng khi xét huy hiệu thì bỏ qua | Huy hiệu không mất, buổi học sau xét lại; không làm phiền người học | Báo lỗi: thông báo khó hiểu ngay sau màn "Hoàn thành" |
| Lưới huy hiệu tải riêng với số liệu dashboard | Lỗi tải huy hiệu không che mất streak và biểu đồ | Gộp vào `dashboardProvider` |
| Tên lớp `AppBadge` | `Badge` trùng widget có sẵn của Material | |

## 5. Thay đổi cơ sở dữ liệu
File `supabase/migrations/20261218000001_xp_badges.sql` (**đã chạy trên DB chung** ngày 18/12/2026):
- Bảng `badges` (id, code duy nhất, name, description, icon, rule jsonb, sort_order). RLS: ai đăng nhập cũng đọc; chỉ `is_admin()` sửa.
- Bảng `user_badges` (user_id, badge_id, earned_at; khóa chính user_id + badge_id). RLS: chỉ đọc và thêm của chính mình; không ai sửa/xóa từ app.
- 6 huy hiệu: `first_review` (ôn lần đầu), `streak_3`, `streak_7`, `mastered_50`, `mastered_100`, `grammar_3` (xong 3 bài ngữ pháp).
- Hàm `record_review(..., p_xp int default 0)` và `record_exercise_attempt(..., p_xp int default 0)` thay hàm cũ; cộng `daily_stats.xp`.
- Tính lại `daily_stats.xp` cho lịch sử cũ.

`supabase/demo_progress.sql`: XP ngày mẫu tính đúng 10/20; xóa `user_badges` của người học demo để hộp thoại chúc mừng hiện lại khi quay video.

## 6. Thư viện và công nghệ mới dùng
Không thêm gói mới. Dùng sẵn: Riverpod (`FutureProvider`), supabase_flutter (`upsert` với `ignoreDuplicates`), Material 3 (`AlertDialog`, `CircleAvatar`).

## 7. Kiểm thử
**Lệnh tự động** (nhánh gộp `test/phase-08-4-8-5`, gồm cả Phase 8.5):
- `flutter analyze`: No issues found.
- `flutter test`: **199/199 qua**. Phase này thêm 12 test: `gamification_test.dart` (8: số XP, từng loại điều kiện, mốc biên, loại điều kiện lạ, không trao lại, giữ thứ tự) và `gamification_screens_test.dart` (4: tổng XP/XP hôm nay và lưới 6 huy hiệu trên màn 360 px, chạm huy hiệu chưa nhận, lỗi tải huy hiệu có nút Thử lại, hộp thoại chúc mừng).

**Thử thủ công:** máy ảo Medium Phone API 37 (Android 17), bản debug và **APK release**, Supabase chung của nhóm, tài khoản `learner@example.com`. Thao tác qua mobile-mcp.

| Bước | Kết quả thấy trên app |
|---|---|
| Trước khi học | Tổng 1460 XP (lịch sử cũ đã được tính lại), XP hôm nay 20; Huy hiệu 0/6, tất cả mờ |
| Ôn 2 thẻ ở "Thẻ của tôi" | Màn tổng kết "+20 XP"; hộp thoại "Chúc mừng! Bạn nhận 3 huy hiệu mới": Bước đầu tiên, Lửa nhỏ, Lửa bền bỉ (người học có streak 8 ngày) |
| Tab Tiến độ | Tổng 1480 XP, hôm nay 40 XP; Huy hiệu 3/6, 3 cái sáng màu |
| Làm bài Present Simple 9 câu, cố ý sai 1 câu | Câu sai báo đáp án và giải thích; kết quả "Đúng 8/9 câu · +160 XP"; **không** hiện lại hộp thoại huy hiệu |
| Tab Tiến độ | Tổng 1640 XP, hôm nay 200 XP; vẫn 3/6 (không trao trùng) |
| Debug Console | Không có lỗi |

**Vòng học lõi sau khi đổi RPC:** ôn thẻ (Khó/Vừa/Dễ, chuyển thẻ, màn tổng kết) và làm bài ngữ pháp cả 3 dạng (điền từ, sắp xếp, trắc nghiệm) đều chạy và lưu được với hàm mới. **APK release** (`flutter build apk --release`, 55.8 MB, ký khóa debug vì máy không có `android/key.properties`): mở được, giữ phiên đăng nhập, tab Tiến độ tải được.

| Màn hình | Đang tải | Trống | Lỗi mạng | Nhập sai | Màn 360 px |
|---|---|---|---|---|---|
| Lưới huy hiệu (tab Tiến độ) | Có vòng xoay (code) | "Chưa có huy hiệu nào." | Widget test: "Chưa tải được huy hiệu." + Thử lại | Không áp dụng | Widget test qua |
| Ô XP (tab Tiến độ) | Chung với dashboard | Người chưa học thấy trạng thái trống của tab | Chung với dashboard (Phase 5) | Không áp dụng | Widget test qua |
| Hộp thoại chúc mừng | Không áp dụng | Không hiện khi không có huy hiệu mới | Bỏ qua, xét lại buổi sau (chưa thử ngắt mạng thật) | Không áp dụng | Cuộn được khi nhiều huy hiệu |

## 8. Khó khăn và cách xử lý
| Vấn đề | Nguyên nhân | Cách xử lý | Bài học |
|---|---|---|---|
| Lỗi biên dịch "Badge is defined in two libraries" | Material 3 có widget `Badge` | Đổi tên lớp thành `AppBadge` | Tránh tên trùng widget của Flutter |
| Fake repository trong test cũ dùng `implements` với đúng chữ ký hàm | Thêm tham số XP vào `recordReview` sẽ làm hỏng các fake | Tính XP bên trong repository, không đổi chữ ký hàm public | Đổi ít bề mặt nhất có thể |
| App mới gọi RPC có `p_xp` sẽ lỗi nếu DB chưa có migration | PostgREST không tìm thấy hàm có tham số đó | Chạy migration trên DB chung **trước** khi cài app mới; kiểm tra bằng gọi thử RPC | Thứ tự triển khai: DB trước, app sau |
| Build Android lỗi "Could not close incremental caches" | Dự án ở ổ D, pub cache ở ổ C | `GRADLE_OPTS=-Dorg.gradle.project.kotlin.incremental=false`, xóa `build/*/kotlin` | Đã có trong README |

## 9. Đối chiếu tiêu chí hoàn thành
| Tiêu chí | Kết quả | Minh chứng |
|---|---|---|
| Ôn thẻ và làm bài thấy XP tăng | **Đạt** (máy ảo) | 1460 → 1480 → 1640; ảnh 01, 03, 04 |
| Đạt mốc thì hiện hộp thoại và huy hiệu sáng lên | **Đạt** (máy ảo) | Ảnh 02, 03 |
| Không nhận trùng | **Đạt** | Buổi học thứ hai không hiện lại; vẫn 3/6; khóa chính `user_badges`; unit test |
| Test XP và điều kiện huy hiệu qua | **Đạt** | 12 test mới, 199/199 qua |
| Chạy trên điện thoại thật | **Chưa đạt** | Chưa thử |

## 10. Minh chứng cần có
Thư mục `docs/screenshots/phase-08-4/`. Chụp trên máy ảo bằng `adb exec-out screencap -p > file.png` trong **Git Bash** (PowerShell làm hỏng ảnh).

| Tên file | Nội dung | Dùng cho | Trạng thái |
|---|---|---|---|
| `01-tong-ket-cong-xp.png` | Màn tổng kết ôn thẻ "+20 XP" | 2.2 | **Đã chụp** |
| `02-hop-thoai-huy-hieu.png` | Hộp thoại nhận 3 huy hiệu | 2.2 | **Đã chụp** |
| `03-tien-do-xp-luoi-huy-hieu.png` | Tab Tiến độ: Tổng XP, XP hôm nay, Huy hiệu 3/6 | 2.2 | **Đã chụp** |
| `04-ket-qua-ngu-phap-cong-xp.png` | Kết quả bài "Đúng 8/9 · +160 XP" | 2.2 | **Đã chụp** |
| `05-chi-tiet-huy-hieu.png` | Chạm một huy hiệu chưa nhận để xem điều kiện | 2.2 | Bạn cần chụp |
| (không phải ảnh) | Kết quả `supabase/tests/xp_badges_check.sql` trong SQL Editor: "ALL CHECKS PASSED" | Kết luận | Bạn cần chạy và chụp |
| (không phải ảnh) | Bảng `badges` trên Supabase dashboard | 2.1a | Tùy chọn |

## 11. Dòng cho bảng chức năng 2.1b
| STT | Module | Chức năng | Trạng thái |
|---|---|---|---|
| 32 | XP và huy hiệu | Cộng XP khi ôn thẻ (10) và trả lời đúng câu ngữ pháp (20); xem tổng XP và XP hôm nay | Chưa hoàn thiện |
| 33 | XP và huy hiệu | 6 huy hiệu theo mốc, hộp thoại chúc mừng, lưới huy hiệu (đã nhận / chưa nhận) | Chưa hoàn thiện |

"Chưa hoàn thiện" theo quy ước của nhóm: đã chạy đúng trên máy ảo với Supabase thật, chưa thử điện thoại thật.

## 12. Nháp mục 2.2
**Chức năng:** Cộng XP sau mỗi buổi học → [ảnh: `01-tong-ket-cong-xp.png`, `04-ket-qua-ngu-phap-cong-xp.png`] → **Mô tả:** người học ôn thẻ hoặc làm bài ngữ pháp như bình thường. Mỗi thẻ đã ôn được 10 XP, mỗi câu ngữ pháp đúng được 20 XP, câu sai không có XP. XP được lưu cùng lúc với kết quả ôn hoặc làm bài nên không bao giờ lệch nhau. Hết buổi, màn tổng kết hiện số XP vừa nhận (ví dụ "+20 XP" sau 2 thẻ). Nếu mất mạng khi lưu, app báo "Chưa lưu được" và giữ nguyên thẻ/câu để bấm lại, không cộng XP hai lần.

**Chức năng:** Nhận huy hiệu → [ảnh: `02-hop-thoai-huy-hieu.png`] → **Mô tả:** khi kết thúc buổi ôn hoặc bài ngữ pháp, app xét 6 mốc từ dữ liệu đã lưu: ôn lần đầu, học 3 và 7 ngày liên tiếp, thuộc 50 và 100 từ, hoàn thành 3 bài ngữ pháp. Đạt mốc mới thì hiện hộp thoại "Chúc mừng!" kèm tên và mô tả huy hiệu. Mỗi huy hiệu chỉ nhận một lần; buổi sau không chúc mừng lại. Nếu mạng lỗi lúc xét, app bỏ qua và xét lại ở buổi sau, huy hiệu không mất.

**Chức năng:** Xem XP và huy hiệu ở tab Tiến độ → [ảnh: `03-tien-do-xp-luoi-huy-hieu.png`] → **Mô tả:** tab Tiến độ có thêm ô Tổng XP và XP hôm nay, và lưới 6 huy hiệu: cái đã nhận sáng màu, cái chưa nhận mờ, tiêu đề ghi số đã nhận (ví dụ 3/6). Chạm vào một huy hiệu để xem điều kiện. Kéo xuống để tải lại. Không tải được huy hiệu thì chỉ ô huy hiệu báo lỗi kèm nút "Thử lại", các số liệu khác vẫn hiện.

## 13. Hạn chế và việc còn nợ
- XP tính ở app: người rành kỹ thuật có thể tự cộng XP cho mình (máy chủ giới hạn 100 XP mỗi lần gọi). Chấp nhận cho đồ án.
- Làm lại một bài ngữ pháp vẫn được cộng XP cho mỗi câu đúng.
- Hai bảng mới chưa thu hồi quyền của vai trò `anon` như migration `api_grants`. RLS chỉ cho `authenticated` nên người chưa đăng nhập vẫn không đọc được (đã thử: máy chủ trả "permission denied"); nên thêm một migration nhỏ cho đồng nhất.
- Người chưa học buổi nào thấy trạng thái trống của tab Tiến độ, nên chưa thấy lưới huy hiệu.
- Huy hiệu `mastered_50`, `mastered_100`, `grammar_3` mới kiểm bằng unit test, chưa đạt mốc thật trên máy.
- Chưa ngắt mạng thật trên máy ảo khi xét huy hiệu.
- Chưa chạy `xp_badges_check.sql` trên DB chung; chưa thử điện thoại thật.

## 14. Bàn giao cho phase sau
- XP: `xpForReview()`, `xpForExercise()` trong `lib/features/gamification/domain/gamification.dart`. Thêm loại hoạt động mới (vd nói mức 1) thì thêm hàm ở đây và truyền `p_xp` vào RPC của hoạt động đó.
- Huy hiệu: thêm dòng vào bảng `badges` bằng migration mới; loại điều kiện mới thì thêm nhánh trong `meetsBadgeRule()` và số liệu vào `BadgeProgress`.
- Xét huy hiệu sau một buổi học mới: bọc màn kết quả bằng `BadgeCheck` (`badge_widgets.dart`).
- Provider: `badgesProvider`, `checkNewBadges(container)`; repository: `BadgeRepository`.
- Số liệu: `Dashboard.totalXp`, `DailyStat.xp`.
- **Triển khai:** chạy migration lên DB trước rồi mới phát hành app; chạy lại `demo_progress.sql` trước khi quay video.

## 15. Chuẩn bị vấn đáp
1. **XP được lưu ở đâu, có lệch với số lần ôn không?** Lưu vào `daily_stats.xp` trong cùng một hàm SQL (một transaction) với lượt ôn hoặc lần làm bài, nên hoặc cả hai được lưu hoặc không cái nào.
2. **Làm sao không nhận một huy hiệu hai lần?** Khóa chính `(user_id, badge_id)` của `user_badges`; app dùng upsert bỏ qua dòng trùng và chỉ chúc mừng những dòng máy chủ thật sự thêm.
3. **Người dùng có gian lận XP được không?** Có thể, vì XP do app tính (quyết định của nhóm để giữ logic ở Dart và test được). Máy chủ giới hạn 100 XP mỗi lần gọi; muốn chặn hẳn thì chuyển việc tính XP vào hàm SQL.
4. **Sao huy hiệu streak dùng streak dài nhất?** Huy hiệu là thành tích đã đạt; nghỉ một ngày không làm mất thành tích, và tránh trường hợp đã có huy hiệu mà điều kiện lại "sai".
5. **Bản app cũ có hỏng khi DB đổi hàm không?** Không. Tham số `p_xp` có giá trị mặc định 0 nên lời gọi cũ vẫn chạy, chỉ không cộng XP.
