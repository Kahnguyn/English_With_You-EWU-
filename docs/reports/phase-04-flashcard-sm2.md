# Báo cáo Phase 4: Flashcard, SM-2 và phát âm

## 1. Tóm tắt
Đã viết xong và kiểm thử tự động toàn bộ phần code của phase: hàm SM-2 bằng Dart thuần (12 unit test), các hàm phía máy chủ `record_review` / `start_deck` cùng trigger tự tạo thẻ ôn (đã push lên Supabase và chạy kiểm tra thật trên CSDL, kết quả `ALL CHECKS PASSED`), màn danh sách bộ từ, màn ôn thẻ có lật thẻ, 3 nút kèm số ngày ôn lại, tổng kết, phát âm `en-US`, và "Thẻ của tôi" có tạo/sửa/xóa. `flutter analyze` sạch, `flutter test` 30/30 qua. **Chưa thao tác trên máy ảo hay điện thoại thật**: app đã build và chạy tới màn Đăng nhập trên máy ảo, nhưng phần thử tay bị bỏ qua, nên các tiêu chí cần thao tác thật (phát âm trên điện thoại, ôn hết thẻ trong app) còn "chưa kiểm chứng".

## 2. Thông tin chung
| Mục | Nội dung |
|---|---|
| Phase | Phase 4: Flashcard, SM-2 và phát âm |
| Bắt đầu | 16/12/2026 (commit `e81a4a3`) |
| Kết thúc | Code merge vào `main` ngày 16/12/2026 (PR #4); còn bước thử trên thiết bị và chụp ảnh |
| Người thực hiện | **(cần bổ sung họ tên, MSSV)**, tài khoản Git `nguyenkha07112006` |
| Nhánh | `feature/flashcard-sm2` (tách từ `main` sau PR #3) |
| Pull request | [#4](https://github.com/Kahnguyn/English_With_You-EWU-/pull/4) `feature/flashcard-sm2` → `main`, merge bằng merge commit (merge theo yêu cầu nhóm, trước khi thử tay trên thiết bị) |

Commit chính:
| Hash | Thông điệp |
|---|---|
| `e81a4a3` | feat: SM-2 scheduling with Vietnam study-day due dates |
| `54fcfdf` | feat: record_review and start_deck RPCs, auto-enroll own words |
| `1634cb5` | feat: flashcard repository, due-card queue with daily new-card limit, TTS speaker |
| `3cf43b8` | feat: deck list, review screen with SM-2 buttons and summary, my cards CRUD |
| (commit báo cáo) | docs: bao cao phase-04 |

## 3. Việc đã làm
| Việc | Trạng thái | File chính | Ghi chú |
|---|---|---|---|
| Hàm Dart thuần `scheduleReview(card, rating, now)` trả ease, interval, repetitions, due_at mới | Xong | `lib/features/flashcard/domain/sm2.dart` | `ReviewRating` Khó = 2 / Vừa = 4 / Dễ = 5; Dễ lần đầu = 3 ngày (đã chốt) |
| Unit test SM-2 | Xong | `test/features/sm2_test.dart` | 12 test: từng nút với thẻ mới, Khó liên tiếp, sàn ease 1.3, Dễ liên tiếp tăng dần, đường Vừa 1 → 6 → 15 → 38, Khó sau chuỗi dài, due_at theo ngày học VN (23:30 và 00:30), mốc "đã thuộc" |
| Màn danh sách bộ từ (chung + của tôi), số từ, số thẻ đến hạn, nút "Học bộ này" (không tạo trùng) | Xong (code) | `lib/features/vocabulary/presentation/vocabulary_screen.dart`, RPC `start_deck` | "Học bộ này" hiện khi bộ còn từ chưa có thẻ; bấm xong mở luôn màn ôn bộ đó. Không tạo trùng nhờ `on conflict do nothing` (đã kiểm tra trên CSDL) |
| Truy vấn thẻ đến hạn hôm nay + giới hạn thẻ mới (hằng số 10) | Xong | `reviewQueueProvider` trong `lib/features/flashcard/providers/flashcard_providers.dart`, `buildReviewQueue()` | Đến hạn = `due_at` trước 00:00 ngày mai giờ người dùng (`endOfStudyDay()`); thẻ ôn trước, thẻ mới sau, thẻ mới = 10 − số thẻ mới đã ôn hôm nay |
| Màn ôn: mặt trước từ + phiên âm, chạm/vuốt để lật, nghĩa + ví dụ, 3 nút có khoảng cách, thanh tiến độ, tổng kết | Xong (code + widget test) | `lib/features/flashcard/presentation/review_screen.dart` | Tổng kết: số thẻ, thời gian, số lần Khó/Vừa/Dễ |
| Migration RPC `record_review(...)` một transaction, kiểm tra `auth.uid()` | Xong | `supabase/migrations/20261216000002_flashcard_review.sql` | Đã push; kiểm tra thật bằng `supabase/tests/flashcard_check.sql` |
| Đo duration_ms từ lúc hiện thẻ đến lúc bấm, trần 60 giây | Xong | `review_screen.dart` (`_cardWatch`), `maxReviewDurationMs` | Máy chủ cũng cắt trần 60 000 ms (đã kiểm tra: gửi 999 999 → lưu 60 000) |
| Nút phát âm từ và câu ví dụ, `en-US`, báo khi máy không có giọng | Xong (code) | `lib/core/tts/speaker.dart`, `AndroidManifest.xml` (khai báo `TTS_SERVICE`) | **Chưa thử trên thiết bị** |
| Form tự tạo thẻ (từ, nghĩa, loại từ, ví dụ), danh sách thẻ của tôi có sửa, xóa (xác nhận) | Xong (code) | `lib/features/flashcard/presentation/my_cards_screen.dart`, `card_form_screen.dart` | Báo "Bạn đã có thẻ cho từ này rồi." khi trùng từ |
| Thẻ mới tự có `user_cards` | Xong | trigger `words_enroll_owner` trong migration | Đã kiểm tra trên CSDL |
| Một hàm "từ đã thuộc" | Xong | `isMastered()`, `masteredIntervalDays = 21` trong `sm2.dart` | |
| Bổ sung seed để demo luôn có thẻ đến hạn | Xong | `supabase/demo_progress.sql` | Seed cũ đã có 4 thẻ đến hạn + 6 thẻ mới; thêm bước đưa thẻ riêng của người học trở lại lượt ôn khi chạy lại file |

## 4. Quyết định kỹ thuật
| Quyết định | Lý do | Phương án đã cân nhắc nhưng không chọn |
|---|---|---|
| Khó = 2 (quên), Vừa = 4, Dễ = 5 | Đã chốt trong prompt; Khó coi như quên nên mai gặp lại | Khó = 3 (vẫn tính là nhớ) |
| Lần ôn đầu: Dễ = 3 ngày, Vừa = 1 ngày, lần 2 = 6 ngày | Nhóm xác nhận 16/12; đúng mô tả "Dễ thì cách vài ngày" | SM-2 gốc (1 ngày dù chọn Dễ); kiểu Anki 4 ngày |
| `due_at` = 00:00 giờ người dùng của ngày ôn lại | Thẻ đến hạn cả ngày đó, không lệch theo giờ đã ôn; "đến hạn hôm nay" là một phép so sánh | `now + interval` (thẻ ôn lúc 22h thì 22h hôm sau mới hiện) |
| Thêm `startOfStudyDay()` / `endOfStudyDay()` vào `core/utils/study_day.dart` | Quy ước "đổi ngày học chỉ qua một chỗ trong core" | Tính ở từng màn |
| Tính SM-2 ở Dart, máy chủ chỉ lưu qua RPC `record_review` (security invoker, kiểm tra `auth.uid()` và chủ thẻ) | Đúng mô tả đề tài; gộp 3 thao tác ghi vào 1 transaction nên rớt mạng không có thẻ đổi ngày mà thiếu nhật ký | 3 lệnh ghi riêng từ app; tính SM-2 trong SQL |
| Máy chủ cắt `duration_ms` ở 60 000 | App bị sửa cũng không thổi phồng thời gian học | Chỉ cắt ở app |
| "Học bộ này" bằng RPC `start_deck` | Một lệnh, không tạo trùng (`on conflict do nothing`), RLS vẫn áp dụng | Upsert từ app (2 lượt gọi) |
| "Thẻ của tôi" = từ có `owner_id` = người dùng, `deck_id` trống; hiện như một bộ ảo | Không cần thêm bảng hay dòng `decks` cho từng người; Phase 8.2/8.3 thêm từ cũng vào đây | Tạo dòng `decks` riêng cho mỗi người dùng |
| Trigger `words_enroll_owner` tạo `user_cards` khi người dùng thêm từ riêng | Thẻ mới chắc chắn vào lượt ôn, kể cả từ thêm ở Phase 8.2/8.3 | App tự chèn `user_cards` sau khi thêm từ (2 lượt gọi, có thể lệch) |
| Giới hạn thẻ mới đếm bằng `review_logs` hôm nay có `interval_before_days = 0` | Chỉ thẻ chưa ôn lần nào mới có interval 0 (Khó đặt 1), không cần thêm cột | Thêm cột `first_reviewed_at` |
| `Profile` thêm `timezone`; provider chờ hồ sơ tải xong rồi mới tính "hôm nay" | Ngày học theo múi giờ người dùng (mặc định VN) | Viết cứng `Asia/Ho_Chi_Minh` |
| `clockProvider` thay cho `DateTime.now()` trong màn hình | Test cố định được giờ | Gọi `DateTime.now()` tại chỗ |
| Ôn xong mỗi thẻ gọi `refreshAfterReview(ref)` | Phase 5 chỉ cần thêm provider của mình vào hàm này | Invalidate rải rác |
| Xóa thẻ riêng xóa luôn lịch sử ôn của thẻ đó (cascade sẵn có) | Không đổi schema Phase 2; hộp xác nhận nói rõ điều này | Xóa mềm |

## 5. Thay đổi cơ sở dữ liệu
- **Migration mới:** `supabase/migrations/20261216000002_flashcard_review.sql` (đã push lên dự án EWU ngày 16/12/2026).
  - Hàm `public.record_review(p_card_id uuid, p_rating int, p_ease_factor double precision, p_interval_days int, p_repetitions int, p_due_at timestamptz, p_duration_ms int)`: khóa dòng thẻ của chính người gọi, cập nhật `user_cards`, thêm `review_logs` (interval trước/sau, duration cắt 60 s), upsert cộng `daily_stats` (`cards_reviewed + 1`, `study_ms + duration`) theo `stat_date` của múi giờ trong `profiles`.
  - Hàm `public.start_deck(p_deck_id uuid) returns int`: thêm `user_cards` cho các từ của bộ chưa có, trả số thẻ thêm.
  - Cả hai: `security invoker`, `search_path = ''`, báo lỗi khi chưa đăng nhập; `execute` thu hồi khỏi `public`/`anon`, cấp cho `authenticated`.
  - Hàm trigger `public.enroll_own_word()` + trigger `words_enroll_owner` (after insert on `words`, khi `owner_id` có giá trị).
  - Không thêm bảng, cột hay chính sách RLS.
- **Seed:** `supabase/demo_progress.sql` thêm bước đưa từ riêng của người học trở lại `user_cards` khi chạy lại file (trước đây sẽ mất khỏi lượt ôn).
- **Kiểm tra mới:** `supabase/tests/flashcard_check.sql`.

## 6. Thư viện và công nghệ mới dùng
| Thành phần | Gói (phiên bản) | Mục đích |
|---|---|---|
| Phát âm | flutter_tts (4.2.5) | Đọc từ và câu ví dụ bằng giọng `en-US` của máy |
| Hàm phía máy chủ | PostgreSQL PL/pgSQL qua Supabase RPC | Lưu một lượt ôn trong một transaction; bắt đầu học một bộ |

## 7. Kiểm thử
Lệnh đã chạy (16/12/2026, Flutter 3.50.1, Windows):
- `flutter analyze` → `No issues found!`
- `flutter test` → `+30: All tests passed!` (30/30), trong đó `flutter test test/features/sm2_test.dart` → 12/12.
- `npx supabase db query --remote -f supabase/tests/flashcard_check.sql` → `ALL CHECKS PASSED`. Script chạy trên CSDL thật trong một transaction rồi rollback (đã kiểm tra lại: không còn dữ liệu thử, vai trò admin không đổi).

Test mới của phase:
| File | Nội dung |
|---|---|
| `test/features/sm2_test.dart` (12) | Xem mục 3 |
| `test/features/review_queue_test.dart` (3) | Thẻ ôn trước thẻ mới; tối đa 10 thẻ mới; thẻ mới đã ôn hôm nay trừ vào giới hạn; câu báo lỗi trùng từ / mất mạng |
| `test/features/review_screen_test.dart` (3) | Chạm lật thẻ, vuốt lật thẻ, 3 nút hiện "1 ngày / 1 ngày / 3 ngày" với thẻ mới và "15 ngày" với thẻ cũ, bấm Dễ lưu interval 3, bấm Khó lưu interval 1 + repetitions 0, màn tổng kết; trạng thái trống; lưu lỗi thì báo và giữ nguyên thẻ |
| `test/widget_test.dart` (sửa) | Tab Từ vựng hiện bộ "Daily Life", "20 từ · 4 thẻ đến hạn", nút "Ôn tất cả thẻ đến hạn (4)" |
| `supabase/tests/flashcard_check.sql` | `start_deck` thêm 20 thẻ, gọi lần 2 thêm 0; `record_review` cập nhật thẻ, thêm 1 log, cắt 60 s, cộng `daily_stats` hôm nay; từ chối ease 1.0; từ tự tạo có `user_cards` ngay; người học khác không ghi được thẻ của mình và không thấy từ riêng; `anon` không gọi được hàm |

Thử thủ công: app **build và chạy được trên máy ảo** `sdk gphone64 x86 64` (Android 17, API 37), Debug Console in `Supabase: kết nối thành công`, mở tới màn Đăng nhập. **Chưa đăng nhập để thao tác các màn của phase**; chưa thử trên điện thoại thật (chưa kiểm chứng).

Bảng kiểm trạng thái (theo code và widget test; cột "Thiết bị" là thử tay):
| Màn hình | Đang tải | Trống | Lỗi mạng | Nhập sai | Màn nhỏ 360 px | Thiết bị |
|---|---|---|---|---|---|---|
| Danh sách bộ từ | `AsyncView` vòng tải | Nút "Hôm nay hết thẻ cần ôn" bị khóa; "Thẻ của tôi" trống có nút "Tạo thẻ" | `AsyncView` báo lỗi + Thử lại; "Học bộ này" lỗi → SnackBar; kéo xuống để tải lại | Không áp dụng | `ListView`, dòng số từ + nút dùng `Wrap` để xuống dòng | Chưa kiểm chứng |
| Ôn thẻ | `AsyncView` vòng tải; nút khóa khi đang lưu | "Hôm nay hết thẻ cần ôn. Quay lại vào ngày mai nhé!" (widget test) | Tải lỗi → Thử lại; lưu lỗi → SnackBar "Chưa lưu được…", giữ thẻ (widget test) | Không áp dụng | Mặt thẻ cuộn được; 3 nút chia đều, chữ 2 dòng | Chưa kiểm chứng |
| Thẻ của tôi | `AsyncView` vòng tải | "Bạn chưa có thẻ nào. Bấm 'Thêm thẻ'…" | Tải lỗi → Thử lại; xóa lỗi → SnackBar | Không áp dụng | `ListView`, chừa chỗ cho nút nổi | Chưa kiểm chứng |
| Tạo/sửa thẻ | Vòng tải trên nút, nút khóa | Không áp dụng | Câu lỗi đỏ dưới form | Từ/nghĩa trống → "Không được để trống"; giới hạn 60/200/300 ký tự; trùng từ → "Bạn đã có thẻ cho từ này rồi." | `ListView` cuộn được | Chưa kiểm chứng |

## 8. Khó khăn và cách xử lý
| Vấn đề | Nguyên nhân | Cách xử lý | Bài học |
|---|---|---|---|
| `flutter run` báo `Could not find or load main class org.gradle.wrapper.GradleWrapperMain`, aapt đọc đường dẫn thành `Thi?t b?` | Công cụ Android/Java trên Windows không xử lý đường dẫn có dấu (`Môn Thiết bị di động`) | `subst W:` trỏ vào thư mục dự án rồi build từ `W:\` | Đặt dự án Android ở đường dẫn không dấu, không khoảng trắng |
| `Unable to establish loopback connection` | Java tạo socket trong TEMP = `C:\Users\Kha Nguyễn\...` (tên người dùng có dấu) | Đặt `TEMP`, `TMP` và `-Djdk.net.unixdomain.tmpdir` sang `E:\DevCache\tmp` cho lệnh build | Lỗi do môi trường máy, ghi vào README để thành viên khác biết |
| `Could not close incremental caches` khi biên dịch Kotlin của plugin | Mã plugin ở `E:\DevCache\pub`, thư mục build ở `W:\` (khác ổ) | Xóa `build\*\kotlin` và tắt Kotlin incremental (`-Dorg.gradle.project.kotlin.incremental=false`). Build qua sau khi làm cả hai, chưa tách được bước nào là đủ | Cách gọn nhất là chép dự án sang đường dẫn không dấu |
| Phase 1 ghi "đã thử TTS" nhưng `pubspec.yaml` chưa có `flutter_tts` | Có lẽ thử ở dự án khác | Thêm `flutter_tts` 4.2.5 và khai báo `TTS_SERVICE` trong manifest | Kiểm tra `pubspec.yaml` khi nhận bàn giao |
| Script kiểm tra: "người khác thấy từ riêng" báo sai | Người thứ hai là admin, mà RLS Phase 2 cho admin đọc mọi dòng (có chủ ý) | Trong transaction thử, tạm hạ admin về learner rồi rollback | Thử quyền "người khác" phải dùng tài khoản không phải admin |
| Migration đã push thì không sửa được | Quy ước dự án | Chạy migration + bộ kiểm tra trong `begin … rollback` trên CSDL thật trước khi push | Luôn thử trong transaction trước khi push |

## 9. Đối chiếu tiêu chí hoàn thành
| Tiêu chí | Kết quả | Minh chứng |
|---|---|---|
| Ôn hết thẻ đến hạn; Khó → mai gặp lại, Dễ → lùi xa hơn; kiểm tra được trong `user_cards` và `review_logs` | **Chưa đạt** (logic và lưu trữ đã đúng, chưa ôn trong app trên thiết bị) | `sm2_test.dart`, `review_screen_test.dart`, `flashcard_check.sql` (`record_review` cập nhật `user_cards`, thêm `review_logs`) |
| Tạo thẻ mới rồi thấy trong lượt ôn; sửa, xóa thẻ riêng được; người khác không thấy thẻ riêng | **Một phần**: trigger tạo thẻ ôn và việc người khác không thấy đã kiểm tra trên CSDL; màn sửa/xóa chưa thử tay | `flashcard_check.sql` |
| Phát âm chạy trên điện thoại thật | **Chưa đạt** (chưa kiểm chứng) | Code `lib/core/tts/speaker.dart` |
| Unit test SM-2 qua; đủ trạng thái tải / trống / lỗi mạng; `flutter analyze` sạch | **Đạt** về test và analyze; trạng thái có trong code và widget test, chưa xem trên thiết bị | `flutter test` 30/30, `flutter analyze` sạch |

## 10. Minh chứng cần có
Đặt ảnh ở `docs/screenshots/phase-04/`. Máy ảo: nút máy ảnh trên thanh công cụ emulator. Điện thoại thật hoặc máy ảo qua dòng lệnh: `adb exec-out screencap -p > docs/screenshots/phase-04/<tên>.png`. **Chưa chụp ảnh nào**, tất cả do nhóm chụp.

| Tên file | Màn hình hoặc thao tác cần chụp | Dùng cho mục nào |
|---|---|---|
| `01-danh-sach-bo-tu.png` | Tab Từ vựng: "Thẻ của tôi" + 3 bộ, số từ, số thẻ đến hạn, nút "Học bộ này" / "Ôn ngay" | 2.2 Danh sách bộ từ |
| `02-mat-truoc.png` | Màn ôn, mặt trước: từ, phiên âm, loa, nhãn "Thẻ mới", thanh tiến độ "1/10" | 2.2 Ôn flashcard |
| `03-mat-sau-3-nut.png` | Mặt sau: nghĩa, câu ví dụ, 3 nút "Khó 1 ngày / Vừa … / Dễ …" | 2.2 Ôn flashcard |
| `04-tong-ket.png` | Màn "Hoàn thành lượt ôn!" (số thẻ, thời gian, Khó/Vừa/Dễ) | 2.2 Ôn flashcard |
| `05-het-the.png` | Mở lại "Ôn tất cả" sau khi ôn xong: "Hôm nay hết thẻ cần ôn" | 2.2 Ôn flashcard (trạng thái trống) |
| `06-the-cua-toi.png` | Danh sách Thẻ của tôi có 2–3 thẻ, menu Sửa/Xóa | 2.2 Tự tạo/sửa/xóa thẻ |
| `07-form-tao-the.png` | Form Thêm thẻ đã điền đủ 4 ô | 2.2 Tự tạo thẻ |
| `08-nhap-sai.png` | Bấm "Thêm thẻ" khi để trống, hoặc nhập trùng từ | 2.2 Tự tạo thẻ (xử lý lỗi) |
| `09-xac-nhan-xoa.png` | Hộp "Xóa thẻ?" | 2.2 Xóa thẻ |
| `10-phat-am.png` | Bấm loa (ảnh màn hình kèm ghi chú "có tiếng"); nếu máy thiếu giọng thì chụp SnackBar báo lỗi | 2.2 Phát âm |
| `11-unit-test-sm2.png` | Terminal chạy `flutter test test/features/sm2_test.dart` hiện `All tests passed!` | 2.1b / vấn đáp |
| `12-bang-user-cards.png` | Supabase → Table Editor → `user_cards` của learner sau khi chọn Khó (interval 1, due mai) và Dễ (interval 3) | Tiêu chí mục 9 |
| `13-bang-review-logs.png` | Bảng `review_logs`: rating 2/4/5, interval trước/sau, duration_ms | Tiêu chí mục 9 |
| `14-loi-mang.png` | Tắt mạng máy ảo rồi mở tab Từ vựng: báo lỗi + nút Thử lại | 2.2 (xử lý lỗi) |

## 11. Dòng cho bảng chức năng 2.1b
Đã thêm vào `docs/bang-chuc-nang.md`. Tất cả để "Chưa hoàn thiện" vì chưa chạy trên thiết bị; đổi sang "Hoàn thành" sau khi thử tay đạt.

| STT | Module | Chức năng | Trạng thái |
|---|---|---|---|
| 11 | Từ vựng | Danh sách bộ từ (bộ chung + "Thẻ của tôi") kèm số từ, số thẻ đến hạn; nút "Học bộ này" | Chưa hoàn thiện |
| 12 | Flashcard | Ôn thẻ đến hạn: lật thẻ (chạm/vuốt), nút Khó/Vừa/Dễ kèm số ngày ôn lại, thanh tiến độ, màn tổng kết | Chưa hoàn thiện |
| 13 | Flashcard | Lịch ôn lặp lại ngắt quãng SM-2, lưu kết quả ôn và thống kê ngày | Chưa hoàn thiện |
| 14 | Flashcard | Giới hạn 10 thẻ mới mỗi ngày | Chưa hoàn thiện |
| 15 | Phát âm | Phát âm từ và câu ví dụ (giọng en-US), báo khi máy chưa có giọng tiếng Anh | Chưa hoàn thiện |
| 16 | Flashcard | Tự tạo, sửa, xóa thẻ (Thẻ của tôi); thẻ mới tự vào lượt ôn | Chưa hoàn thiện |

## 12. Nháp mục 2.2
**Chức năng:** Danh sách bộ từ → [ảnh: `01-danh-sach-bo-tu.png`] → **Mô tả:** Người dùng mở tab "Từ vựng". App tải các bộ từ chung và bộ "Thẻ của tôi", mỗi bộ hiện số từ và số thẻ đến hạn hôm nay (tính theo ngày giờ Việt Nam). Với bộ chưa học, người dùng bấm "Học bộ này": app tạo thẻ ôn cho mọi từ trong bộ (bấm lại không tạo trùng) rồi mở ngay màn ôn. Bộ đã học có nút "Ôn ngay", hết thẻ thì hiện "Đã ôn xong". Nút "Ôn tất cả thẻ đến hạn (N)" ôn chung mọi bộ. Mất mạng thì app báo "Không tải được dữ liệu…" kèm nút "Thử lại"; người dùng cũng kéo danh sách xuống để tải lại.

**Chức năng:** Ôn flashcard (lật thẻ, Dễ/Vừa/Khó, ngày ôn lại) → [ảnh: `02-mat-truoc.png`, `03-mat-sau-3-nut.png`, `04-tong-ket.png`, `05-het-the.png`] → **Mô tả:** Màn ôn hiện mặt trước của thẻ (từ, phiên âm, loại từ) và thanh tiến độ "1/10". Người dùng chạm hoặc vuốt ngang để lật, thấy nghĩa tiếng Việt và câu ví dụ. Ba nút Khó/Vừa/Dễ ghi sẵn bao lâu nữa thẻ quay lại (vd "Khó 1 ngày", "Dễ 3 ngày"). Khi bấm, app tính lịch mới theo thuật toán SM-2 và lưu một lần lên máy chủ: thẻ đổi ngày ôn, ghi nhật ký ôn và cộng thống kê ngày. Chọn Khó thì ngày mai gặp lại; chọn Dễ thì thẻ lùi xa hơn, càng nhớ tốt càng lâu mới gặp lại. Mỗi ngày tối đa 10 thẻ mới. Lưu lỗi (mất mạng) thì app báo "Chưa lưu được…" và giữ nguyên thẻ để bấm lại. Hết thẻ thì hiện màn tổng kết (số thẻ, thời gian, số lần Khó/Vừa/Dễ). Không còn thẻ đến hạn thì hiện "Hôm nay hết thẻ cần ôn".

**Chức năng:** Phát âm → [ảnh: `10-phat-am.png`] → **Mô tả:** Trên thẻ và trong danh sách Thẻ của tôi có nút loa. Bấm loa cạnh từ hoặc cạnh câu ví dụ, app đọc bằng giọng tiếng Anh Mỹ (en-US) của máy. Nếu máy chưa cài giọng tiếng Anh, app báo "Máy chưa có giọng đọc tiếng Anh…" và hướng dẫn vào Cài đặt để tải giọng.

**Chức năng:** Tự tạo / sửa / xóa thẻ → [ảnh: `06-the-cua-toi.png`, `07-form-tao-the.png`, `08-nhap-sai.png`, `09-xac-nhan-xoa.png`] → **Mô tả:** Từ bộ "Thẻ của tôi", người dùng bấm "Thêm thẻ" và nhập từ tiếng Anh, nghĩa tiếng Việt, loại từ (tùy chọn), câu ví dụ (tùy chọn). App bắt buộc có từ và nghĩa, giới hạn độ dài, và báo "Bạn đã có thẻ cho từ này rồi." nếu trùng. Lưu xong, thẻ nằm trong lượt ôn hôm nay. Chạm vào thẻ hoặc chọn "Sửa" để đổi nội dung. Chọn "Xóa" thì app hỏi lại vì lịch sử ôn của thẻ cũng bị xóa. Thẻ riêng chỉ chủ thẻ nhìn thấy.

## 13. Hạn chế và việc còn nợ
- **Chưa thử tay trên máy ảo / điện thoại thật** các màn của phase, chưa nghe phát âm thật, chưa chụp ảnh nào. Phải làm trước khi đổi bảng chức năng sang "Hoàn thành".
- Build Android trên máy này cần cách vòng ở mục 8 / README (do đường dẫn có dấu). Nên chép dự án sang đường dẫn không dấu.
- `fetchDecks` tải toàn bộ thẻ của người dùng để đếm (đủ cho vài nghìn thẻ; có ghi chú `shortcut:` trong code).
- Số trên nút "Ôn tất cả thẻ đến hạn (N)" tính cả thẻ mới vượt giới hạn 10/ngày, nên có thể lớn hơn số thẻ thực sự vào lượt ôn.
- Xóa thẻ riêng xóa luôn `review_logs` của thẻ đó (`daily_stats` vẫn giữ).
- Admin đọc được thẻ riêng của mọi người (RLS Phase 2, có chủ ý cho màn quản trị).
- Chưa có thao tác hoàn tác (undo) sau khi bấm nút đánh giá.
- Báo cáo Phase 3 cũng chưa thử trên thiết bị; lịch sử Git hiện chỉ có commit của `nguyenkha07112006` và `Kahnguyn`.

## 14. Bàn giao cho phase sau
| Thành phần | Đường dẫn | Dùng thế nào |
|---|---|---|
| `scheduleReview()`, `CardSchedule`, `ReviewRating` | `lib/features/flashcard/domain/sm2.dart` | Lịch SM-2; không đổi hằng số khi đã có dữ liệu |
| `isMastered()`, `masteredIntervalDays` (21) | cùng file | **Định nghĩa duy nhất** "từ đã thuộc" cho dashboard (Phase 5), huy hiệu (8.4), báo cáo. Đếm bằng SQL thì dùng `interval_days >= masteredIntervalDays` |
| `newCardsPerDay`, `maxReviewDurationMs` | cùng file | Hằng số |
| `startOfStudyDay()`, `endOfStudyDay()` | `lib/core/utils/study_day.dart` | Ranh giới "hôm nay" theo múi giờ người dùng |
| `clockProvider` | `lib/features/flashcard/providers/flashcard_providers.dart` | Lấy giờ hiện tại (test ghi đè được) |
| `decksProvider`, `reviewQueueProvider(deckId)`, `myWordsProvider` | cùng file | Phase 5 (tab Hôm nay) đếm thẻ đến hạn từ `decksProvider` (tổng `dueCount`) hoặc dùng `reviewQueueProvider(null).length` |
| `refreshAfterReview(ref)` | cùng file | **Phase 5 thêm `ref.invalidate(...)` cho provider dashboard/streak vào đây** |
| `refreshAfterCardChange(ref)` | cùng file | Gọi sau khi thêm/sửa/xóa từ riêng (Phase 8.2, 8.3) |
| `FlashcardRepository` (`fetchDecks`, `startDeck`, `fetchDueCards`, `recordReview`, `addWord`…) | `lib/features/flashcard/data/flashcard_repository.dart` | Phase 8.2/8.3 thêm từ bằng `addWord()`: trigger tự tạo thẻ ôn, trùng từ báo lỗi 23505 |
| `Speaker`, `speakerProvider`, `SpeakButton` | `lib/core/tts/speaker.dart` | Dùng lại cho bài đọc (8.2), từ điển (8.3) |
| Route `/review?deck=<id>|mine` (toàn màn hình), `/vocabulary/my-cards`, `/vocabulary/my-cards/edit` (extra: `Word?`) | `lib/core/router/app_router.dart` | Tab Hôm nay (Phase 5) gọi `context.push('/review')` |
| RPC `record_review`, `start_deck` | migration `20261216000002` | `daily_stats.cards_reviewed`, `study_ms` đã được cộng mỗi lượt ôn; Phase 8.4 cộng thêm `xp` (bằng migration mới) |
| `Profile.timezone` | `lib/features/account/data/profile_repository.dart` | Phase 8.1 dùng luôn |

Trước khi sang phase sau:
1. Thử tay theo mục 10 trên máy ảo/điện thoại thật (đăng nhập `learner@example.com`; chạy lại `supabase/demo_progress.sql` nếu cần đủ thẻ đến hạn), chụp ảnh, đổi trạng thái trong `docs/bang-chuc-nang.md`.
2. ~~Push nhánh, mở pull request, merge~~: đã xong (PR #4). Lỗi phát hiện khi thử tay thì sửa trên nhánh `fix/...` mới.
3. Migration đã có trên dự án Supabase chung, các máy khác không cần push lại.

## 15. Chuẩn bị vấn đáp
1. **SM-2 là gì, giải thích đơn giản?** Mỗi thẻ có một "lịch hẹn". Nhớ tốt thì lần hẹn sau xa hơn, quên thì hẹn lại ngay hôm sau. Mỗi thẻ giữ 3 số: số lần nhớ liên tiếp, khoảng cách hiện tại (ngày) và "độ dễ" (ease, bắt đầu 2,5). Bấm Dễ thì độ dễ tăng, Khó thì giảm (thấp nhất 1,3). Lần đầu nhớ: 1 ngày (Dễ: 3 ngày), lần hai: 6 ngày, từ lần ba trở đi khoảng cách mới = khoảng cách cũ × độ dễ, vd 6 → 15 → 38 ngày. Nhờ vậy người học dành thời gian cho từ khó, không ôn lại từ đã thuộc.
2. **Vì sao chọn Khó thì mai gặp lại?** Nhóm ánh xạ Khó = điểm 2 (dưới 3 nghĩa là quên trong SM-2), nên số lần nhớ về 0 và khoảng cách về 1 ngày. Vừa = 4, Dễ = 5.
3. **"Đến hạn hôm nay" tính thế nào, sao không bị lệch giờ?** Mọi thời điểm lưu UTC. Ngày ôn lại được đặt đúng 00:00 giờ Việt Nam của ngày đó. "Đến hạn hôm nay" là thẻ có `due_at` trước 00:00 ngày mai giờ Việt Nam. Việc đổi giờ chỉ nằm trong một file `core/utils/study_day.dart`, có test cho 23:30 và 00:30.
4. **Nếu rớt mạng giữa lúc lưu thì sao?** App gọi một hàm `record_review` trên máy chủ, hàm này làm 3 việc (đổi lịch thẻ, ghi nhật ký, cộng thống kê ngày) trong một transaction: hoặc xong cả 3, hoặc không việc nào. App báo "Chưa lưu được" và giữ thẻ để bấm lại. Hàm còn kiểm tra `auth.uid()` nên không ai sửa được thẻ của người khác.
5. **Logic SM-2 nằm ở đâu, kiểm thử ra sao?** Là hàm Dart thuần `scheduleReview()`, không phụ thuộc giao diện hay mạng, nên có 12 unit test (từng nút, Khó liên tiếp, sàn 1,3, Dễ liên tiếp tăng dần, ngày theo giờ Việt Nam). Máy chủ chỉ lưu kết quả và chặn giá trị sai bằng ràng buộc cột (vd ease < 1,3 bị từ chối).
