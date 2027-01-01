# EWU – English With You

Ứng dụng học tiếng Anh trên Android: flashcard ôn tập theo SM-2, ngữ pháp, bài đọc, tra từ điển, nhắc học, XP và huy hiệu, theo dõi tiến độ và streak. Tài khoản `admin` có thêm màn quản trị nội dung.

Đồ án cuối kỳ học phần **Lập trình trên thiết bị di động (CMP177)** – Nhóm 4.

## Thành viên

| Họ tên | MSSV | Phụ trách |
|--------|------|-----------|
| _(cập nhật)_ | | |

## Công nghệ

| Thành phần | Công nghệ | Mục đích |
|------------|-----------|----------|
| Mobile App | Flutter / Dart | Xây dựng ứng dụng |
| Backend, CSDL, Auth | Supabase (PostgreSQL, RLS, Auth) | Lưu trữ dữ liệu, đăng nhập |
| State Management | Riverpod | Quản lý trạng thái |
| Điều hướng | go_router | Điều hướng, chặn màn hình theo vai trò |
| Phát âm | flutter_tts | Đọc từ và câu ví dụ bằng giọng en-US của máy |
| Biểu đồ | fl_chart | Biểu đồ cột 7 ngày ở tab Tiến độ |
| Thông báo | flutter_local_notifications + timezone | Nhắc học hằng ngày (điện thoại tự nhắc, không cần máy chủ) |
| HTTP (từ điển) | dio | Gọi Free Dictionary API (timeout 8 giây) |
| Audio | just_audio | Phát file âm thanh phát âm từ Free Dictionary API |
| Mở liên kết ngoài | url_launcher | Mở Cambridge Dictionary trên trình duyệt khi API lỗi/404 |

## Cài đặt và chạy

1. Cài Flutter stable (nhóm dùng **Flutter 3.50.1**).
2. `flutter pub get`
3. Chép `env.example.json` thành `env.json` rồi điền `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY` (Supabase dashboard → Project Settings → API Keys, khóa **publishable**).
   `env.json` đã nằm trong `.gitignore` – **không commit file này, không bao giờ đưa `service_role` key vào app hay repo.**
4. `flutter run --dart-define-from-file=env.json`
   (VS Code: chọn cấu hình **EWU (debug)** trong `.vscode/launch.json`, đã kèm sẵn tham số này.)
   Debug Console in `Supabase: kết nối thành công` là đã kết nối được.
   Quên tham số `--dart-define-from-file=env.json` thì app hiện màn hình "App chưa có cấu hình Supabase" kèm hướng dẫn.
5. Kiểm tra trước khi mở pull request: `flutter analyze` (phải không có lỗi) và `flutter test` (phải qua hết).

## Build APK release

Khóa ký nằm **ngoài repo**, một người giữ và sao lưu. Mất khóa thì không phát hành được bản cập nhật cài đè lên bản cũ.

1. Chưa có khóa thì tạo (chỉ làm một lần cho cả nhóm, `keytool` có sẵn trong JDK của Android Studio):

   ```powershell
   keytool -genkeypair -v -keystore C:/khoa-ewu/ewu-release.jks -alias ewu -keyalg RSA -keysize 2048 -validity 10000
   ```
2. Tạo file `android/key.properties` (đã nằm trong `.gitignore`, **không commit**):

   ```
   storeFile=C:/khoa-ewu/ewu-release.jks
   storePassword=<mật khẩu>
   keyAlias=ewu
   keyPassword=<mật khẩu>
   ```
3. Build:

   ```powershell
   flutter build apk --release --dart-define-from-file=env.json
   ```
   File ra ở `build/app/outputs/flutter-apk/app-release.apk`. Chép sang điện thoại rồi mở để cài (cho phép "Cài ứng dụng không rõ nguồn gốc").

Máy không có `key.properties` vẫn build được, nhưng APK ký bằng khóa debug và có dòng CẢNH BÁO: bản đó chỉ để thử, không dùng để nộp.

## Cơ sở dữ liệu (Supabase)

Toàn bộ bảng, quyền (RLS) và dữ liệu mẫu nằm trong `supabase/`:

