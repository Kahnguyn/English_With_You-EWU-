# Báo cáo Phase 8.5: Màn hình admin

## 1. Tóm tắt
Tài khoản admin thêm, sửa, xóa bộ từ, từ vựng chung, bài ngữ pháp, câu hỏi (3 dạng) và bài đọc ngay trong app; người học thấy thay đổi ngay khi mở lại danh sách. Đã chạy trọn trên **máy ảo** Android 17 với **Supabase chung của nhóm**: admin thêm từ và câu hỏi, người học thấy ngay, admin xóa lại. **Chưa** chạy phép thử gọi thẳng API bằng tài khoản người học trên DB thật (đã viết sẵn file kiểm tra SQL), **chưa** thử điện thoại thật. Quản lý bài đọc được thêm sau khi gộp Phase 8.2 của bạn Kiệt.

## 2. Thông tin chung
| Mục | Nội dung |
|---|---|
| Phase | Phase 8.5: Màn hình admin |
| Bắt đầu – kết thúc | 18/12/2026 (code, thử trên máy ảo, báo cáo); còn phép thử API và điện thoại thật |
| Người thực hiện | **(cần bổ sung họ tên, MSSV)**, Git trên máy: `dangvo0509 <dangvo0509@gmail.com>`. Code và báo cáo có trợ giúp của Claude Code |
| Nhánh | `feature/admin` |
| Pull request | **Chưa mở** (nhánh chưa push) |

**Khác với prompt:** tag `v1.0-core` chưa có, nên nhánh tách từ `main` (`3adbc84`). Sau đó đã gộp `main` mới (`b894e37`: Phase 8.2 bài đọc, 8.3 từ điển của bạn Kiệt) và thêm quản lý bài đọc theo checklist.

| Hash | Thông điệp |
|---|---|
| `e128cb7` | feat: pure admin form checks and grammar payload builder with unit tests |
| `372e1ee` | feat: admin repository and providers for shared content |
| `e159056` | feat: admin screens to add, edit and delete decks, words, lessons and exercises |
| `746c640` | test: SQL check that only admins can write shared content |
| `f440fc9` (nhánh gộp `test/phase-08-4-8-5`) | test: admin screens return with Back after saving a word |
| `8a1490f` | docs: bao cao phase-08-5 |
| `6a66fbb` | Merge origin/main (Phase 8.2, 8.3) into feature/admin |
| `642e454` | feat: admin can add, edit and delete reading passages |
| `7cdfd35` | test: SQL check covers reading passages |
| (commit cập nhật báo cáo) | docs: cap nhat bao cao phase-08-5 (bai doc) |

## 3. Việc đã làm
| Việc | Trạng thái | File chính | Ghi chú |
|---|---|---|---|
| Lối vào khu admin dưới `/admin/...`, chỉ hiện với admin | Xong | `lib/core/router/app_router.dart`, `lib/features/admin/presentation/admin_screen.dart` | Mục "Quản trị nội dung" ở tab Tài khoản đã có từ Phase 3; router chặn mọi đường dẫn `/admin/...` với người học |
| CRUD bộ từ và từ vựng chung, tìm kiếm, kiểm tra dữ liệu, xác nhận xóa | Xong | `presentation/admin_vocabulary_screens.dart`, `data/admin_repository.dart` | Tìm theo từ hoặc nghĩa; chỉ đụng tới `owner_id is null` |
| CRUD bài ngữ pháp và câu hỏi, form theo dạng bài sinh đúng `payload` | Xong | `presentation/admin_grammar_screens.dart`, `domain/admin_forms.dart` | Điền từ (bắt buộc có `___`), trắc nghiệm (chọn 1 phương án đúng), sắp xếp câu (tự tách và trộn mảnh từ) |
| Quản lý bài đọc | Xong | `presentation/admin_reading_screens.dart` | Thêm/sửa/xóa bài; form đếm số đoạn và số từ bằng `tokenizePassage()` của Phase 8.2 nên khớp cách màn đọc chia đoạn. Không cần migration: RLS `reading_passages` đã chỉ cho admin ghi |
| Thử người học gọi thẳng API sửa từ chung | Một phần | `supabase/tests/admin_check.sql` | File kiểm tra đã viết (người học sửa/xóa/thêm bị chặn, admin làm được, rollback). **Chưa chạy** trên DB chung. Trong app: người học không vào được khu admin (đã thử trên máy ảo) |

