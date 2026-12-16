# EWU – English With You

Ứng dụng học tiếng Anh trên Android: flashcard ôn tập theo SM-2, ngữ pháp, theo dõi tiến độ và streak.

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

## Cài đặt và chạy

1. Cài Flutter stable (nhóm dùng **Flutter 3.50.1**).
2. `flutter pub get`
3. Chép `env.example.json` thành `env.json` rồi điền `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY` (Supabase dashboard → Project Settings → API Keys, khóa **publishable**).
   `env.json` đã nằm trong `.gitignore` – **không commit file này, không bao giờ đưa `service_role` key vào app hay repo.**
4. `flutter run --dart-define-from-file=env.json`
   (VS Code: chọn cấu hình **EWU (debug)** trong `.vscode/launch.json`, đã kèm sẵn tham số này.)
   Debug Console in `Supabase: kết nối thành công` là đã kết nối được.

## Cơ sở dữ liệu (Supabase)

Toàn bộ bảng, quyền (RLS) và dữ liệu mẫu nằm trong `supabase/`:

| File | Nội dung |
|------|----------|
| `migrations/*_profiles.sql` | Hồ sơ người dùng, vai trò `learner`/`admin`, hàm `is_admin()` |
| `migrations/*_content.sql` | Bộ từ, từ vựng, bài ngữ pháp, câu hỏi |
| `migrations/*_progress.sql` | Thẻ SM-2, nhật ký ôn, lần làm bài, thống kê theo ngày |
| `migrations/*_api_grants.sql` | Quyền bảng cho người dùng đã đăng nhập (dự án Supabase mới không tự cấp); RLS vẫn quyết định từng dòng |
| `seed.sql` | 3 bộ từ × 20 từ, 3 bài ngữ pháp × 8 câu (đủ 3 dạng) |
| `tests/rls_check.sql` | Kiểm tra RLS: tự tạo 3 user tạm, chạy 15 phép thử, rồi tự xóa |
| `demo_progress.sql` | Gán quyền admin và tạo tiến độ giả ~9 ngày cho tài khoản demo |

**Dựng dữ liệu lên dự án Supabase chung** (chỉ một người làm, dùng Supabase CLI qua `npx supabase`):

```powershell
npx supabase login
npx supabase link --project-ref <project-ref>
npx supabase db push --include-seed
```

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
