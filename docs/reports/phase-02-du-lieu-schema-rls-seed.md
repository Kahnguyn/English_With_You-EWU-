# Báo cáo Phase 2: Thiết kế dữ liệu (schema, RLS, seed)

## 1. Tóm tắt
Đã chốt toàn bộ bảng của phần lõi (9 bảng), quyền truy cập bằng RLS, dữ liệu mẫu (3 bộ từ × 20 từ, 3 bài ngữ pháp × 8 câu) và tiến độ giả 9 ngày cho tài khoản demo; tất cả đã chạy trên dự án Supabase chung. Khi kiểm tra RLS phát hiện các bảng chưa được cấp quyền cho người dùng đã đăng nhập (app không đọc được bảng nào), đã sửa bằng migration mới và 15/15 phép thử RLS đạt. Còn thiếu: chưa tự thử đăng nhập 2 tài khoản demo trong app, chưa chụp ảnh minh chứng.

## 2. Thông tin chung
| Mục | Nội dung |
|---|---|
| Phase | Phase 2: Thiết kế dữ liệu (schema, RLS, seed) |
| Bắt đầu | 14/12/2026 (ngày tạo các file migration) |
| Kết thúc | 16/12/2026 |
| Người thực hiện | **(cần bổ sung họ tên, MSSV)**, tài khoản Git `nguyenkha07112006` |
| Nhánh | `cc48ccd` commit thẳng lên `main`; phần bổ sung ở nhánh `feature/phase-02-rls-seed` (chưa push, chưa mở pull request) |
| Pull request | Chưa có |

Commit chính:
| Hash | Thông điệp |
|---|---|
| `cc48ccd` | feat: database schema, RLS and seed data (phase 2) |
| `3762185` | feat: grammar seed to 8 exercises per lesson and RLS check script |
| `5dcea80` | fix: grant table privileges to authenticated role |
| `4f758e2` | test: fix RLS check script types, add identity insert check; demo progress counts 8 exercises |
| (commit báo cáo) | docs: bao cao phase-02 |

## 3. Việc đã làm
| Việc | Trạng thái | File chính | Ghi chú |
|---|---|---|---|
| Cài Supabase CLI, `supabase init`, `supabase link`, commit `supabase/` | Xong | `supabase/config.jsonc`, `supabase/.gitignore` | Dùng qua `npx supabase`; `.temp/` không commit |
| Migration `profiles` + trigger tạo hồ sơ khi có user mới | Xong | `migrations/20261214000001_profiles.sql` | display_name lấy từ metadata, role `learner`, timezone `Asia/Ho_Chi_Minh`, reminder_time null |
| Chặn người dùng tự sửa `role` | Xong | `20261214000001_profiles.sql` | Chỉ cấp quyền update 3 cột `display_name, timezone, reminder_time`; đã thử (phép thử 9) |
| Hàm `is_admin()` (security definer, set search_path) | Xong | `20261214000001_profiles.sql` | Dùng trong chính sách RLS |
| Migration nội dung chung: decks, words, grammar_lessons, grammar_exercises | Xong | `20261214000002_content.sql` | Cột thứ tự tên `sort_order` (vì `order` là từ khóa SQL) |
| Migration tiến độ: user_cards, review_logs, exercise_attempts, daily_stats | Xong | `20261214000003_progress.sql` | Tên cột daily_stats khác gợi ý, xem mục 4 |
| Ràng buộc check / not null / on delete cascade | Xong | 3 migration trên | check role, type, rating 0–5, ease_factor ≥ 1.3 |
| RLS bật cho mọi bảng + chính sách | Xong | 3 migration trên | |
| Cấp quyền bảng cho role `authenticated` | Xong | `20261216000001_api_grants.sql` | Phát hiện khi chạy kiểm tra RLS, xem mục 8 |
| `seed.sql`: 2–3 bộ từ × 20–30 từ | Xong | `supabase/seed.sql` | 3 bộ × 20 từ, có phiên âm, nghĩa, ví dụ, nguồn `EWU team` |
| `seed.sql`: 3–4 bài ngữ pháp × 8–10 câu, đủ dạng | Xong | `supabase/seed.sql` | 3 bài × 8 câu, mỗi bài đủ fill_blank / multiple_choice / reorder |
| Tiến độ giả 7–10 ngày có 1 ngày nghỉ, dùng ngày tương đối | Xong | `supabase/demo_progress.sql` | Tách khỏi seed vì cần tài khoản có sẵn; ngày tính theo hôm nay giờ Việt Nam |
| Cách tạo 2 tài khoản demo, nâng admin bằng SQL, ghi README | Xong | `README.md` | Không ghi mật khẩu |
| Kiểm tra RLS | Xong | `supabase/tests/rls_check.sql` | 15/15 đạt trên dự án chung |