## 4. Quyết định kỹ thuật
| Quyết định | Lý do | Phương án đã cân nhắc nhưng không chọn |
|---|---|---|
| Không cần migration mới | RLS của Phase 2 đã cho `is_admin()` ghi nội dung chung; quyền bảng đã cấp ở `api_grants` | Thêm hàm RPC riêng cho admin |
| Sửa/xóa gọi kèm `.select('id').single()` | RLS lọc mất dòng thì PostgREST trả về "0 dòng, không lỗi". Có `.single()` thì app nhận lỗi và báo "không có quyền / không tìm thấy" thay vì báo đã lưu | Tin vào "không lỗi" là đã lưu |
| Kiểm tra form và dựng `payload` bằng hàm Dart thuần (`ExerciseDraft`) | Test được bằng unit test; một chỗ duy nhất quyết định dạng `payload` mà màn làm bài đọc | Dựng JSON thẳng trong widget |
| Câu sắp xếp: admin chỉ gõ câu đúng, app tự tách và trộn mảnh từ, có nút "Trộn lại" | Ít sai sót; kiểm tra mọi đáp án chấp nhận phải dùng đúng các mảnh đó (so theo cách chấm bài) | Admin tự gõ danh sách mảnh từ |
| Sau mỗi lần ghi, tải lại cả màn admin lẫn các màn người học (`refreshAfterContentChange`) | Admin đang dùng máy này thấy ngay ở tab Từ vựng/Ngữ pháp; máy khác thấy khi mở lại hoặc kéo để tải lại | Realtime subscription: ngoài phạm vi |
| Hộp thoại xóa ghi rõ mất tiến độ của MỌI người học | Đúng quyết định đã chốt; dữ liệu xóa theo `on delete cascade` | |
| Xóa bài đọc không xóa thẻ người học đã thêm từ bài | Thẻ đó là từ riêng của người học (`owner_id`), không liên kết khóa ngoại với bài; hộp thoại nói rõ điều này | |
| Số đoạn/số từ ở vị trí counter của ô nội dung | Dòng lỗi "Nhập nội dung" thay chỗ `helperText`, nên đặt ở helper thì bị che sau lần lưu thất bại (test phát hiện) | `helperText` |
| Câu hỏi mới mặc định đứng cuối bài | Thứ tự = số lớn nhất hiện có + 1 | Bắt admin tự nhập |

## 5. Thay đổi cơ sở dữ liệu
Không có migration mới (bảng `reading_passages` và RLS của nó do Phase 8.2 thêm). Thêm file kiểm tra `supabase/tests/admin_check.sql` (chạy trong transaction rồi rollback), có cả phép thử cho bài đọc.

## 6. Thư viện và công nghệ mới dùng
Không thêm gói mới. Dùng sẵn: go_router (route lồng nhau dưới `/admin`), Riverpod (`FutureProvider.autoDispose.family`), supabase_flutter.

## 7. Kiểm thử
**Lệnh tự động** (nhánh gộp `test/phase-08-4-8-5`):
- `flutter analyze`: No issues found.
- Sau khi gộp `main` mới (Phase 8.2, 8.3) và Phase 8.4 vào nhánh `test/phase-08-gop`: `flutter test` **257/257 qua**. Trước khi gộp: 199/199. Phase này thêm 23 test: `admin_forms_test.dart` (11: ô bắt buộc, tìm kiếm, payload và lỗi của từng dạng câu hỏi, trộn mảnh từ, đọc lại payload), `admin_screens_test.dart` (9: tìm kiếm, hộp thoại xóa Hủy/Xóa, RLS từ chối thì báo không có quyền, lưu từ đúng cột, câu trắc nghiệm, câu điền từ thiếu `___`, câu sắp xếp, danh sách và xóa bài đọc, form bài đọc), `widget_test.dart` (+1: người học gõ `/admin/decks`, `/admin/decks/d1/edit`, `/admin/grammar/new`, `/admin/readings`, `/admin/readings/new` đều bị đưa về Hôm nay), `admin_navigation_test.dart` (2: nút Back sau khi lưu).

