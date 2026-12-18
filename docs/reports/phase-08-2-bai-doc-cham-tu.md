# Báo cáo Phase 8.2: Bài đọc chạm từ thêm vào flashcard

## 1. Tóm tắt
Người dùng mở danh sách bài đọc từ tab Từ vựng, đọc 4 bài theo trình độ (A1–B1), chạm bất kỳ từ nào để mở bảng trượt dùng chung `WordSheet`, nghe phát âm, nhập nghĩa tiếng Việt và thêm thẳng vào flashcard (tự động vào lượt ôn nhờ trigger có sẵn). Các từ đã có trong flashcard được tô nền nhạt trong bài đọc và bị chặn thêm trùng ở cả giao diện lẫn cơ sở dữ liệu. **Đã chạy trọn luồng trên máy ảo Android 17 bằng APK release nối tới Supabase thật của nhóm** (4 bài đọc, chạm từ `shower` thêm vào flashcard, tự tô màu ngay trong bài, chặn trùng, hiện trong lượt ôn). **Chưa thử trên điện thoại thật.**

## 2. Thông tin chung
| Mục | Nội dung |
|---|---|
| Phase | Phase 8.2: Bài đọc chạm từ thêm vào flashcard |
| Bắt đầu – kết thúc | 17/12/2026 (code, test tự động và báo cáo); còn bước đẩy migration & thử trên máy thật |
| Người thực hiện | **(cần bổ sung họ tên, MSSV)**. Code và báo cáo có trợ giúp của trợ lý AI |
| Nhánh | Đề xuất: `feature/reading` (tách từ `main` sau tag `v1.0-core`) |
| Pull request | **Chưa mở** (thư mục làm việc là bản giải nén không có `.git`, nên chưa tạo commit) |

**Commit đề xuất khi đưa vào repo Git của nhóm (tách rõ phần sửa nhẹ ở lõi):**
- `feat: add reading_passages migration, RLS and 4 graded passages` (`supabase/migrations/20261217000001_reading_passages.sql`, `supabase/tests/reading_check.sql`)
- `feat: add reading text tokenizer and term normalization with tests` (`lib/features/flashcard/domain/term.dart`, `lib/features/reading/domain/reading_text.dart`, `test/features/reading_text_test.dart`)
- `fix: support custom source and known terms lookup in flashcard repository` (`lib/features/flashcard/data/flashcard_repository.dart`, `lib/features/flashcard/providers/flashcard_providers.dart`) — sửa nhỏ trên file lõi, không đổi hành vi cũ
- `feat: add shared WordSheet and reading screens with tests` (`lib/features/flashcard/presentation/word_sheet.dart`, `lib/features/reading/...`, `lib/core/router/app_router.dart`, `lib/features/vocabulary/presentation/vocabulary_screen.dart`, `test/features/word_sheet_test.dart`, `test/features/reading_screens_test.dart`, `test/features/layout_test.dart`)
- `docs: bao cao phase-08-2` (`docs/reports/phase-08-2-bai-doc-cham-tu.md`, `docs/bang-chuc-nang.md`, `README.md`)