| File | Nội dung |
|------|----------|
| `migrations/*_profiles.sql` | Hồ sơ người dùng, vai trò `learner`/`admin`, hàm `is_admin()` |
| `migrations/*_content.sql` | Bộ từ, từ vựng, bài ngữ pháp, câu hỏi |
| `migrations/*_progress.sql` | Thẻ SM-2, nhật ký ôn, lần làm bài, thống kê theo ngày |
| `migrations/*_api_grants.sql` | Quyền bảng cho người dùng đã đăng nhập (dự án Supabase mới không tự cấp); RLS vẫn quyết định từng dòng |
| `migrations/*_flashcard_review.sql` | Hàm `record_review` (lưu 1 lượt ôn trong 1 transaction), `start_deck` (bắt đầu học cả bộ, không tạo trùng), trigger tự tạo thẻ ôn cho từ người dùng tự thêm |
| `migrations/*_grammar_practice.sql` | Hàm `record_exercise_attempt` (lưu 1 câu ngữ pháp + cộng `daily_stats` trong 1 transaction); bổ sung đáp án đúng khác cho câu sắp xếp và nguồn tham khảo cho 3 bài |
| `migrations/*_reading_passages.sql` | Bảng `reading_passages` + RLS (đọc khi đăng nhập, sửa khi admin) + 4 bài đọc mẫu (A1–B1, nguồn `EWU tự viết`) |
| `migrations/*_xp_badges.sql` | XP trong `daily_stats`, bảng `badges` và `user_badges` |
| `migrations/*_revoke_phase8_table_grants.sql` | Thu hồi quyền thừa trên bảng bài đọc và huy hiệu |
| `templates/recovery.html` | Mẫu email đặt lại mật khẩu (mã 6 số) cho Supabase chạy trên máy |
| `seed.sql` | 3 bộ từ × 20 từ, 3 bài ngữ pháp × 8 câu (đủ 3 dạng, có giải thích và nguồn tham khảo) |
| `tests/rls_check.sql` | Kiểm tra RLS: tự tạo 3 user tạm, chạy 15 phép thử, rồi tự xóa |
| `tests/flashcard_check.sql` | Kiểm tra 3 hàm trên với 2 tài khoản demo, chạy trong transaction rồi rollback |
| `tests/grammar_check.sql` | Kiểm tra `record_exercise_attempt` (lưu lần làm, cắt 120 s, cộng `daily_stats`, RLS, `anon`), cũng rollback |
| `tests/reading_check.sql` | Kiểm tra RLS `reading_passages`, trigger `words_enroll_owner` và chặn trùng cho từ thêm từ bài đọc, tự rollback |
| `tests/admin_check.sql` | Kiểm tra chỉ admin được sửa nội dung dùng chung (2 tài khoản demo, rollback) |
| `tests/xp_badges_check.sql` | Kiểm tra cộng XP và RLS huy hiệu (2 tài khoản demo, rollback) |
| `demo_progress.sql` | Gán quyền admin và tạo tiến độ giả ~9 ngày cho tài khoản demo |

**Dựng dữ liệu lên dự án Supabase chung** (chỉ một người làm, dùng Supabase CLI qua `npx supabase`):

```powershell
npx supabase login
npx supabase link --project-ref <project-ref>
npx supabase db push --remote --include-seed
```

Thiếu `--remote` thì lệnh chỉ đẩy vào database trên máy.

Máy có Docker thì chạy cục bộ: `npx supabase start` rồi `npx supabase db reset` (dựng lại bảng + seed bằng 1 lệnh).

**Tài khoản demo** (mật khẩu không ghi trong repo, nhóm tự giữ):
1. Supabase dashboard → Authentication → Users → *Add user* → tạo `learner@example.com` và `admin@example.com`, tick *Auto Confirm User*.
2. SQL Editor → dán và chạy nội dung `supabase/demo_progress.sql`.
   Chạy lại file này trước khi quay video: ngày trong dữ liệu giả tính theo hôm nay nên streak và biểu đồ luôn đúng.

**Cấu hình đăng nhập** (Supabase dashboard → Authentication, chỉ một người làm):
- *Email Templates → Reset Password*: thay liên kết bằng mã, ví dụ `<p>Mã đặt lại mật khẩu EWU: <b>{{ .Token }}</b></p>`. App đọc mã 6 số này ở màn Quên mật khẩu.
- *Sign In / Providers → Email*: đặt *Minimum password length* = 8 cho khớp với app.
- *Sign In / Providers → Email*: khi phát triển nên tắt *Confirm email* (email có sẵn của Supabase chỉ gửi vài thư mỗi giờ). Trước khi quay video thì cấu hình SMTP riêng hoặc để tắt.