**Thử thủ công:** máy ảo Medium Phone API 37 (Android 17), bản debug và **APK release**, Supabase chung, qua mobile-mcp.

| Bước | Kết quả |
|---|---|
| Người học mở tab Tài khoản | Không có mục "Quản trị nội dung"; vai trò "Người học" |
| Admin mở khu quản trị | "Bộ từ vựng – 3 bộ từ", "Bài ngữ pháp – 3 bài" (dữ liệu thật) |
| Tìm "break" / "hẹn" trong Daily Life | Lọc còn "breakfast" / "appointment (cuộc hẹn)"; có nút xóa tìm kiếm |
| Bấm "Thêm từ" khi form trống | Báo "Nhập từ tiếng Anh", "Nhập nghĩa tiếng Việt", không lưu |
| Thêm từ "zz-demo" | "Đã thêm "zz-demo". Người học thấy ngay."; Daily Life 21 từ |
| Sửa nghĩa và loại từ | Form nạp đúng dữ liệu cũ; "Đã lưu"; danh sách cập nhật |
| Thêm câu trắc nghiệm chưa chọn đáp án đúng | "Lỗi: Cần ít nhất một đáp án đúng" |
| Thêm câu trắc nghiệm đủ dữ liệu | Câu 9 hiện cuối danh sách; mở lại thấy đúng phương án và giải thích |
| Người học mở tab Từ vựng / Ngữ pháp | Daily Life **21 từ** kèm nút "Học bộ này"; Present Simple "Đã làm 8/9 câu"; làm câu 9 chấm đúng |
| Hộp thoại xóa câu hỏi, bấm Hủy | Câu vẫn còn |
| Xóa câu 9 và từ "zz-demo" | "Đã xóa"; bài về 8 câu, Daily Life về 20 từ (DB chung đã sạch dữ liệu thử) |
| Admin thêm bài đọc thử (bản gộp có Phase 8.2) | Form đếm "2 đoạn · 30 từ"; "Đã thêm bài", bài đứng cuối danh sách |
| Mở tab Từ vựng → Bài đọc | Bài mới hiện ngay, "30 từ", đúng 2 đoạn; chạm từ mở bảng tra từ của Phase 8.2 bình thường |
| Xóa bài đọc thử | Hộp thoại nói rõ thẻ người học vẫn giữ; "Đã xóa bài", còn 4 bài gốc |
| Debug Console | Không có lỗi |

**Vòng học lõi:** ôn thẻ và làm bài ngữ pháp cả 3 dạng chạy bình thường bằng tài khoản người học trong cùng phiên thử. **APK release:** cài và mở được, vào khu quản trị tải đúng danh sách bộ từ.

| Màn hình | Đang tải | Trống | Lỗi mạng | Nhập sai | Màn 360 px |
|---|---|---|---|---|---|
| Danh sách bộ từ / bài | Vòng xoay (AsyncView) | "Chưa có bộ từ nào..." | "Không tải được..." + Thử lại (AsyncView, chưa ngắt mạng thật) | Không áp dụng | Widget test qua |
| Danh sách từ | Như trên | "Bộ này chưa có từ nào" / "Không có từ nào khớp" | Như trên | Không áp dụng | Widget test qua |
| Form bộ từ / từ / bài | Nút có vòng xoay khi lưu | Không áp dụng | "Không kết nối được..." dưới form | Báo lỗi từng ô (đã thử trên máy) | Widget test qua (form từ) |
| Form câu hỏi | Như trên | Không áp dụng | Như trên | Báo lỗi theo dạng bài (đã thử trên máy) | Widget test qua |
| Xóa | Không áp dụng | Không áp dụng | SnackBar "Chưa xóa được: ..." | Không áp dụng | Hộp thoại xuống dòng |
| Danh sách / form bài đọc | Vòng xoay (AsyncView) | "Chưa có bài đọc nào" | Như danh sách khác | Báo lỗi từng ô (widget test, đã thử ô trống trên máy) | Widget test qua |