## 4. Quyết định kỹ thuật
| Quyết định | Lý do | Phương án đã cân nhắc nhưng không chọn |
|---|---|---|
| Chặn sửa `role` bằng cách chỉ cấp quyền update 3 cột | Postgres tự chặn, không cần viết trigger | Trigger so sánh giá trị cũ/mới |
| `is_admin()` là `security definer`, `search_path = ''` | Chính sách trên `profiles` gọi được mà không đệ quy RLS; chống chiếm quyền qua search_path | Đọc role trong JWT (phải cấu hình custom claims) |
| Tiến độ giả để ở `demo_progress.sql`, không ở `seed.sql` | Cần tài khoản demo có mật khẩu, mà mật khẩu không được nằm trong repo | Tạo user trong seed |
| Giữ tên cột `daily_stats`: `cards_reviewed`, `exercises_done`, `correct_answers` | Migration đã push, quy ước cấm sửa migration cũ; đổi tên phải thêm migration mới mà không được gì về chức năng | Đổi sang `reviews_count`, `exercises_count`, `correct_count` như gợi ý |
| Khóa chính `daily_stats` là (user_id, stat_date) | Đúng yêu cầu "duy nhất theo người + ngày", upsert dễ | Thêm cột id riêng |
| Cấp quyền bảng bằng migration riêng, mọi bảng phase sau phải tự có dòng `grant` | Dự án Supabase mới không còn tự cấp quyền cho bảng mới | `alter default privileges` (ẩn, dễ quên khi đọc migration) |
| Thu hồi mọi quyền của `anon` và quyền TRUNCATE của `authenticated` | Chưa đăng nhập thì không cần đọc gì; TRUNCATE bỏ qua RLS | Để mặc định |
| Khóa `payload.explanation` (không phải `explanation_vi`) | Đã dùng trong seed và migration; prompt chỉ ghi "gợi ý" | Đổi tên khóa |
| Chấm SM-2: Khó = 2, Vừa = 4, Dễ = 5 | Ghi trong README để Phase sau dùng thống nhất | |

## 5. Thay đổi cơ sở dữ liệu
**`20261214000001_profiles.sql`**
- Bảng `profiles` (id → `auth.users` on delete cascade, display_name, role check `learner|admin`, timezone mặc định `Asia/Ho_Chi_Minh`, reminder_time, created_at).
- Hàm `handle_new_user()` + trigger `on_auth_user_created` trên `auth.users`.
- Hàm `is_admin()`.
- RLS: `profiles: read own, admin reads all` (select), `profiles: update own` (update).
- Quyền: thu hồi insert/update/delete; chỉ cấp update cột `display_name, timezone, reminder_time`.

**`20261214000002_content.sql`**
- Bảng `decks` (owner_id null = nội dung chung), `words` (term, part_of_speech, phonetic, meaning_vi, definition_en, example_en, audio_url, source; check từ chung phải thuộc một bộ), `grammar_lessons` (title, level, summary, content, sort_order), `grammar_exercises` (type check 3 dạng, payload jsonb bắt buộc có mảng `accepted`).
- Index: `words(deck_id)`, `words(owner_id)`, unique `words(owner_id, lower(term))` cho thẻ riêng, `grammar_exercises(lesson_id)`.
- RLS: decks/words đọc chung hoặc của mình, ghi của mình hoặc admin ghi nội dung chung (thẻ riêng chỉ được gắn vào bộ của mình); grammar đọc khi đăng nhập, admin ghi.