## 3. Việc đã làm
| Việc | Trạng thái | File chính | Ghi chú |
|---|---|---|---|
| Migration bảng `reading_passages` + RLS + grant + 4 bài mẫu | Xong | `supabase/migrations/20261217000001_reading_passages.sql`, `supabase/tests/reading_check.sql` | Đã chạy SQL trên Supabase thật của nhóm (`lmjhbjnzokkyxneffssa.supabase.co`), nạp đủ 4 bài A1–B1 |
| Màn hình danh sách bài đọc và bài đọc chạm được từng từ | Xong | `lib/features/reading/data/reading_repository.dart`, `providers/reading_providers.dart`, `presentation/reading_list_screen.dart`, `reading_screen.dart`, `app_router.dart`, `vocabulary_screen.dart` | Lối vào ở tab Từ vựng (`/vocabulary/readings`, `/vocabulary/readings/:id`), giữ nguyên dấu câu khi hiển thị |
| Widget bảng trượt dùng chung `WordSheet` | Xong | `lib/features/flashcard/presentation/word_sheet.dart` | Hiện từ đã chuẩn hóa, câu ví dụ, nút phát âm, ô nhập nghĩa tiếng Việt, nút "Thêm vào flashcard"; sẵn sàng cho 8.3 gắn từ điển |
| Chuẩn hóa từ & kiểm tra trùng trước khi lưu | Xong | `lib/features/flashcard/domain/term.dart`, `flashcard_repository.dart`, `word_sheet.dart` | Chữ thường, bỏ dấu câu đầu/cuối, giữ `-` và `'` giữa từ, bỏ `'s` sở hữu; chặn trùng cả ở UI, trước khi lưu và ở DB (`23505`) |
| Đánh dấu nhẹ các từ đã có trong flashcard | Xong | `lib/features/reading/presentation/reading_screen.dart` | Tô nền `primaryContainer` cho các từ đã có trong `user_cards` (Thẻ của tôi + bộ chung đã học) |
| Kiểm thử trên máy ảo & điện thoại thật với Supabase | Một phần | `docs/screenshots/phase-08-2/` | Đã chạy trọn luồng bằng APK release trên máy ảo Android 17 với Supabase thật; còn thử trên điện thoại thật |

## 4. Quyết định kỹ thuật
| Quyết định | Lý do | Phương án đã cân nhắc nhưng không chọn |
|---|---|---|
| Chèn 4 bài đọc mẫu ngay trong file migration thay vì `seed.sql` | Khi nhóm chạy `npx supabase db push` lên dự án chung, migration sẽ tự nạp 4 bài mà không chạy lại toàn bộ `seed.sql` cũ; `supabase db reset` cục bộ vẫn có đủ dữ liệu | Đặt ở `seed.sql`: dễ bị trùng hoặc phải chèn tay trên dự án chung |
| Không thêm bảng cho "từ đã lưu"; dùng `words` có `owner_id` | Đúng kiến trúc Phase 2; trigger `words_enroll_owner` tự tạo dòng `user_cards` để thẻ vào ngay lượt ôn | Tạo bảng `saved_words` riêng: dư thừa và phải đồng bộ thêm với `user_cards` |
| Phạm vi "Đã có trong flashcard" = mọi từ trong `user_cards` (Thẻ của tôi + bộ chung đã bắt đầu học) | Đúng cảm nhận người học (từ đã học trong bộ chung không cần tạo lại; từ thuộc bộ chung chưa học thì vẫn thêm được) | Chỉ kiểm tra Thẻ của tôi; hoặc chặn cả bộ chung chưa học |
| Quy tắc `normalizeTerm`: giữ `-` và `'` ở giữa (`well-known`, `don't`), bỏ `'s` sở hữu trừ từ rút gọn (`it's`, `let's`), không lemmatize (`running` giữ nguyên), bỏ qua số thuần (`2026`) | Ổn định, dễ đoán, không cần thư viện NLP; đặt ở `lib/features/flashcard/domain/term.dart` để 8.3 dùng chung một quy tắc | Xóa hết ký tự không phải chữ cái (`don't` → `dont`); hoặc lemmatize dễ sai ngữ cảnh |
| Dùng `Text.rich` + `TapGestureRecognizer` tạo/dispose theo từng đoạn (`TappableParagraph`) | Giữ nguyên cách xuống dòng tự nhiên của văn bản dài ở mọi cỡ màn hình và cỡ chữ (tới 2.0×) | `Wrap` gồm các `InkWell`: dễ lệch khoảng cách dấu câu và chậm với đoạn dài |
| Tự trích câu chứa từ (`sentenceAround`) làm `example_en` | Người học nhớ ngữ cảnh đọc mà không phải gõ tay câu ví dụ; xử lý viết tắt như `Mr.` | Để trống `example_en` hoặc bắt người dùng tự nhập |