## 8. Khó khăn và cách xử lý
| Vấn đề | Nguyên nhân | Cách xử lý | Bài học |
|---|---|---|---|
| Trên máy ảo, bấm mũi tên Back không quay lại khi ô tìm kiếm đang chọn | Thanh công cụ của bàn phím Gboard trên máy ảo nằm đè đúng chỗ nút Back, cú chạm trúng bàn phím chứ không trúng app | Không phải lỗi app; viết thêm 2 test điều hướng với router thật để chắc chắn | Chụp màn hình trước khi kết luận là lỗi |
| PostgREST không báo lỗi khi RLS chặn update/delete | RLS lọc dòng, kết quả là 0 dòng | `.select('id').single()` để 0 dòng thành lỗi `PGRST116`, hiện câu dễ hiểu | Kiểm tra số dòng bị ảnh hưởng |
| Ô `payload` dễ nhập sai dạng | Mỗi dạng câu cần khóa khác nhau | Form đổi theo dạng bài, hàm `ExerciseDraft.validate()` | Kiểm tra dữ liệu ở app, ràng buộc cuối ở DB (`check` trên `accepted`) |
| Bảng chức năng trùng số 29–31 với Phase 8.2/8.3 khi gộp | Hai nhánh cùng đánh số tiếp theo dòng 28 | Đánh lại số Phase 8.5 thành 34–37 | Đánh số khi merge, không lúc viết nhánh |
| Không chứng minh được RLS bằng cách gọi API với token người học | Cách lấy token từ bộ nhớ app debug bị công cụ chặn | Viết `admin_check.sql` để chạy trong SQL Editor | Có phương án kiểm tra không cần lấy token |

## 9. Đối chiếu tiêu chí hoàn thành
| Tiêu chí | Kết quả | Minh chứng |
|---|---|---|
| Admin thêm từ mới, người học vào bộ từ thấy ngay | **Đạt** (máy ảo, Supabase thật) | Ảnh 05; 20 → 21 từ; bài đọc mới cũng hiện ngay |
| Sửa và xóa chạy | **Đạt** | Mục 7; ảnh 07, 08 |
| Người học không vào được khu admin | **Đạt** | Thử trên máy ảo; widget test router |
| Người học không sửa được qua API | **Chưa kiểm chứng trên DB thật** | `admin_check.sql` đã viết, chưa chạy; RLS từ Phase 2 |
| Chạy trên điện thoại thật | **Chưa đạt** | Chưa thử |

## 10. Minh chứng cần có
Thư mục `docs/screenshots/phase-08-5/`, chụp bằng `adb exec-out screencap -p > file.png` trong **Git Bash**.

| Tên file | Nội dung | Dùng cho | Trạng thái |
|---|---|---|---|
| `01-tai-khoan-admin.png` | Tab Tài khoản của admin: vai trò Quản trị viên, mục "Quản trị nội dung" | 2.2 | **Đã chụp** |
| `02-quan-tri-noi-dung.png` | Màn quản trị: Bộ từ vựng, Bài ngữ pháp | 2.2 | **Đã chụp** |
| `03-danh-sach-bo-tu.png` | Danh sách bộ từ chung | 2.2 | **Đã chụp** |
| `04-tim-kiem-tu.png` | Tìm "zz" trong Daily Life | 2.2 | **Đã chụp** |
| `05-nguoi-hoc-thay-tu-moi.png` | Người học: Daily Life 21 từ, nút "Học bộ này" | 2.2, tiêu chí | **Đã chụp** |
| `06-danh-sach-cau-hoi.png` | Danh sách 9 câu hỏi, có câu admin thêm | 2.2 | **Đã chụp** |
| `07-form-cau-trac-nghiem.png` | Form sửa câu trắc nghiệm | 2.2 | **Đã chụp** |
| `08-hop-thoai-xoa.png` | Hộp thoại xóa có cảnh báo mất tiến độ | 2.2 | **Đã chụp** |
| `09-form-bai-doc.png` | Form thêm bài đọc, đếm "2 đoạn · 30 từ" | 2.2 | **Đã chụp** |
| `10-danh-sach-bai-doc.png` | Danh sách bài đọc trong khu quản trị | 2.2 | **Đã chụp** |
| `11-form-them-tu-bao-loi.png` | Form thêm từ báo lỗi ô trống | 2.2 | Bạn cần chụp |
| `12-form-cau-sap-xep.png` | Form câu sắp xếp với các mảnh từ đã trộn | 2.2 | Bạn cần chụp |
| (không phải ảnh) | Kết quả `supabase/tests/admin_check.sql` trong SQL Editor: "ALL CHECKS PASSED" | Tiêu chí RLS | **Bạn cần chạy và chụp** |