**`20261214000003_progress.sql`**
- Bảng `user_cards` (unique user_id + word_id, ease_factor 2.5, interval_days 0, repetitions 0, due_at, last_reviewed_at; index user_id + due_at), `review_logs` (rating 0–5, khoảng cách trước/sau, duration_ms, reviewed_at), `exercise_attempts` (answer, is_correct, duration_ms, attempted_at), `daily_stats` (khóa user_id + stat_date; cards_reviewed, exercises_done, correct_answers, study_ms, xp).
- RLS: mỗi bảng chỉ `user_id = auth.uid()`; khi ghi thẻ/nhật ký còn kiểm tra từ/thẻ đó người dùng nhìn thấy được.

**`20261216000001_api_grants.sql`** (mới)
- Thu hồi mọi quyền của `anon` trên các bảng `public`; thu hồi truncate/trigger/references của `authenticated`.
- Cấp `select` trên `profiles`; cấp `select, insert, update, delete` trên 8 bảng còn lại cho `authenticated`.
- Đã áp lên dự án chung qua SQL Editor và ghi vào `supabase_migrations.schema_migrations` (version `20261216000001`) để `supabase db push` sau này không chạy lại.

**Seed**
- `seed.sql`: thêm 9 câu (mỗi bài thêm câu 6–8), từ 15 lên 24 câu. Đã chạy riêng đoạn thêm này trên dự án chung.
- `demo_progress.sql`: ngày làm bài 1 ghi 8 câu (trước là 5) cho khớp số câu mới.

## 6. Thư viện và công nghệ mới dùng
| Thành phần | Gói (phiên bản) | Mục đích |
|---|---|---|
| Quản lý CSDL | Supabase CLI v3.6.0 (qua `npx supabase`) | Tạo và đẩy migration, seed |
| CSDL | PostgreSQL 17 (Supabase Cloud) | Lưu dữ liệu, RLS |

## 7. Kiểm thử
| Lệnh / thao tác | Kết quả thật |
|---|---|
| `flutter analyze` | No issues found |
| `flutter test` | 12/12 test qua (phase này không thêm test Dart) |
| `supabase/tests/rls_check.sql` trên dự án chung (SQL Editor) | 15/15 đạt (bảng ở mục 9) |
| Đếm dữ liệu sau seed | 3 bộ từ, 60 từ, 3 bài ngữ pháp, 24 câu; mỗi bài đủ 3 dạng |
| Tiến độ tài khoản `learner@example.com` sau `demo_progress.sql` | 20 thẻ, 10 thẻ đến hạn ngay, 14 lượt ôn, 8 lần làm bài, 8 ngày học: 1–5 và 7–9 ngày trước (nghỉ ngày thứ 6) |
| Dọn dẹp sau kiểm tra RLS | 0 user tạm, 0 từ tạm còn lại |
| Đăng nhập tài khoản demo trong app | **Chưa kiểm chứng** |

Phase này không có màn hình mới nên không có bảng kiểm đang tải / trống / lỗi mạng / nhập sai / màn hình nhỏ.

## 8. Khó khăn và cách xử lý
| Vấn đề | Nguyên nhân | Cách xử lý | Bài học |
|---|---|---|---|
| Kiểm tra RLS báo `permission denied for table daily_stats`; app không đọc được `profiles` nên màn Tài khoản không tải được (mất nút Đăng xuất) | Dự án Supabase mới không còn tự cấp quyền select/insert/update/delete cho `authenticated` trên bảng mới; `anon`/`authenticated` chỉ có REFERENCES, TRIGGER, TRUNCATE | Thêm migration `20261216000001_api_grants.sql` | RLS chỉ lọc dòng, còn quyền vào bảng phải `grant` riêng; mỗi bảng mới phải có dòng grant |
| Tài khoản demo đầu tiên không đăng nhập được | Đăng ký trên dự án có bật Confirm email, gõ nhầm email `admin@123example.com` nên không nhận được thư xác nhận | Sửa email và xác nhận bằng SQL | `config.jsonc` ghi `enable_confirmations: false` nhưng dự án chung đang bật; khi phát triển nên tắt Confirm email trên dashboard |
| Script kiểm tra RLS lỗi kiểu khi chạy lần đầu | `text[] \|\| 'chuỗi'` bị Postgres hiểu là ghép mảng; cột uuid/jsonb cần ép kiểu khi `insert ... select` | Dùng `array_append`, thêm `::uuid`, `::jsonb` | Script SQL phải chạy thật mới biết đúng |
| Số câu ngữ pháp chỉ 5/bài, yêu cầu 8–10 | Seed ban đầu làm thiếu | Thêm 3 câu mỗi bài | Đối chiếu checklist trước khi coi là xong |