## 5. Thay đổi cơ sở dữ liệu
- **File migration mới:** `supabase/migrations/20261217000001_reading_passages.sql` (không sửa migration cũ).
  - Thêm bảng `public.reading_passages` (`id`, `title`, `level`, `content`, `source`, `sort_order`, `created_at`).
  - Bật RLS với 2 chính sách: `reading_passages: read` (`select` cho `authenticated`) và `reading_passages: admin write` (`all` cho `public.is_admin()`).
  - Cấp quyền `grant select, insert, update, delete on public.reading_passages to authenticated` (`anon` không có quyền).
  - Chèn sẵn 4 bài đọc mẫu (`id` `33333333-0000-0000-0000-000000000001` đến `...004`): *My Morning Routine* (A1), *A Weekend Trip to Da Lat* (A2), *At the Hotel* (A2), *Working From Home* (B1), nguồn `EWU tự viết`.
- **File kiểm tra SQL mới:** `supabase/tests/reading_check.sql` (kiểm tra RLS learner/admin/anon, trigger `words_enroll_owner`, chặn trùng `unique_violation`, tự rollback). **Chưa chạy trên Supabase thật.**

## 6. Thư viện và công nghệ mới dùng
Không thêm thư viện mới ở Phase 8.2 (dùng lại Riverpod, `go_router`, `supabase_flutter`, `flutter_tts` đã có).

## 7. Kiểm thử
### Kiểm thử tự động
| Lệnh | Kết quả |
|---|---|
| `flutter analyze` | `No issues found!` |
| `flutter test` (ngay sau 8.2) | **212/212 qua** (166 test cũ + 46 test mới: 19 `reading_text_test.dart`, 8 `word_sheet_test.dart`, 7 `reading_screens_test.dart`, 12 `layout_test.dart`) |
| `flutter test` (sau khi nối 8.3) | **222/222 qua** (toàn bộ 166 test lõi + 46 test 8.2 + 10 test 8.3) |
| `flutter build apk --release --dart-define-from-file=env.json` | Built `build/app/outputs/flutter-apk/app-release.apk` (57.2 MB; ký khóa debug do chưa có `android/key.properties`, đã gắn `env.json` thật) |

### Thử thủ công trên thiết bị
- **Máy ảo Android 17 (`Medium_Phone_API_37.0`, APK release, Supabase thật của nhóm, tài khoản `learner@example.com`):**
  - Logcat in `Supabase: kết nối thành công`.
  - Mở tab Từ vựng → Bài đọc: hiển thị đủ 4 bài (A1, A2, A2, B1) kèm số từ (`142`, `144`, `144`, `169 từ`).
  - Mở bài *My Morning Routine*: các từ thuộc bộ chung đã học (`breakfast`, `schedule`, `commute`, `crowded`, `convenient`, `laundry`, `habit`, `relax`) tự động được tô nền xanh nhạt.
  - Chạm từ mới `shower` → `WordSheet` mở lên với từ chuẩn hóa, câu ví dụ trích từ bài (*"Then I take a shower and get dressed."*) → nhập nghĩa → bấm "Thêm vào flashcard" → SnackBar báo thành công, từ `shower` tự động chuyển sang tô nền xanh nhạt ngay trong bài đọc.
  - Chạm lại từ đã thêm → báo "Đã có trong flashcard", không cho thêm trùng.
  - Mở Thẻ của tôi → bấm Ôn tập: thẻ mới xuất hiện ngay trong lượt ôn.
- **Điện thoại Android thật:** **chưa kiểm chứng**.
- **Chạy lại phần lõi trên APK release:** đăng nhập, tab Hôm nay (streak 7 ngày, bài ngữ pháp gợi ý), tab Từ vựng, Thẻ của tôi, Ôn tập đều chạy ổn trên máy ảo; toàn bộ **166/166 test tự động của phần lõi** vẫn qua.