## 11. Dòng cho bảng chức năng 2.1b
| STT | Module | Chức năng | Trạng thái |
|---|---|---|---|
| 34 | Quản trị | Thêm, sửa, xóa bộ từ và từ vựng chung; tìm từ theo từ hoặc nghĩa | Chưa hoàn thiện |
| 35 | Quản trị | Thêm, sửa, xóa bài ngữ pháp và câu hỏi (điền từ, sắp xếp câu, trắc nghiệm) | Chưa hoàn thiện |
| 36 | Quản trị | Thêm, sửa, xóa bài đọc | Chưa hoàn thiện |
| 37 | Quản trị | Chỉ admin vào được và sửa được nội dung chung (router + RLS) | Chưa hoàn thiện |

"Chưa hoàn thiện" theo quy ước của nhóm: đã chạy đúng trên máy ảo với Supabase thật; chưa thử điện thoại thật, chưa chạy kiểm tra RLS bằng tài khoản người học trên DB thật.

## 12. Nháp mục 2.2
**Chức năng:** Vào khu quản trị → [ảnh: `01-tai-khoan-admin.png`, `02-quan-tri-noi-dung.png`] → **Mô tả:** tài khoản có vai trò admin thấy mục "Quản trị nội dung" ở tab Tài khoản; chạm vào để chọn quản lý Bộ từ vựng hoặc Bài ngữ pháp. Người học không thấy mục này, và nếu cố mở đường dẫn quản trị thì app đưa về tab Hôm nay. Quyền thật nằm ở máy chủ: kể cả gọi thẳng API, tài khoản không phải admin cũng không sửa được nội dung chung.

**Chức năng:** Quản lý bộ từ và từ vựng → [ảnh: `03-danh-sach-bo-tu.png`, `04-tim-kiem-tu.png`, `05-nguoi-hoc-thay-tu-moi.png`] → **Mô tả:** admin xem danh sách bộ từ kèm số từ, thêm/sửa/xóa bộ qua nút ba chấm, chạm vào bộ để xem các từ. Ô tìm kiếm lọc theo từ tiếng Anh hoặc nghĩa tiếng Việt. Form thêm/sửa từ bắt buộc có từ và nghĩa, kèm loại từ, phiên âm, định nghĩa và câu ví dụ; bỏ trống ô bắt buộc thì báo lỗi ngay dưới ô. Lưu xong, người học mở tab Từ vựng thấy ngay từ mới (ví dụ Daily Life từ 20 thành 21 từ). Mất mạng thì form báo "Không kết nối được" và giữ nguyên dữ liệu đã nhập.

**Chức năng:** Quản lý bài và câu hỏi ngữ pháp → [ảnh: `06-danh-sach-cau-hoi.png`, `07-form-cau-trac-nghiem.png`] → **Mô tả:** admin chọn bài để xem câu hỏi kèm dạng và đáp án. Form câu hỏi đổi theo dạng: điền từ (đề phải có chỗ trống `___`, mỗi dòng một đáp án chấp nhận), trắc nghiệm (nhập phương án, chạm chọn đúng một đáp án), sắp xếp câu (gõ câu đúng, app tự tách và trộn mảnh từ). Nhập thiếu thì báo lỗi cụ thể, ví dụ "Cần ít nhất một đáp án đúng". Câu mới tự đứng cuối bài; người học làm bài thấy và được chấm câu mới ngay.

**Chức năng:** Quản lý bài đọc → [ảnh: `10-danh-sach-bai-doc.png`, `09-form-bai-doc.png`] → **Mô tả:** admin xem danh sách bài đọc kèm trình độ, số đoạn và nguồn. Form thêm/sửa bắt buộc có tên bài, nguồn và nội dung; các đoạn cách nhau bằng một dòng trống, và ô nội dung hiện ngay số đoạn, số từ đúng như màn đọc bài sẽ chia. Lưu xong, người học mở Bài đọc thấy bài mới và chạm từ được ngay. Xóa bài không làm mất các thẻ người học đã thêm từ bài đó.

