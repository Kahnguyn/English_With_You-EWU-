# Báo cáo Phase 6: Ngữ pháp

## 1. Tóm tắt
Đã viết xong và kiểm thử tự động phần ngữ pháp: danh sách bài có trình độ và tiến độ, màn đọc lý thuyết có nguồn tham khảo, màn làm bài với 3 dạng (điền từ, sắp xếp câu bằng chạm hoặc kéo thả có nút "Đặt lại", trắc nghiệm). Mỗi câu được chấm bằng hàm Dart thuần; trả lời sai thì hiện đáp án đúng và giải thích tiếng Việt, cuối bài hiện số câu đúng/tổng và thời gian. Mỗi câu lưu ngay qua RPC `record_exercise_attempt` (đã push lên Supabase và kiểm tra trên CSDL thật: `ALL CHECKS PASSED`), nên làm bài được tính vào streak. Tab Hôm nay gợi ý bài tiếp theo chưa làm xong. `flutter analyze` sạch, `flutter test` 75/75 qua. **Chưa thao tác trên máy ảo hay điện thoại thật** và chưa chụp ảnh, nên các tiêu chí cần thao tác thật còn "chưa kiểm chứng".

## 2. Thông tin chung
| Mục | Nội dung |
|---|---|
| Phase | Phase 6: Ngữ pháp |
| Bắt đầu | 16/12/2026 (commit `9673e8a`) |
| Kết thúc | Code và báo cáo xong ngày 16/12/2026 trên nhánh; còn bước thử trên thiết bị, chụp ảnh, mở PR |
| Người thực hiện | **(cần bổ sung họ tên, MSSV)**, tài khoản Git `nguyenkha07112006` |
| Nhánh | `feature/grammar` (tách từ `main` sau PR #5, commit `95afad9`) |
| Pull request | **Chưa mở** (nhánh chưa push lên GitHub) |

Commit chính:
| Hash | Thông điệp |
|---|---|
| `9673e8a` | feat: pure grammar answer grading with tests |
| `720a6b8` | feat: record_exercise_attempt RPC, grammar sources and extra reorder answers |
| `85754c6` | feat: grammar repository, providers and next-lesson rule |
| `231ed64` | feat: grammar lesson list, theory, practice with fill-blank, drag reorder and multiple choice |
| `73bdc70` | feat: show next unfinished grammar lesson on the Today tab |
| (commit báo cáo) | docs: bao cao phase-06 |

## 3. Việc đã làm
| Việc | Trạng thái | File chính | Ghi chú |
|---|---|---|---|
| Danh sách bài ngữ pháp (tiêu đề, trình độ, tiến độ đã làm) | Xong (code + widget test) | `lib/features/grammar/presentation/grammar_screen.dart` | Mỗi bài: chip trình độ, tóm tắt, thanh tiến độ, "Đã làm 3/8 câu · đúng 2" hoặc "Chưa làm · 8 câu", dấu tích khi làm xong; kéo xuống để tải lại |
| Màn đọc lý thuyết ngắn | Xong (code + widget test) | `lib/features/grammar/presentation/lesson_screen.dart` | Hiển thị markdown đơn giản (`##`, `-`, `*nghiêng*`), nút "Làm bài tập" / "Làm lại bài tập" |
| Dạng điền từ (ô nhập) | Xong (code + widget test) | `lib/features/grammar/presentation/practice_screen.dart` | Tắt gợi ý/tự sửa của bàn phím để không đổi đáp án; Enter = Kiểm tra |
| Dạng sắp xếp câu (kéo thả mảnh từ, nút đặt lại) | Xong (code + widget test) | `practice_screen.dart` (`ReorderInput`) | Chạm để đưa vào/trả về, kéo vào dòng trả lời, kéo thả lên một mảnh để chèn trước nó; dùng `Wrap`; test ở 360 dp với câu 10 từ không tràn |
| Trắc nghiệm | Xong (code + widget test) | `practice_screen.dart` | `ChoiceChip` trong `Wrap` |
| Hàm Dart thuần chấm đáp án + unit test | Xong | `lib/features/grammar/domain/grading.dart`, `test/features/grading_test.dart` | 13 test: khoảng trắng, hoa thường, nháy cong/thẳng, dấu `.` (và `!`, `?`) cuối, nhiều đáp án chấp nhận, đáp án rỗng |
| Sai: hiện đáp án đúng + giải thích; đúng: báo đúng; cuối bài: đúng/tổng + thời gian | Xong (code + widget test) | `practice_screen.dart` (`_Feedback`, `_Result`) | Màn kết quả có "Làm lại" và "Xong" |
| Lưu `exercise_attempts` + cộng `daily_stats` qua một RPC (một transaction) | Xong | `supabase/migrations/20261216000003_grammar_practice.sql`, `GrammarRepository.recordAttempt` | Đã push; kiểm tra thật bằng `supabase/tests/grammar_check.sql`. Lưu lỗi thì giữ nguyên câu trả lời, có nút "Thử lại" |
| Nối "bài ngữ pháp hôm nay" vào Hôm nay (một hàm duy nhất) | Xong (code + widget test) | `nextLesson()` trong `lib/features/grammar/data/grammar_repository.dart`, `_GrammarCard` trong `lib/features/today/presentation/today_screen.dart` | Làm hết thì hiện "Bạn đã làm hết các bài ngữ pháp" |
| Soạn 3–4 bài, mỗi bài 8–10 câu có giải thích, ghi nguồn | Một phần | `supabase/seed.sql`, migration ở trên | 3 bài × 8 câu đã có từ Phase 2; phase này thêm nguồn tham khảo và đáp án đúng khác cho 5 câu sắp xếp. **Nội dung do AI hỗ trợ soạn, chưa có người trong nhóm kiểm tra lại** |

## 4. Quyết định kỹ thuật
| Quyết định | Lý do | Phương án đã cân nhắc nhưng không chọn |
|---|---|---|
| Chấm ở Dart (`isAnswerCorrect`), máy chủ chỉ lưu kết quả qua RPC | Giống cách Phase 4 làm với SM-2; hiện kết quả ngay, không chờ mạng; logic có unit test | Chấm trong SQL (khó test, phải chờ mạng mới biết đúng sai) |
| Chuẩn hóa: bỏ khoảng trắng thừa, chữ thường, nháy cong → thẳng, bỏ `.`, `!`, `?` ở cuối | Bàn phím điện thoại hay tự đổi `'` thành `’` và thêm dấu chấm; prompt chỉ yêu cầu bỏ dấu chấm, thêm `!` `?` vì đáp án không bao giờ kết thúc bằng chúng | Chỉ bỏ dấu chấm |
| Lưu từng câu ngay khi bấm "Kiểm tra" (không đợi cuối bài) | Thoát giữa chừng vẫn giữ tiến độ; mỗi câu một transaction như `record_review` | Lưu cả bài một lần ở cuối (thoát giữa bài là mất hết) |
| Lưu lỗi thì không hiện kết quả, giữ câu trả lời, có nút "Thử lại" trong thông báo | Không để câu đã chấm mà chưa lưu; thông báo che nút "Kiểm tra" (phát hiện qua widget test) nên đặt nút thử lại ngay trong thông báo | Hiện kết quả rồi lưu ngầm (dễ mất dữ liệu) |
| Mỗi câu tính tối đa 120 s (app và máy chủ đều cắt) | Câu bỏ treo không thành giờ học; câu sắp xếp cần lâu hơn thẻ (60 s) | Dùng chung 60 s của flashcard |
| "Làm xong bài" = đã trả lời mọi câu ít nhất một lần (đúng hay sai) | Bài gợi ý chuyển sang bài kế khi đã làm hết, không kẹt ở một bài; số câu đúng vẫn hiện riêng | Phải đúng hết mới tính xong |
| `nextLesson()` = bài đầu tiên theo `sort_order` chưa làm xong | Một định nghĩa duy nhất cho tab Hôm nay | Gợi ý theo bài làm gần nhất |
| Sắp xếp câu: lưu chỉ số mảnh từ chứ không lưu chữ | Câu có hai mảnh trùng chữ vẫn phân biệt được | Lưu danh sách chữ |
| Kéo thả bằng `Draggable`/`DragTarget` + chạm, xếp bằng `Wrap` | Không cần thêm gói; chạm là cách chính, kéo thả là cách phụ, câu dài tự xuống dòng ở 360 dp | Gói kéo thả của bên thứ ba; `ReorderableListView` (một cột, tốn chỗ với câu dài) |
| Lý thuyết hiển thị bằng trình đọc markdown tự viết (3 cú pháp) | Nội dung chỉ dùng `##`, `-`, `*…*`; không thêm thư viện (`flutter_markdown` đã ngừng phát triển) | Thêm `flutter_markdown_plus` |
| Sửa nội dung bằng `update` trong migration và sửa cùng nội dung trong `seed.sql` | Seed đã chạy trên CSDL chung, không chạy lại được; CSDL dựng mới chạy migration trước seed nên `update` không đụng dòng nào và seed mang sẵn nội dung mới | Chỉ sửa seed (CSDL chung không đổi); script SQL chạy tay |
| Dạng câu hỏi app chưa biết thì bị bỏ qua | Thêm dạng mới vào bảng không làm app cũ lỗi | Báo lỗi cả bài |
| `refreshAfterExercise(ref)` làm mới danh sách bài + dashboard sau mỗi câu | Tab Hôm nay, Tiến độ và tiến độ bài cập nhật ngay; giống `refreshAfterReview` | Chỉ làm mới khi xong bài |

## 5. Thay đổi cơ sở dữ liệu
- **Migration mới:** `supabase/migrations/20261216000003_grammar_practice.sql` (đã push lên dự án EWU ngày 16/12/2026, `supabase migration list --remote` khớp local).
  - Hàm `public.record_exercise_attempt(p_exercise_id uuid, p_answer text, p_is_correct boolean, p_duration_ms int)`: security invoker, kiểm tra `auth.uid()`, thêm 1 dòng `exercise_attempts` (câu trả lời cắt ở 500 ký tự, thời gian cắt ở 120 000 ms), cộng `daily_stats.exercises_done`, `correct_answers`, `study_ms` của ngày học theo múi giờ trong hồ sơ. Chỉ `authenticated` được gọi (đã thu hồi quyền của `public`, `anon`).
  - Sửa dữ liệu: thêm đáp án đúng khác cho 5 câu sắp xếp (ví dụ "Every morning I drink coffee"); thêm mục "Nguồn tham khảo" vào cuối lý thuyết của 3 bài.
  - Không thêm bảng, cột hay chính sách RLS (dùng lại `exercise_attempts: own rows` và `daily_stats: own rows` của Phase 2).
- **Seed:** `supabase/seed.sql` mang cùng nội dung sửa (nguồn tham khảo, đáp án bổ sung) cho CSDL dựng mới.
- **Kiểm tra mới:** `supabase/tests/grammar_check.sql`.

## 6. Thư viện và công nghệ mới dùng
Không thêm gói mới. Dùng lại: `flutter_riverpod`, `go_router`, `supabase_flutter` (gọi RPC), widget `Draggable`/`DragTarget`/`Wrap` có sẵn của Flutter.

| Thành phần | Gói (phiên bản) | Mục đích |
|---|---|---|
| Kéo thả mảnh từ | Flutter SDK 3.50.1 (`Draggable`, `DragTarget`) | Bài sắp xếp câu |
| Lưu kết quả bài tập | `supabase_flutter` 2.x (RPC `record_exercise_attempt`) | Lưu lần làm bài + thống kê ngày trong một transaction |

## 7. Kiểm thử
Lệnh đã chạy (16/12/2026, Flutter 3.50.1, Windows):
- `flutter analyze` → `No issues found!`
- `flutter test` → `All tests passed!`, **75/75** (47 test cũ + 28 test mới).
- `npx supabase db query --remote -f <migration + grammar_check.sql bọc trong begin … rollback>` trước khi push → `ALL CHECKS PASSED`.
- `npx supabase db push --remote` → áp dụng `20261216000003_grammar_practice.sql`.
- `npx supabase db query --remote -f supabase/tests/grammar_check.sql` sau khi push → `ALL CHECKS PASSED` (chạy trong transaction rồi rollback, không để lại dữ liệu thử).

Test mới:
| File | Nội dung |
|---|---|
| `test/features/grading_test.dart` (13) | Chuẩn hóa và chấm: khoảng trắng, hoa thường, nháy cong, dấu chấm/`?`/`!` cuối, giữ dấu chấm giữa câu, `don't` và `do not`, sai, thiếu, rỗng |
| `test/features/grammar_lessons_test.dart` (6) | `nextLesson()`: theo thứ tự, bài chưa làm, làm hết → null, bỏ bài không có câu, danh sách rỗng; đọc `payload` |
| `test/features/practice_screen_test.dart` (4) | Làm trọn bài 3 dạng ở 360 dp: nút Kiểm tra tắt khi chưa trả lời, sai → "Chưa đúng", câu trả lời, đáp án đúng, giải thích; đúng → "Chính xác!" không kèm giải thích; "Đặt lại"; kết quả "Đúng 2/3 câu" + thời gian; "Làm lại". Kéo thả mảnh từ vào dòng và chèn trước mảnh khác. Lưu lỗi → giữ câu, "Thử lại" lưu được. Câu 10 từ ở 360 dp không tràn |
| `test/features/grammar_screens_test.dart` (5) | Danh sách: trình độ, tiến độ, dấu tích; trống; lỗi mạng có "Thử lại"; lý thuyết + nút làm bài; mã bài không tồn tại |
| `supabase/tests/grammar_check.sql` | Lưu 2 lần làm (đúng/sai), cắt 120 s, cộng `daily_stats` đúng số; bài tập không tồn tại bị từ chối; người khác không thấy lần làm bài; `anon` không gọi được; nội dung đã sửa có trên CSDL |
| Sửa test cũ | `test/widget_test.dart` (tab Ngữ pháp hiện danh sách bài), `test/features/dashboard_screens_test.dart` (Hôm nay gợi ý bài 2 khi bài 1 đã làm xong) |

Thử thủ công: **chưa làm** (chưa đăng nhập app trên máy ảo `Medium_Phone_API_37.0` hay điện thoại thật). Chưa kiểm chứng: kéo thả bằng tay thật, bàn phím che ô nhập, Debug Console không lỗi.

Bảng kiểm trạng thái (theo widget test; "chưa kiểm chứng" = chưa thử trên thiết bị):
| Màn hình | Đang tải | Trống | Lỗi mạng | Nhập sai | Màn hình nhỏ 360 px |
|---|---|---|---|---|---|
| Danh sách bài | `AsyncView` (vòng xoay) | Có, test | Có "Thử lại", test | Không áp dụng | Chưa kiểm chứng |
| Lý thuyết | `AsyncView` | "Không tìm thấy bài này.", test | Có "Thử lại" | Không áp dụng | Chưa kiểm chứng |
| Làm bài | `AsyncView` | "Bài này chưa có câu hỏi." | Tải lỗi: "Thử lại"; lưu lỗi: giữ câu + "Thử lại", test | Chưa trả lời: nút Kiểm tra tắt; trả lời sai: đáp án + giải thích, test | Có, test 360 dp |
| Thẻ bài gợi ý (Hôm nay) | Thanh tiến độ | "Chưa có bài ngữ pháp" | "Thử lại" | Không áp dụng | Có, test 360 × 740 |

## 8. Khó khăn và cách xử lý
| Vấn đề | Nguyên nhân | Cách xử lý | Bài học |
|---|---|---|---|
| Supabase CLI từ chối chạy SQL lên dự án (`HostedMutationConsentRequiredError`) | CLI bắt xác nhận khi chạy lệnh lên production | Hỏi nhóm trước, rồi chạy với `--yes` | Mọi thao tác lên CSDL chung phải được đồng ý trước |
| `supabase db push` lần đầu báo không kết nối được `127.0.0.1:54322` | Bản CLI này mặc định nhắm vào CSDL local (không có Docker) | Thêm `--remote` | Đọc dòng `Target:` trước khi tin là đã push |
| Thông báo "Chưa lưu được" che mất nút "Kiểm tra" | `SnackBar` nằm đè lên cuối màn hình | Thêm nút "Thử lại" ngay trong thông báo | Widget test bấm theo vị trí thật nên bắt được lỗi bố cục |
| Seed đã chạy trên CSDL chung, sửa `seed.sql` không có tác dụng | Seed chỉ chạy một lần | Sửa bằng `update` trong migration và sửa cùng nội dung trong seed | Dữ liệu đã lên CSDL chung cũng phải sửa qua migration |
| Câu sắp xếp chỉ chấp nhận một thứ tự, trong khi "Every morning I drink coffee" cũng đúng | Seed Phase 2 chỉ ghi một đáp án | Thêm đáp án đúng khác cho 5 câu | Câu sắp xếp cần liệt kê mọi thứ tự đúng |
| Test lỗi khi gọi `pumpWidget` hai lần với dữ liệu khác | `ProviderScope` giữ nguyên container nên giữ dữ liệu cũ | Tách thành hai test | Mỗi bộ dữ liệu giả một test |

## 9. Đối chiếu tiêu chí hoàn thành
| Tiêu chí | Kết quả | Minh chứng |
|---|---|---|
| Làm trọn một bài | Đạt trong widget test; **chưa kiểm chứng trên thiết bị** | `practice_screen_test.dart`: làm 3 câu 3 dạng tới màn kết quả |
| Cố ý trả lời sai thấy đáp án đúng và giải thích | Đạt trong widget test; **chưa kiểm chứng trên thiết bị** | Cùng test: "Chưa đúng", "Bạn trả lời: go", đáp án "goes", giải thích |
| Kết quả lưu và tính vào streak | Đạt ở CSDL thật và ở logic; **chưa kiểm chứng trong app** | `grammar_check.sql` trên CSDL thật: thêm `exercise_attempts`, `daily_stats.exercises_done` +2; streak tính ngày có `exercises_done > 0` (`DailyStat.studied`, Phase 5); app làm mới dashboard sau mỗi câu |
| Unit test chấm đáp án qua | Đạt | `grading_test.dart` 13/13, toàn bộ 75/75 |
| Đủ trạng thái | Đạt trong widget test (xem bảng mục 7); chưa kiểm chứng trên thiết bị | Mục 7 |
| `flutter analyze` sạch | Đạt | `No issues found!` |

## 10. Minh chứng cần có
Ảnh đặt ở `docs/screenshots/phase-06/`. **Chưa chụp ảnh nào; tất cả do nhóm chụp.** Đăng nhập bằng `learner@example.com` sau khi chạy lại `supabase/demo_progress.sql` (bài 1 đã làm xong nên Hôm nay gợi ý bài 2).

| Tên file | Màn hình hoặc thao tác cần chụp | Dùng cho mục nào |
|---|---|---|
| `01-danh-sach-bai.png` | Tab Ngữ pháp: 3 bài, bài 1 có dấu tích "Đã làm 8/8 câu · đúng 8" | 2.2 Danh sách bài và lý thuyết |
| `02-ly-thuyet.png` | Mở bài "Past Simple": lý thuyết, mục Nguồn tham khảo, nút "Làm bài tập" | 2.2 Danh sách bài và lý thuyết |
| `03-dien-tu.png` | Câu điền từ đã gõ đáp án, trước khi bấm Kiểm tra | 2.2 Bài điền từ |
| `04-sap-xep-cau.png` | Câu sắp xếp đang kéo một mảnh từ (hoặc đã xếp một nửa), thấy nút "Đặt lại" | 2.2 Bài sắp xếp câu |
| `05-tra-loi-sai-giai-thich.png` | **Bắt buộc:** cố ý trả lời sai: khung đỏ "Chưa đúng", câu trả lời, đáp án đúng, giải thích | 2.2 Giải thích khi sai |
| `06-tra-loi-dung.png` | Trả lời đúng: khung "Chính xác!" | 2.2 Bài điền từ |
| `07-trac-nghiem.png` | Câu trắc nghiệm đã chọn phương án | 2.2 (trắc nghiệm) |
| `08-ket-qua-bai.png` | **Bắt buộc:** màn "Hoàn thành bài!" với "Đúng x/8 câu" và thời gian | 2.2 Kết quả bài |
| `09-hom-nay-bai-goi-y.png` | Tab Hôm nay: thẻ "Bài ngữ pháp hôm nay" | 2.2 Danh sách bài (gợi ý) |
| `10-tien-do-sau-khi-lam.png` | Tab Tiến độ sau khi làm bài: streak tăng, cột hôm nay có số | Kết luận: làm bài tính vào streak |
| `11-sap-xep-360.png` | Câu sắp xếp dài trên máy màn hình nhỏ (~360 dp) | Minh chứng màn hình nhỏ |
| `log-flutter-test.png` | Kết quả `flutter test` (75/75) và `flutter analyze` | Kiểm thử |
| `supabase-exercise-attempts.png` | Supabase dashboard → Table Editor → `exercise_attempts` có dòng vừa làm | Lưu dữ liệu |

Cách chụp: máy ảo bấm nút máy ảnh trên thanh công cụ bên phải. Điện thoại thật dùng `adb`. Trong PowerShell 5.1 không dùng `adb exec-out screencap -p > file.png` (PowerShell làm hỏng dữ liệu nhị phân), mà chạy:
```powershell
adb shell screencap -p /sdcard/s.png; adb pull /sdcard/s.png docs/screenshots/phase-06/05-tra-loi-sai-giai-thich.png
```

## 11. Dòng cho bảng chức năng 2.1b
Ghi "Chưa hoàn thiện" vì chưa chạy trên thiết bị (quy ước của `docs/bang-chuc-nang.md`); đổi sang "Hoàn thành" sau khi thử trên máy ảo và điện thoại thật.

| STT | Module | Chức năng | Trạng thái |
|---|---|---|---|
| 17 | Ngữ pháp | Danh sách bài (trình độ, tiến độ đã làm/đúng) và đọc lý thuyết ngắn có nguồn tham khảo | Chưa hoàn thiện |
| 18 | Ngữ pháp | Bài điền từ (ô nhập) | Chưa hoàn thiện |
| 19 | Ngữ pháp | Bài sắp xếp câu (chạm hoặc kéo thả mảnh từ, nút Đặt lại) | Chưa hoàn thiện |
| 20 | Ngữ pháp | Bài trắc nghiệm | Chưa hoàn thiện |
| 21 | Ngữ pháp | Chấm đáp án (nhiều đáp án chấp nhận, bỏ qua hoa thường, khoảng trắng, dấu nháy, dấu chấm cuối); sai thì hiện đáp án đúng và giải thích | Chưa hoàn thiện |
| 22 | Ngữ pháp | Kết quả bài (số câu đúng/tổng, thời gian); lưu kết quả, tính vào streak | Chưa hoàn thiện |
| 23 | Hôm nay | Gợi ý bài ngữ pháp tiếp theo chưa làm xong | Chưa hoàn thiện |

## 12. Nháp mục 2.2
**Chức năng:** Danh sách bài và lý thuyết → [ảnh: `01-danh-sach-bai.png`, `02-ly-thuyet.png`, `09-hom-nay-bai-goi-y.png`] → **Mô tả:** Người dùng mở tab Ngữ pháp. App tải các bài kèm trình độ (A1, A2), tóm tắt và tiến độ của chính người đó ("Đã làm 3/8 câu · đúng 2", bài làm xong có dấu tích). Chạm vào một bài để đọc lý thuyết ngắn (cách dùng, cấu trúc, lưu ý, nguồn tham khảo), rồi bấm "Làm bài tập". Tab Hôm nay cũng gợi ý sẵn bài đầu tiên chưa làm xong. Khi mất mạng, app báo "Không tải được dữ liệu…" kèm nút "Thử lại".

**Chức năng:** Bài điền từ → [ảnh: `03-dien-tu.png`, `06-tra-loi-dung.png`] → **Mô tả:** App hiện câu có chỗ trống, ví dụ "She ___ (go) to school by bike.". Người dùng gõ đáp án vào ô nhập; nút "Kiểm tra" chỉ bật khi đã gõ. App chấm bằng cách bỏ khoảng trắng thừa, không phân biệt hoa thường, coi nháy cong và nháy thẳng là một, bỏ dấu chấm cuối, rồi so với danh sách đáp án chấp nhận (ví dụ cả "don't like" lẫn "do not like" đều đúng). Đúng thì hiện khung "Chính xác!". Kết quả được lưu ngay; nếu lưu lỗi, app giữ nguyên câu trả lời và hiện thông báo có nút "Thử lại".

**Chức năng:** Bài sắp xếp câu → [ảnh: `04-sap-xep-cau.png`, `11-sap-xep-360.png`] → **Mô tả:** App hiện các mảnh từ bị xáo trộn. Người dùng chạm vào một mảnh hoặc kéo nó vào dòng trả lời; kéo một mảnh thả lên mảnh khác để chèn trước mảnh đó; chạm vào mảnh trong dòng trả lời để trả về; bấm "Đặt lại" để xếp lại từ đầu. Các mảnh tự xuống dòng nên câu dài vẫn vừa màn hình nhỏ. Bấm "Kiểm tra" thì app ghép các mảnh thành câu và chấm như bài điền từ, chấp nhận mọi thứ tự đúng đã khai báo (ví dụ "I drink coffee every morning" và "Every morning I drink coffee").

**Chức năng:** Giải thích khi sai → [ảnh: `05-tra-loi-sai-giai-thich.png`] → **Mô tả:** Khi người dùng trả lời sai, app hiện khung đỏ "Chưa đúng" gồm câu người dùng đã trả lời, đáp án đúng (in đậm) và giải thích bằng tiếng Việt, ví dụ "Chủ ngữ "She" là ngôi thứ ba số ít nên động từ thêm -es: go → goes.". Ô nhập bị khóa để không sửa sau khi đã chấm; người dùng bấm "Câu tiếp" để làm câu sau. Câu sai cũng được lưu và vẫn tính là đã làm.

**Chức năng:** Kết quả bài → [ảnh: `08-ket-qua-bai.png`, `10-tien-do-sau-khi-lam.png`] → **Mô tả:** Sau câu cuối, người dùng bấm "Xem kết quả". App hiện "Hoàn thành bài!", số câu đúng trên tổng (ví dụ "Đúng 6/8 câu"), thời gian làm bài và một lời nhắc (đúng từ một nửa trở lên: "Làm tốt lắm!", dưới một nửa: gợi ý đọc lại lý thuyết). Bấm "Làm lại" để làm lại từ câu 1, hoặc "Xong" để quay về bài học. Vì mỗi câu đã được lưu vào thống kê ngày, streak ở tab Hôm nay, cột hôm nay trong biểu đồ ở tab Tiến độ và tiến độ của bài trong danh sách đều cập nhật ngay.

## 13. Hạn chế và việc còn nợ
- **Chưa thử trên máy ảo và điện thoại thật**, chưa chụp ảnh (mục 10). Cần làm trước khi đổi trạng thái sang "Hoàn thành".
- **Nội dung bài do AI hỗ trợ soạn, chưa có người trong nhóm kiểm tra lại.** Nguồn tham khảo chỉ ghi tên mục (British Council LearnEnglish, Cambridge Dictionary Grammar), không ghi đường dẫn; người kiểm tra nên đối chiếu và thêm đường dẫn nếu cần.
- Vẫn 3 bài × 8 câu (đạt mức tối thiểu "3–4 bài, 8–10 câu"); chưa có bài thứ 4.
- Thứ tự mảnh từ lấy đúng như lưu trong `payload.tokens` (seed đã xáo sẵn); app không tự xáo.
- Trình đọc lý thuyết chỉ hiểu `##`, `-`, `*nghiêng*` (ghi `shortcut:` trong code).
- `fetchLessons` tải mọi lần làm bài của người dùng để tính tiến độ (ghi `shortcut:` trong code); quá vài nghìn dòng thì chuyển sang view SQL.
- Chưa cộng XP cho bài ngữ pháp (cột `daily_stats.xp` để dành cho phần XP và huy hiệu ở phase mở rộng).
- Chưa mở pull request; nhánh `feature/grammar` chưa push.
- Thiếu báo cáo Phase 1 và Phase 5, `docs/bang-chuc-nang.md` chưa có dòng của Phase 5 (số thứ tự của bảng phase này bắt đầu từ 17; khi thêm dòng Phase 5 cần đánh lại số).

## 14. Bàn giao cho phase sau
| Thành phần | Đường dẫn | Dùng thế nào |
|---|---|---|
| Hàm chấm `normalizeAnswer()`, `isAnswerCorrect()` | `lib/features/grammar/domain/grading.dart` | Dạng bài mới hoặc phần nói mức 1 có thể dùng lại để so câu |
| `GrammarRepository` (`fetchLessons`, `fetchExercises`, `recordAttempt`) | `lib/features/grammar/data/grammar_repository.dart` | Chỗ duy nhất phần ngữ pháp gọi Supabase |
| `nextLesson()`, `GrammarLesson.completed` | cùng file | Định nghĩa duy nhất "bài hôm nay" / "làm xong bài"; nhắc học hằng ngày (phase mở rộng) có thể dùng |
| `supportedExerciseTypes`, `maxExerciseDurationMs` | cùng file | Thêm dạng bài: thêm vào tập này + một nhánh `switch` trong `practice_screen.dart`, và một migration nới `check` của cột `type` |
| `grammarLessonsProvider`, `lessonExercisesProvider`, `refreshAfterExercise(ref)` | `lib/features/grammar/providers/grammar_providers.dart` | Phase XP/huy hiệu: thêm provider của mình vào `refreshAfterExercise` |
| `LessonTile`, `progressText()` | `lib/features/grammar/presentation/grammar_screen.dart` | Dùng lại ở Hôm nay; màn admin (8.5) có thể dùng để xem trước |
| Route | `/grammar`, `/grammar/:lessonId` (trong tab), `/practice/:lessonId` (toàn màn hình) trong `lib/core/router/app_router.dart` | |
| RPC `record_exercise_attempt` | `supabase/migrations/20261216000003_grammar_practice.sql` | Phase XP: cộng `xp` ở đây (migration mới, không sửa file này) |
| Kiểm tra CSDL | `supabase/tests/grammar_check.sql` | `npx supabase db query --remote -f supabase/tests/grammar_check.sql` |

Các bước để phase sau bắt đầu: (1) nhóm thử Phase 6 trên máy ảo/điện thoại, chụp ảnh mục 10; (2) một người trong nhóm kiểm tra nội dung 3 bài; (3) push nhánh `feature/grammar`, mở PR, merge bằng merge commit; (4) chạy lại `supabase/demo_progress.sql` trước khi quay video.

## 15. Chuẩn bị vấn đáp
1. **Làm sao app chấp nhận cả "don't" lẫn "do not"?** Mỗi câu lưu một danh sách đáp án chấp nhận trong `payload.accepted`. Hàm `isAnswerCorrect()` chuẩn hóa câu trả lời (khoảng trắng, hoa thường, nháy cong, dấu chấm cuối) rồi so với từng đáp án đã chuẩn hóa. Hàm này là Dart thuần nên có 13 unit test.
2. **Vì sao lưu kết quả bằng một hàm RPC thay vì ghi thẳng vào hai bảng?** Một lần làm câu phải ghi `exercise_attempts` và cộng `daily_stats`. Gộp vào một hàm thì cả hai chạy trong một transaction: rớt mạng giữa chừng không để lại lần làm bài mà thiếu thống kê (streak sai). Hàm chạy với quyền của người gọi nên RLS vẫn áp dụng; nó kiểm tra `auth.uid()` và cắt thời gian ở 120 giây.
3. **Làm bài ngữ pháp có tính vào streak không, tính thế nào?** Có. Một ngày "có học" khi có ít nhất 1 lần ôn thẻ hoặc 1 câu bài tập (`DailyStat.studied`, Phase 5). RPC cộng `exercises_done` cho ngày học theo múi giờ người dùng, và app gọi `refreshAfterExercise` để tab Hôm nay và Tiến độ tải lại.
4. **Kéo thả trên màn hình nhỏ xử lý thế nào?** Mảnh từ đặt trong `Wrap` nên tự xuống dòng; có widget test dựng màn hình 360 dp với câu 10 từ và kiểm tra không tràn. Ngoài kéo thả còn có chạm để thêm hoặc bỏ mảnh, và nút "Đặt lại". App lưu chỉ số mảnh từ nên hai mảnh trùng chữ vẫn phân biệt được.
5. **Thêm dạng bài mới thì có phải đổi bảng không?** Không cần thêm cột: câu hỏi có `type` và `payload jsonb`, giao diện đọc hai trường này. Chỉ cần thêm dạng vào `supportedExerciseTypes`, thêm một nhánh hiển thị, và một migration nới ràng buộc `check` của cột `type`. App cũ gặp dạng chưa biết thì bỏ qua câu đó chứ không lỗi.