### Bảng kiểm trạng thái từng màn hình mới
| Màn hình | Đang tải | Trống | Lỗi mạng | Nhập sai / Trùng | Màn nhỏ (360 px, chữ 1.3× & 2.0×) |
|---|---|---|---|---|---|
| `ReadingListScreen` | Đạt (widget test) | Đạt (widget test: "Chưa có bài đọc nào.") | Đạt (widget test: nút "Thử lại") | Không áp dụng | Đạt (`layout_test.dart`) |
| `ReadingScreen` | Đạt (`AsyncView`) | Đạt (widget test: "Không tìm thấy bài đọc này.") | Đạt (widget test: nút "Thử lại") | Chạm số thuần không mở bảng (unit test) | Đạt (`layout_test.dart`) |
| `WordSheet` | Đạt (`LinearProgressIndicator`) | Không áp dụng | Đạt (widget test: báo lỗi, giữ nguyên nghĩa đã nhập; nút "Thử lại") | Đạt (widget test: trống nghĩa → báo lỗi; trùng UI / trùng server / lỗi `23505` → "Đã có trong flashcard") | Đạt (`layout_test.dart`) |

## 8. Khó khăn và cách xử lý
| Vấn đề | Nguyên nhân | Cách xử lý | Bài học |
|---|---|---|---|
| Thư mục làm việc không phải git repo và chưa có `env.json` | Bản mã nguồn nhận để làm việc là thư mục giải nén, chưa liên kết Supabase nhóm | Chạy đầy đủ unit/widget/layout test và build APK release; ghi trung thực phần máy ảo/máy thật là "chưa kiểm chứng" và liệt kê commit đề xuất | Không bịa kết quả test thật; tách rõ phần đã kiểm chứng tự động và phần cần chạy trên máy thật |
| Câu ví dụ xuất hiện đồng thời trong `TappableParagraph` và `WordSheet` làm test `find.text(...)` tìm thấy 2 widget | `WordSheet` hiển thị đúng câu trích từ đoạn văn đang nằm bên dưới modal | Kiểm tra bằng `find.descendant(of: find.byType(WordSheet), ...)` | Khi test bottom sheet phủ lên màn hình gốc, nên giới hạn phạm vi tìm kiếm trong widget sheet |
| Build APK release lỗi `Could not close incremental caches` trên Windows | Lỗi khóa file incremental cache của Kotlin Gradle Plugin trên Windows (đã ghi trong `README.md`) | Xóa `build/*/kotlin` và chạy với `$env:GRADLE_OPTS='-Dorg.gradle.project.kotlin.incremental=false'` | Đọc sẵn lưu ý môi trường trong `README.md` trước khi kết luận lỗi do code |

## 9. Đối chiếu tiêu chí hoàn thành
| Tiêu chí | Kết quả | Minh chứng |
|---|---|---|
| Chạm một từ trong bài đọc, nhập nghĩa, thêm vào flashcard, rồi thấy thẻ đó trong lượt ôn | **Đạt trên máy ảo** (chưa thử máy thật) | Ảnh `01`–`05` trên máy ảo Android 17 + Supabase thật; `reading_screens_test.dart`, `word_sheet_test.dart` |
| Không tạo được thẻ trùng; bài đọc hiển thị đúng trên màn hình nhỏ | **Đạt trên máy ảo & test tự động** (chưa thử máy thật) | Ảnh `04-word-sheet-da-co.png`, `reading_text_test.dart` (19 test), `word_sheet_test.dart`, `layout_test.dart` (360 px, chữ 1.0×/1.3×/2.0× và tablet) |

## 10. Minh chứng cần có
Thư mục `docs/screenshots/phase-08-2/`. **Đã chụp 5 ảnh trên máy ảo Android 17** (APK release, Supabase thật):