**Chức năng:** Xóa nội dung có xác nhận → [ảnh: `08-hop-thoai-xoa.png`] → **Mô tả:** bấm biểu tượng thùng rác, app hỏi lại và ghi rõ: xóa từ hoặc câu hỏi thì tiến độ ôn và kết quả làm bài của mọi người học với mục đó cũng mất, không khôi phục được. Bấm Hủy thì không có gì thay đổi; bấm Xóa thì mục biến mất khỏi danh sách và hiện "Đã xóa ...". Không có quyền hoặc mất mạng thì báo "Chưa xóa được" kèm lý do.

## 13. Hạn chế và việc còn nợ
- Chưa chạy `admin_check.sql` trên DB chung (phép thử RLS bằng tài khoản người học).
- Chưa thử điện thoại thật; chưa ngắt mạng thật khi lưu/xóa.
- Không có quản lý người dùng (ngoài phạm vi).
- Người học ở máy khác chỉ thấy thay đổi khi mở lại màn hoặc kéo để tải lại (không realtime).
- Dòng báo lỗi đỏ dưới ô còn hiện cho tới lần bấm lưu tiếp theo (giống form "Thẻ của tôi").
- Không có thao tác kéo để đổi thứ tự; đổi bằng ô "Thứ tự".
- Test điều hướng `admin_navigation_test.dart` chỉ nằm ở nhánh gộp vì dùng provider của cả Phase 8.4; khi merge cả hai phase vào `main` thì mang theo.

## 14. Bàn giao cho phase sau
- Route bài đọc: `/admin/readings`, `/admin/readings/new` (extra `AdminReading` để sửa hoặc số thứ tự).
- Route: `/admin`, `/admin/decks`, `/admin/decks/new` (extra `AdminDeck` để sửa), `/admin/decks/:deckId`, `/admin/decks/:deckId/edit` (extra `AdminWord`), `/admin/grammar`, `/admin/grammar/new`, `/admin/grammar/:lessonId`, `/admin/grammar/:lessonId/edit` (extra `AdminExercise` hoặc số thứ tự).
- Repository: `AdminRepository` (`lib/features/admin/data/admin_repository.dart`); provider: `adminDecksProvider`, `adminWordsProvider`, `adminLessonsProvider`, `adminExercisesProvider`, `refreshAfterContentChange()`.
- Form: mixin `AdminFormState`, `deleteWithConfirm()` trong `admin_common.dart`; dạng câu hỏi mới thêm vào `exerciseTypeLabels` và `ExerciseDraft`.
- Thêm loại nội dung mới (vd bài đọc): một repository method + một màn danh sách + một form theo mẫu trên, RLS dùng `is_admin()`.

## 15. Chuẩn bị vấn đáp
1. **Ẩn nút quản trị với người học có đủ an toàn không?** Không, đó chỉ là giao diện. Quyền thật là RLS: chính sách ghi của `decks`, `words`, `grammar_*` chỉ cho `is_admin()`; người học gọi thẳng API thì máy chủ từ chối hoặc không sửa dòng nào.
2. **`is_admin()` lấy vai trò ở đâu, người học tự đổi được không?** Từ cột `profiles.role`. Người dùng chỉ được cập nhật `display_name`, `timezone`, `reminder_time`, không có quyền sửa `role`.
3. **Xóa một từ thì tiến độ của người học ra sao?** Thẻ ôn và lịch sử ôn của từ đó bị xóa theo khóa ngoại `on delete cascade`; vì vậy hộp thoại xóa phải cảnh báo rõ.
4. **Làm sao app biết lệnh sửa bị RLS chặn?** RLS lọc dòng nên máy chủ trả 0 dòng, không lỗi. App gọi `.select().single()` để 0 dòng thành lỗi rồi báo "không có quyền hoặc không tìm thấy".
5. **Payload câu hỏi được kiểm tra ở đâu?** Ở app bằng hàm thuần `ExerciseDraft.validate()` (có unit test) và ở DB bằng ràng buộc `check` (phải có mảng `accepted`, `type` thuộc 3 dạng).