## 9. Đối chiếu tiêu chí hoàn thành
| Tiêu chí | Kết quả | Minh chứng |
|---|---|---|
| Migration + seed dựng lại toàn bộ bảng và dữ liệu bằng một lệnh | **Đạt một phần** | Trên dự án chung đã có đủ 4 migration và dữ liệu. Chưa chạy lại từ đầu bằng `supabase db reset` (máy không có Docker) |
| Kiểm tra RLS với 2 tài khoản đạt đủ các trường hợp | **Đạt** | 15/15: A đọc được tiến độ của mình; A không đọc daily_stats, user_cards, hồ sơ của B; A không ghi tiến độ cho B; người học không sửa/thêm từ chung, không sửa bài ngữ pháp, không tự nâng role; người học tạo được thẻ riêng và ghi được lần làm bài; B không thấy thẻ riêng của A; admin sửa được từ chung và đọc mọi hồ sơ; chưa đăng nhập không đọc được nội dung |
| Tài khoản demo đăng nhập được, tiến độ giả đúng 7–10 ngày gần nhất | **Đạt một phần** | Tiến độ 8 ngày trong 9 ngày gần nhất đã kiểm bằng SQL; 2 tài khoản đã xác nhận email, đúng role. **Chưa tự thử đăng nhập** |

## 10. Minh chứng cần có
Đặt ảnh ở `docs/screenshots/phase-02/`. Chụp trong trình duyệt (Supabase dashboard), che email thật và khóa.

| Tên file | Màn hình hoặc thao tác cần chụp | Dùng cho mục nào | Đã chụp? |
|---|---|---|---|
| `01-table-words.png` | Table Editor → `words`, thấy các từ của bộ Daily Life | 2.1a (CSDL), vấn đáp | Chưa |
| `02-table-grammar-exercises.png` | Table Editor → `grammar_exercises`, cột type và payload | 2.1a, vấn đáp | Chưa |
| `03-rls-policies.png` | Authentication → Policies (danh sách chính sách các bảng) | Vấn đáp RLS | Chưa |
| `04-rls-check-result.png` | SQL Editor chạy `supabase/tests/rls_check.sql`, bảng 15 dòng `passed = true` | Vấn đáp RLS | Chưa |
| `05-daily-stats-demo.png` | Table Editor → `daily_stats` lọc theo learner, thấy 8 ngày | Vấn đáp seed | Chưa |
| `06-migrations.png` | Database → Migrations (4 bản) | Vấn đáp quy trình | Chưa |
| `07-git-log.png` | `git log --oneline` của nhánh phase 2 | Báo cáo mục link Git | Chưa |

## 11. Dòng cho bảng chức năng 2.1b
| STT | Module | Chức năng | Trạng thái |
|---|---|---|---|
| 1 | Dữ liệu | Lưu hồ sơ người dùng, vai trò người học / quản trị | Hoàn thành |
| 2 | Dữ liệu | Phân quyền dữ liệu (mỗi người chỉ thấy tiến độ của mình, chỉ admin sửa nội dung chung) | Hoàn thành |
| 3 | Dữ liệu | Dữ liệu mẫu: 3 bộ từ vựng, 3 bài ngữ pháp | Hoàn thành |
| 4 | Dữ liệu | Tài khoản demo và tiến độ học mẫu | Chưa hoàn thiện (chưa thử đăng nhập trong app) |

## 12. Nháp mục 2.2
Không áp dụng (phase này không có màn hình).