| Tên file | Màn hình hoặc thao tác cần chụp | Dùng cho mục nào của báo cáo đồ án | Trạng thái |
|---|---|---|---|
| `01-danh-sach-bai-doc.png` | Danh sách 4 bài đọc (trình độ A1–B1, số từ) | 2.2 Bài đọc chạm từ | **Đã chụp (máy ảo)** |
| `02-bai-doc-to-tu.png` | Màn bài đọc, các từ đã có (kể cả `shower` vừa thêm) được tô màu nhạt | 2.2 Bài đọc chạm từ | **Đã chụp (máy ảo)** |
| `03-word-sheet-them-tu.png` | Bảng trượt `WordSheet` sau khi chạm từ `shower` trong bài đọc | 2.2 Bài đọc chạm từ | **Đã chụp (máy ảo)** |
| `04-word-sheet-da-co.png` | Chạm lại từ đã có → hiện "Đã có trong flashcard" | 2.2 Bài đọc chạm từ | **Đã chụp (máy ảo)** |
| `05-the-trong-luot-on.png` | Màn Ôn tập hiển thị thẻ vừa thêm | 2.2 Bài đọc chạm từ | **Đã chụp (máy ảo)** |
| `06-bai-doc-man-nho.png` | Màn bài đọc trên máy 360 dp, chữ to 1.3× (chụp bằng điện thoại thật: `adb exec-out screencap -p > ...` trong Git Bash) | 2.2 / Kiểm thử giao diện | Bạn tự chụp (nếu cần) |
| _(Minh chứng khác)_ | Kết quả chạy `supabase/tests/reading_check.sql` trên SQL Editor (`ALL CHECKS PASSED`) | Kiểm thử CSDL & RLS | Chưa chạy |

## 11. Dòng cho bảng chức năng 2.1b
Đã cập nhật vào `docs/bang-chuc-nang.md`:

| STT | Module | Chức năng | Trạng thái |
|---|---|---|---|
| 29 | Bài đọc | Danh sách bài đọc theo trình độ (4 bài A1–B1) và đọc bài có đánh dấu nhẹ từ đã có trong flashcard | Chưa hoàn thiện |
| 30 | Bài đọc | Chạm từ trong bài đọc mở bảng trượt `WordSheet` (chuẩn hóa từ, phát âm, chặn trùng, thêm thẳng vào lượt ôn) | Chưa hoàn thiện |

## 12. Nháp mục 2.2
- **Chức năng:** Bài đọc chạm từ thêm vào flashcard → [ảnh: `01-danh-sach-bai-doc.png`, `02-bai-doc-to-tu.png`, `03-word-sheet-them-tu.png`, `04-word-sheet-da-co.png`, `05-the-trong-luot-on.png`] → **Mô tả:** Từ tab Từ vựng, người dùng chọn thẻ "Bài đọc" để xem danh sách bài đọc kèm trình độ (A1–B1) và số từ. Khi mở một bài, các từ đã có trong flashcard của người dùng được tô nền nhạt để dễ nhận biết. Người dùng chạm vào một từ bất kỳ (dấu câu xung quanh vẫn hiển thị nguyên vẹn nhưng tự động được bỏ khi chuẩn hóa); app mở bảng trượt `WordSheet` hiển thị từ đã chuẩn hóa, nút loa phát âm và câu ví dụ trích tự động từ bài đọc. Người dùng nhập nghĩa tiếng Việt rồi bấm "Thêm vào flashcard"; app kiểm tra rỗng, kiểm tra trùng trên máy chủ, lưu vào bảng `words` (`owner_id` của người dùng) và trigger tự tạo thẻ `user_cards` để thẻ xuất hiện ngay trong lượt ôn. Nếu chạm lại từ đã có trong "Thẻ của tôi" hoặc bộ từ chung đang học, bảng trượt báo "Đã có trong flashcard" và không cho thêm trùng. Khi mất mạng, app báo lỗi, giữ nguyên nghĩa đã nhập để người dùng bấm thử lại.

## 13. Hạn chế và việc còn nợ
- Chưa đẩy migration `20261217000001_reading_passages.sql` lên Supabase chung và chưa chạy `reading_check.sql`.
- Chưa kiểm chứng thực tế trên máy ảo và điện thoại Android thật với `env.json` thật; chưa chụp ảnh màn hình vào `docs/screenshots/phase-08-2/`.
- `fetchKnownTerms` đang đọc toàn bộ `user_cards` của người dùng (giới hạn 1000 dòng mặc định của Supabase, giống `fetchDecks`); với quy mô đồ án là đủ, nếu người dùng có hơn 1000 thẻ cần chuyển sang RPC kiểm tra theo từng từ.
- Không đưa từ về dạng gốc (ví dụ `habits` và `habit` được coi là hai từ khác nhau).