**Quy ước:** chấm điểm SM-2 Khó = 2, Vừa = 4, Dễ = 5 (cột `review_logs.rating`). Mọi thời điểm lưu `timestamptz` (UTC); chỉ `daily_stats.stat_date` là ngày theo múi giờ người dùng.

**Flashcard SM-2** (`lib/features/flashcard/domain/sm2.dart`, đã chốt ở Phase 4, đổi về sau sẽ lệch dữ liệu đã lưu):
- Khó = 2 tính là quên: `repetitions` về 0, ngày mai gặp lại, ease giảm 0,32. Vừa = 4: ease giữ nguyên. Dễ = 5: ease +0,1. Ease không xuống dưới 1,3.
- Khoảng cách: lần đúng đầu tiên Vừa = 1 ngày, **Dễ = 3 ngày**; lần thứ hai 6 ngày; sau đó `khoảng cách cũ × ease` (làm tròn).
- `due_at` = 00:00 (giờ người dùng) của ngày ôn lại; "đến hạn hôm nay" = `due_at` trước 00:00 ngày mai (`endOfStudyDay()`).
- Tối đa `newCardsPerDay = 10` thẻ mới mỗi ngày học. "Từ đã thuộc" chỉ có một định nghĩa: `isMastered()` (`interval_days >= 21`).
- Ghi kết quả ôn chỉ qua RPC `record_review` (một transaction: thẻ + nhật ký + `daily_stats`).

**Ngữ pháp** (Phase 6, `lib/features/grammar/`):
- Chấm đáp án chỉ qua `isAnswerCorrect()` (`domain/grading.dart`): bỏ khoảng trắng thừa, không phân biệt hoa thường, nháy cong = nháy thẳng, bỏ dấu `. ! ?` cuối, so với danh sách `payload.accepted` (đáp án đầu tiên là đáp án hiện cho người học).
- Mỗi câu lưu ngay khi bấm "Kiểm tra" qua RPC `record_exercise_attempt` (một transaction: `exercise_attempts` + `daily_stats.exercises_done/correct_answers/study_ms`), nên làm bài cũng tính vào streak. Mỗi câu tính tối đa 120 s.
- Một bài "làm xong" khi mọi câu đã được trả lời ít nhất một lần (đúng hay sai). "Bài ngữ pháp hôm nay" chỉ có một định nghĩa: `nextLesson()` = bài đầu tiên (theo `sort_order`) chưa làm xong.
- Thêm dạng câu hỏi mới: thêm vào `supportedExerciseTypes` và một nhánh trong màn làm bài; không đổi bảng (dạng app chưa biết thì bị bỏ qua chứ không lỗi). Bảng vẫn có `check` 3 dạng, thêm dạng phải có migration nới `check`.

**Nhắc học** (Phase 8.1, `lib/features/reminder/`):
- Bật/tắt và chọn giờ ở tab Tài khoản. Lưu trên máy và ở `profiles.reminder_time`.
- `reminderScheduleProvider` tự đặt lại lịch khi mở app, sau mỗi thẻ ôn, khi đổi thẻ hoặc đổi giờ. Hết thẻ đến hạn cả hôm nay và ngày mai thì xóa lịch.
- Hẹn giờ kiểu không chính xác nên Android có thể báo trễ (tối đa khoảng 1 giờ nếu hẹn xa).
- Quay video: bản debug có nút "Gửi thử nhắc học sau 10 giây" ở tab Tài khoản khi đang bật nhắc học.

**Bài đọc & Tra từ điển** (Phase 8.2 & 8.3, `lib/features/reading/`, `lib/features/dictionary/`, `lib/features/flashcard/presentation/word_sheet.dart`):
- Chuẩn hóa từ trước khi lưu và kiểm tra trùng đi qua đúng một hàm `normalizeTerm()` (`lib/features/flashcard/domain/term.dart`).
- Bảng trượt `WordSheet` dùng chung cho cả chạm từ trong bài đọc (route `/vocabulary/readings/:id`) và ô tra từ ở tab Từ vựng.
- Gọi Free Dictionary API qua `dio` (timeout 8 giây), hiện phiên âm và tối đa 3 nghĩa đầu; phát âm ưu tiên `just_audio`, không có/lỗi thì rơi về `flutter_tts`; 404, lỗi mạng hoặc máy chủ từ điển lỗi thì có nút mở Cambridge Dictionary qua `url_launcher`.