## 13. Hạn chế và việc còn nợ
- Chưa thử đăng nhập `learner@example.com` và `admin@example.com` trong app.
- Chưa chạy `supabase db reset` để chứng minh dựng lại từ đầu bằng một lệnh (cần Docker).
- `seed.sql` không chạy lại được trên database đã có dữ liệu (id bộ từ cố định sẽ trùng); chỉ dùng cho database trống.
- Dự án chung đang bật Confirm email trong khi `config.jsonc` ghi tắt; nên tắt trên dashboard khi phát triển.
- Màn Quên mật khẩu cần mẫu email có mã 6 số, nhưng dự án đang dùng mẫu mặc định (muốn sửa mẫu phải cấu hình SMTP riêng).
- Commit `cc48ccd` đi thẳng lên `main`, không qua pull request; nhánh `feature/phase-02-rls-seed` chưa push.
- Chưa chụp ảnh minh chứng (mục 10).

## 14. Bàn giao cho phase sau
- **Bảng:** `profiles`, `decks`, `words`, `grammar_lessons`, `grammar_exercises`, `user_cards`, `review_logs`, `exercise_attempts`, `daily_stats` (chi tiết mục 5).
- **Hàm SQL:** `public.is_admin()`.
- **Quy ước:**
  - Chấm SM-2: Khó = 2, Vừa = 4, Dễ = 5, lưu ở `review_logs.rating`.
  - Mọi thời điểm là `timestamptz` (UTC); chỉ `daily_stats.stat_date` là ngày theo giờ người dùng, đổi qua `studyDay()` trong `lib/core/utils/study_day.dart`.
  - Cột thống kê ngày: `cards_reviewed`, `exercises_done`, `correct_answers`, `study_ms`, `xp`.
  - `grammar_exercises.payload`: luôn có `accepted` (mảng), `explanation`; thêm `options` (multiple_choice) hoặc `tokens` (reorder).
  - **Mỗi bảng mới (Phase 8) phải có dòng `grant ... to authenticated` trong migration**, nếu không app sẽ báo permission denied.
- **Dữ liệu cố định cho code/test:** id bộ từ `11111111-0000-0000-0000-00000000000{1,2,3}`, id bài ngữ pháp `22222222-0000-0000-0000-00000000000{1,2,3}`.
- **Trước khi quay video:** chạy lại `supabase/demo_progress.sql` để streak và biểu đồ tính theo đúng ngày quay.
- **Kiểm tra lại RLS** sau mỗi migration mới: chạy `supabase/tests/rls_check.sql` trong SQL Editor.

## 15. Chuẩn bị vấn đáp
1. **RLS là gì, sao không kiểm tra quyền trong app?**
   RLS là chính sách ở từng dòng trong Postgres. Khóa publishable nằm trong app nên ai cũng lấy được và gọi API trực tiếp; chỉ có kiểm tra ở CSDL mới chặn được. Router trong app chỉ để điều hướng.
2. **Vì sao tách nội dung chung với tiến độ từng người?**
   Nội dung chung (từ, bài ngữ pháp) một bản cho mọi người, chỉ admin sửa. Tiến độ (thẻ SM-2, nhật ký ôn, thống kê ngày) là của riêng từng người, RLS `user_id = auth.uid()`. Gộp chung thì phải chép nội dung cho từng người và rất khó phân quyền.
3. **Người học có tự nâng mình lên admin được không?**
   Không. Người dùng chỉ được cấp quyền update 3 cột `display_name, timezone, reminder_time`; sửa `role` bị Postgres từ chối (phép thử 9: "permission denied for table profiles").
4. **Đã gặp lỗi gì khó nhất?**
   Bật RLS và viết chính sách đủ cả rồi mà app vẫn không đọc được: dự án Supabase mới không tự cấp quyền vào bảng. RLS chỉ lọc dòng; quyền vào bảng phải `grant` riêng. Đã sửa bằng migration mới thay vì sửa migration cũ.
5. **Sao streak trong video không về 0?**
   Tiến độ mẫu tính theo ngày tương đối so với hôm nay (`today - i`, giờ Việt Nam), chạy lại `demo_progress.sql` trước khi quay là streak luôn đúng.