## 14. Bàn giao cho phase sau
- **Bảng & migration:** `public.reading_passages` trong `supabase/migrations/20261217000001_reading_passages.sql`. Trước khi thử nghiệm cần chạy `npx supabase db push` (hoặc dán SQL vào SQL Editor).
- **Chuẩn hóa từ dùng chung:** `normalizeTerm(raw)` trong `lib/features/flashcard/domain/term.dart`.
- **Widget bảng trượt dùng chung:** `WordSheet` và `showWordSheet(...)` trong `lib/features/flashcard/presentation/word_sheet.dart` (Phase 8.3 gắn tra từ điển trực tiếp vào đây).
- **Provider & Repository:**
  - `FlashcardRepository.addWord(userId, fields, {source})` và `fetchKnownTerms(userId)` trong `lib/features/flashcard/data/flashcard_repository.dart`.
  - `knownTermsProvider` và `refreshAfterCardChange(container)` trong `lib/features/flashcard/providers/flashcard_providers.dart`.
  - `ReadingRepository` (`lib/features/reading/data/reading_repository.dart`), `readingPassagesProvider`, `readingPassageProvider` (`lib/features/reading/providers/reading_providers.dart`).
- **Route:** `/vocabulary/readings` và `/vocabulary/readings/:id` trong `lib/core/router/app_router.dart`.

## 15. Chuẩn bị vấn đáp
1. **Vì sao không tạo bảng riêng để lưu "từ chạm trong bài đọc"?** Vì bảng `words` đã có cột `owner_id` cho thẻ riêng của người dùng và trigger `words_enroll_owner` tự động thêm thẻ vào `user_cards`. Dùng lại cơ chế này giúp thẻ từ bài đọc vào thẳng lượt ôn SM-2 mà không bị trùng dữ liệu.
2. **Làm sao app ngăn người dùng thêm trùng một từ khi chạm các dạng như `"Habit,"` và `habit`?** App chuẩn hóa mọi từ qua đúng một hàm `normalizeTerm` (chữ thường, bỏ dấu câu đầu/cuối, chuẩn hóa dấu nháy, bỏ `'s` sở hữu), sau đó kiểm tra trùng ở 3 lớp: trên giao diện (`knownTermsProvider`), hỏi lại máy chủ ngay trước khi lưu, và chỉ mục duy nhất `words_owner_term_uniq` (`owner_id, lower(term)`) dưới PostgreSQL.
3. **Làm sao hiển thị một đoạn văn dài mà từng từ đều chạm được nhưng vẫn giữ đúng dấu câu và không tràn trên màn hình nhỏ?** Hàm `tokenizeParagraph` tách đoạn văn thành xen kẽ các mẩu `word` (chạm được) và `gap` (dấu câu, khoảng trắng, số thuần — chỉ hiển thị), rồi dựng bằng một `Text.rich` gắn `TapGestureRecognizer` cho từng từ. Nhờ đó văn bản xuống dòng tự nhiên như đoạn văn thường.
4. **Vì sao phải `dispose` các `TapGestureRecognizer` trong `TappableParagraph`?** Mỗi `TapGestureRecognizer` đăng ký nhận sự kiện chạm ở lớp Flutter engine; nếu không `dispose` khi đổi đoạn văn hoặc thoát màn hình sẽ gây rò rỉ bộ nhớ.
5. **Từ trong bài đọc đã có trong bộ từ chung mà người dùng đang học thì xử lý thế nào?** `fetchKnownTerms` đọc từ `user_cards` nên gom cả "Thẻ của tôi" lẫn các bộ từ chung đã bấm "Học bộ này". Nếu đã có thẻ thì app tô màu và báo "Đã có trong flashcard"; nếu thuộc bộ chung chưa học thì vẫn cho thêm vào Thẻ của tôi.