**XP & huy hiệu** (Phase 8.4, `lib/features/gamification/`): mỗi thẻ ôn và mỗi câu ngữ pháp được cộng XP trong cùng transaction với lượt học; huy hiệu xem ở tab Tiến độ.

**Quản trị nội dung** (Phase 8.5, `lib/features/admin/`): tài khoản có vai trò `admin` vào từ tab Tài khoản để thêm, sửa, xóa bộ từ, bài ngữ pháp và bài đọc. Quyền được chặn ở cả router và RLS.

**Build Android trên máy có đường dẫn tiếng Việt có dấu** (thư mục `Môn Thiết bị di động`, tên user `Kha Nguyễn`): Gradle/Java báo `Could not find or load main class org.gradle.wrapper.GradleWrapperMain` rồi `Unable to establish loopback connection`. Cách đã chạy được (PowerShell):

```powershell
subst W: "E:\Môn Thiết bị di động\English_With_You-EWU-"   # đổi thành thư mục dự án trên máy bạn
```
```powershell
cd W:\; New-Item -ItemType Directory -Force E:\DevCache\tmp; $env:TEMP='E:\DevCache\tmp'; $env:TMP='E:\DevCache\tmp'; $env:GRADLE_OPTS='-Djdk.net.unixdomain.tmpdir=E:\DevCache\tmp -Djava.io.tmpdir=E:\DevCache\tmp -Dorg.gradle.project.kotlin.incremental=false'; flutter run --dart-define-from-file=env.json
```
Xong thì gỡ ổ ảo bằng `subst W: /d`. Gặp `Could not close incremental caches` thì xóa thư mục `build\<plugin>\kotlin` rồi chạy lại. Cách gọn hơn: chép dự án sang đường dẫn không dấu (vd `E:\ewu\nhom4_ewu`).

## Cấu trúc thư mục

```
lib/
  main.dart, app.dart
  core/        theme, router, supabase, widgets dùng chung, utils (ngày học theo múi giờ)
  features/<tên>/
    data/          repository (chỗ duy nhất gọi Supabase)
    providers/     Riverpod providers
    presentation/  màn hình
```

- Package Android: `com.nhom4.ewu`, tên hiển thị **EWU**.
- Riverpod viết tay (**không** dùng code generation), cả nhóm dùng chung một kiểu.
- Màn hình không gọi Supabase trực tiếp: repository → provider → màn hình.
- Mất mạng: mỗi yêu cầu chờ tối đa 12 giây (`core/supabase/timeout_http_client.dart`), hết giờ thì màn hình báo lỗi và có nút "Thử lại". Máy chủ có trả lời nhưng báo lỗi thì app không báo mất mạng (`core/utils/server_error.dart`). Riverpod tự thử lại đã tắt (`core/utils/no_auto_retry.dart`).
- Gọi `.order()` của Supabase phải ghi rõ `ascending: true` hoặc `false`: gói Dart mặc định xếp **giảm dần**, ngược với SQL.
- Đổi giờ UTC sang "ngày học" chỉ qua `studyDay()` trong `lib/core/utils/study_day.dart`.

## Quy ước làm việc

**Nhánh**
- `main` luôn chạy được.
- Mỗi task làm trên nhánh `feature/<tên>`, mở pull request, một người khác xem rồi merge.
- Merge bằng **merge commit**, không squash, để giữ commit của từng người.
- Không bao giờ `git push --force` lên `main`.

**Commit**
- Dạng `feat: ...`, `fix: ...`, `docs: ...`, `test: ...`, `chore: ...`.
- Commit nhỏ và đều, ít nhất vài lần mỗi tuần.
- `git config user.email` phải trùng email tài khoản GitHub, nếu không commit không được tính cho bạn.

**Supabase**
- Không sửa bảng bằng tay trên dashboard; mọi thay đổi là một file migration mới, đã push thì không sửa file cũ.
- Chỉ một người chạy `supabase db push` lên dự án chung.
- Lỡ đẩy khóa lên repo: đổi khóa trên Supabase ngay, xóa file thôi là chưa đủ.
