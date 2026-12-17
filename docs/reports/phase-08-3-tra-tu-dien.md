# Báo cáo Phase 8.3: Tra từ điển (Free Dictionary API)

## 1. Tóm tắt
Người dùng có thể tra từ tiếng Anh ngay từ ô tìm kiếm ở tab Từ vựng hoặc khi chạm từ trong bài đọc (Phase 8.2), thông qua bảng trượt dùng chung `WordSheet`. App gọi Free Dictionary API bằng `dio` (timeout 8 giây) để hiển thị phiên âm, tối đa 3 nghĩa tiếng Anh kèm loại từ, phát âm bằng audio thật (`just_audio`, lỗi hoặc thiếu audio thì tự chuyển sang `flutter_tts`), cho người dùng tự nhập nghĩa tiếng Việt và lưu đủ các cột vào bảng `words`; khi 404 hoặc mất mạng có nút mở Cambridge Dictionary bằng `url_launcher`. **Đã chạy trọn luồng trên máy ảo Android 17 bằng APK release nối tới Supabase thật và Free Dictionary API thật** (tra `curious`, `shower`, 404 `xyznotaword`, mở Chrome tới `dictionary.cambridge.org`, thêm vào flashcard và vào lượt ôn). **Chưa thử trên điện thoại thật.**

## 2. Thông tin chung
| Mục | Nội dung |
|---|---|
| Phase | Phase 8.3: Tra từ điển (Free Dictionary API) |
| Bắt đầu – kết thúc | 17/12/2026 (code, test tự động, build APK và báo cáo); còn bước thử trên máy thật |
| Người thực hiện | **(cần bổ sung họ tên, MSSV)**. Code và báo cáo có trợ giúp của trợ lý AI |
| Nhánh | Đề xuất: `feature/dictionary` (tách từ `main` sau khi merge Phase 8.2) |
| Pull request | **Chưa mở** (thư mục làm việc không có `.git`, nên chưa tạo commit) |

**Commit đề xuất khi đưa vào repo Git của nhóm:**
- `chore: add dio, just_audio, url_launcher and https query in AndroidManifest` (`pubspec.yaml`, `pubspec.lock`, `android/app/src/main/AndroidManifest.xml`)
- `feat: add Free Dictionary API repository, parser, audio player and parse tests` (`lib/features/dictionary/...`, `test/fixtures/dictionary_*.json`, `test/features/dictionary_parse_test.dart`)
- `feat: integrate dictionary lookup into WordSheet and Vocabulary search bar` (`lib/features/flashcard/presentation/word_sheet.dart`, `lib/features/vocabulary/presentation/vocabulary_screen.dart`, `test/features/dictionary_ui_test.dart`, cập nhật `word_sheet_test.dart`, `reading_screens_test.dart`, `layout_test.dart`)
- `docs: bao cao phase-08-3` (`docs/reports/phase-08-3-tra-tu-dien.md`, `docs/bang-chuc-nang.md`, `README.md`)

## 3. Việc đã làm
| Việc | Trạng thái | File chính | Ghi chú |
|---|---|---|---|
| Cài `dio`, `just_audio`, `url_launcher` + khai báo `queries` trong `AndroidManifest.xml` | Xong | `pubspec.yaml`, `android/app/src/main/AndroidManifest.xml` | Đã khai báo `<action android:name="android.intent.action.VIEW"/>` với `scheme="https"` |
| `DictionaryRepository` (timeout 8 giây) & model parse JSON | Xong | `lib/features/dictionary/data/dictionary_repository.dart`, `domain/dictionary_entry.dart`, `providers/dictionary_providers.dart` | Xử lý 404, lỗi mạng/timeout, thiếu trường, URL bắt đầu bằng `//`, ưu tiên audio `-us`, giới hạn 3 nghĩa |
| Gắn kết quả vào `WordSheet` của 8.2 + phát âm `just_audio` / fallback `flutter_tts` | Xong | `lib/features/flashcard/presentation/word_sheet.dart`, `lib/features/dictionary/data/word_audio_player.dart` | Lưu đủ `phonetic`, `part_of_speech`, `definition_en`, `example_en`, `audio_url`, `source = 'Free Dictionary API'` |
| Ô tra từ ở tab Từ vựng mở cùng `WordSheet` | Xong | `lib/features/vocabulary/presentation/vocabulary_screen.dart` | Chuẩn hóa từ qua `normalizeTerm`, báo lỗi nếu nhập trống/số thuần |
| Nút mở trang tra từ bên ngoài khi 404 / lỗi mạng | Xong | `word_sheet.dart`, `word_audio_player.dart`, `dictionary_entry.dart` | Mở Cambridge Dictionary bằng `url_launcher` (`LaunchMode.externalApplication`) |
| Unit test parse JSON mẫu (fixtures) & widget test UI | Xong | `test/fixtures/dictionary_habit.json`, `dictionary_partial.json`, `test/features/dictionary_parse_test.dart`, `dictionary_ui_test.dart` | 10 test mới + cập nhật `layout_test.dart` |
| Chạy thử thật trên máy ảo / điện thoại Android thật | Một phần | `docs/screenshots/phase-08-3/` | Đã chạy trọn luồng trên máy ảo Android 17 (APK release + Supabase thật + Free Dictionary API thật); còn thử trên điện thoại thật |

## 4. Quyết định kỹ thuật
| Quyết định | Lý do | Phương án đã cân nhắc nhưng không chọn |
|---|---|---|
| Trang tra ngoài là Cambridge Dictionary (`https://dictionary.cambridge.org/dictionary/english/<slug>`) | Chuẩn cho người học tiếng Anh, trình bày rõ phiên âm, ví dụ và mức độ CEFR | Oxford Learner's; Google Translate (tránh hiểu nhầm thành từ điển Anh–Việt tự động ngoài phạm vi) |
| Hiển thị tối đa 3 nghĩa đầu tiên trong `WordSheet`, lưu nghĩa đầu tiên vào `definition_en` và loại từ vào `part_of_speech` | Giữ bảng trượt gọn trên màn hình nhỏ 360 px, tránh phải cuộn quá dài | Hiện toàn bộ hàng chục nghĩa API trả về; hoặc thêm bước chọn nghĩa làm thao tác thêm thẻ chậm hơn |
| Ưu tiên `example_en` là câu từ bài đọc (nếu có), ngược lại lấy ví dụ từ API | Khi học từ bài đọc, câu gốc giúp nhớ đúng ngữ cảnh đã gặp | Luôn ghi đè bằng ví dụ của API |
| API 404 hoặc lỗi mạng vẫn cho nhập nghĩa tiếng Việt để thêm thẻ (kèm nút "Tra trên Cambridge") | Free Dictionary API là dịch vụ cộng đồng, có thể thiếu từ ghép/từ mới hoặc chậm; không nên làm kẹt luồng học | Chặn không cho thêm thẻ khi API lỗi |
| `source` ghi `'Free Dictionary API'` khi có dữ liệu từ API, ngược lại giữ `'reading'` (từ bài đọc) hoặc `'user'` (từ ô tra) | Phản ánh trung thực nguồn dữ liệu của từng thẻ trong CSDL | Luôn ghi cứng `'Free Dictionary API'` kể cả khi API báo 404 |
| Tách `WordAudioPlayer` và `externalLookupLauncherProvider` thành Riverpod provider | Widget test thay bằng bản giả dễ dàng mà không chạm plugin nền tảng hay mở trình duyệt thật | Gọi trực tiếp `AudioPlayer()` và `launchUrl()` trong widget |

## 5. Thay đổi cơ sở dữ liệu
Không. Toàn bộ các cột `phonetic`, `part_of_speech`, `definition_en`, `example_en`, `audio_url`, `source` đã có sẵn trong bảng `public.words` từ Phase 2.

## 6. Thư viện và công nghệ mới dùng
| Thành phần | Gói (phiên bản) | Mục đích |
|---|---|---|
| HTTP (từ điển) | `dio` (`^5.11.1`) | Gọi Free Dictionary API có giới hạn thời gian chờ 8 giây |
| Phát âm từ URL | `just_audio` (`^0.10.6`) | Phát file audio phát âm từ Free Dictionary API |
| Mở liên kết ngoài | `url_launcher` (`^6.3.3`) | Mở trang Cambridge Dictionary trên trình duyệt khi API không tìm thấy hoặc lỗi mạng |

Kích thước APK release tăng từ 55,4 MB (Phase 8.1) lên **57,2 MB** (+1,8 MB).

## 7. Kiểm thử
### Kiểm thử tự động
| Lệnh | Kết quả |
|---|---|
| `flutter analyze` | `No issues found!` |
| `flutter test` | **222/222 qua** (166 test lõi & 8.1 + 46 test 8.2 + 10 test 8.3: 4 `dictionary_parse_test.dart`, 6 `dictionary_ui_test.dart`) |
| `flutter build apk --release --dart-define-from-file=env.json` | Built `build/app/outputs/flutter-apk/app-release.apk` (57.2 MB; chạy với `-Dorg.gradle.project.kotlin.incremental=false` trên Windows; ký khóa debug do chưa có `android/key.properties`) |

### Thử thủ công trên thiết bị
- **Máy ảo Android 17 (`Medium_Phone_API_37.0`, APK release, Supabase thật của nhóm, tài khoản `learner@example.com`):**
  - Tra từ `curious` ở ô tra tab Từ vựng: hiện đúng phiên âm `/ˈkjɔː-/`, 3 nghĩa tiếng Anh `(adjective)`, câu ví dụ, bấm nút loa phát âm, nhập nghĩa tiếng Việt và lưu thành công; thẻ xuất hiện trong "Thẻ của tôi" và màn Ôn tập với đủ phiên âm và loại từ.
  - Tra từ `shower` từ bài đọc: hiện phiên âm `/ˈʃaʊ.ə(ɹ)/`, 3 nghĩa tiếng Anh, ưu tiên giữ câu ví dụ từ bài đọc, lưu thành công.
  - Tra lại từ đã thêm (`curious`): báo "Đã có trong flashcard", chặn thêm trùng.
  - Tra từ không tồn tại `xyznotaword`: hiện *"Không tìm thấy trong từ điển."* và nút **Tra trên Cambridge**; bấm vào mở đúng Chrome tới `dictionary.cambridge.org`.
- **Điện thoại Android thật:** **chưa kiểm chứng**.
- **Chạy lại vòng học lõi trên APK release:** đăng nhập, 5 tab, Thẻ của tôi, Ôn tập đều chạy ổn trên máy ảo; toàn bộ **166/166 test tự động của phần lõi** vẫn qua 100%, không có hồi quy.

### Bảng kiểm trạng thái từng màn hình / thành phần mới
| Thành phần | Đang tải | Trống / 404 | Lỗi mạng | Nhập sai | Màn nhỏ (360 px, chữ 1.3× & 2.0×) |
|---|---|---|---|---|---|
| Ô tra từ (tab Từ vựng) | Không áp dụng | Báo "Nhập một từ tiếng Anh để tra" | Không áp dụng | Số thuần (`2026`), dấu câu → báo lỗi (widget test) | Đạt (`layout_test.dart` trên `VocabularyScreen`) |
| `WordSheet` (phần từ điển) | Vòng xoay nhỏ + "Đang tra từ điển..." | "Không tìm thấy trong từ điển." + nút "Tra trên Cambridge" (widget test) | "Không tra được từ điển..." + "Thử lại" + "Tra trên Cambridge" (widget test) | Trống nghĩa tiếng Việt → báo lỗi (widget test) | Đạt (`layout_test.dart` có dữ liệu phiên âm & nghĩa dài) |

## 8. Khó khăn và cách xử lý
| Vấn đề | Nguyên nhân | Cách xử lý | Bài học |
|---|---|---|---|
| `flutter build apk --release` lỗi `Could not close incremental caches` trên 4 plugin (`audio_session`, `flutter_tts`, `url_launcher_android`, `shared_preferences_android`) | Lỗi khóa file incremental cache của Kotlin Gradle Plugin trên Windows khi thêm plugin Kotlin mới (`just_audio` kéo theo `audio_session`) | Xóa `build/*/kotlin` và build lại với `$env:GRADLE_OPTS='-Dorg.gradle.project.kotlin.incremental=false'` (đúng hướng dẫn trong `README.md`); build thành công 57.2 MB | Khi thêm plugin Android mới trên Windows, luôn xóa cache Kotlin cũ và tắt incremental build nếu gặp lỗi khóa file |
| `flutter analyze` cảnh báo `unintended_html_in_doc_comment` với `<word>` trong comment | Dấu `<...>` không bọc backticks bị Dart doc parser hiểu nhầm là thẻ HTML | Bọc URL chứa `<word>` bằng dấu `` `...` `` | Luôn bọc placeholder `<...>` trong doc comment bằng backticks |
| Các test cũ của `WordSheet` và `ReadingScreen` có thể gọi mạng thật nếu không override `dictionaryLookupProvider` | `WordSheet` sau 8.3 tự động watch `dictionaryLookupProvider` ngay khi mở | Override `dictionaryLookupProvider` trong `word_sheet_test.dart`, `reading_screens_test.dart` và `layout_test.dart` | Widget dùng chung khi gắn thêm provider gọi mạng cần cập nhật override ở mọi test gọi tới widget đó |

## 9. Đối chiếu tiêu chí hoàn thành
| Tiêu chí | Kết quả | Minh chứng |
|---|---|---|
| Tra một từ, thấy phiên âm, nghĩa, nghe được audio, thêm vào flashcard với đủ cột | **Đạt trên máy ảo** (chưa thử máy thật) | Ảnh `01`, `02`, `06` trên máy ảo Android 17 + Supabase thật; `dictionary_ui_test.dart` |
| Từ không tồn tại và mất mạng đều có thông báo và nút tra ngoài; test parse qua | **Đạt trên máy ảo (404 & mở Cambridge) & test tự động** | Ảnh `03`, `05`; `dictionary_parse_test.dart` (4/4 qua với 2 fixture JSON), `dictionary_ui_test.dart` |

## 10. Minh chứng cần có
Thư mục `docs/screenshots/phase-08-3/`. **Đã chụp 5 ảnh trên máy ảo Android 17** (APK release, Supabase thật):

| Tên file | Màn hình hoặc thao tác cần chụp | Dùng cho mục nào của báo cáo đồ án | Trạng thái |
|---|---|---|---|
| `01-o-tra-tu-tu-vung.png` | Tab Từ vựng có ô "Tra từ điển tiếng Anh" | 2.2 Tra từ điển | **Đã chụp (máy ảo)** |
| `02-ket-qua-tra-tu.png` | `WordSheet` hiện phiên âm `/ˈkjɔː-/`, 3 nghĩa tiếng Anh, ví dụ, nút loa cho từ `curious` | 2.2 Tra từ điển | **Đã chụp (máy ảo)** |
| `03-khong-tim-thay-404.png` | Tra `xyznotaword` → hiện "Không tìm thấy trong từ điển." và nút "Tra trên Cambridge" | 2.2 Tra từ điển | **Đã chụp (máy ảo)** |
| `04-loi-mang-tra-ngoai.png` | Tắt mạng rồi tra từ → hiện thông báo lỗi mạng, nút "Thử lại" và "Tra trên Cambridge" | 2.2 Tra từ điển | Bạn tự chụp trên máy thật |
| `05-mo-cambridge.png` | Chrome mở trang `dictionary.cambridge.org` sau khi bấm nút tra ngoài | 2.2 Tra từ điển | **Đã chụp (máy ảo)** |
| `06-the-da-luu-supabase.png` | Màn "Thẻ của tôi" hiển thị `curious (adjective)` đã lưu từ từ điển | 2.2 / Minh chứng CSDL | **Đã chụp (máy ảo)** |

## 11. Dòng cho bảng chức năng 2.1b
Đã cập nhật vào `docs/bang-chuc-nang.md`:

| STT | Module | Chức năng | Trạng thái |
|---|---|---|---|
| 31 | Từ điển | Tra từ điển Anh–Anh (Free Dictionary API) từ ô tra ở tab Từ vựng và bài đọc: hiện phiên âm, nghĩa tiếng Anh, nghe audio (hoặc TTS), lưu đủ cột vào flashcard; 404/lỗi mạng có nút tra trên Cambridge | Chưa hoàn thiện |

## 12. Nháp mục 2.2
- **Chức năng:** Tra từ điển Anh–Anh và thêm vào flashcard → [ảnh: `01-o-tra-tu-tu-vung.png`, `02-ket-qua-tra-tu.png`, `03-khong-tim-thay-404.png`, `04-loi-mang-tra-ngoai.png`, `05-mo-cambridge.png`] → **Mô tả:** Tại tab Từ vựng, người dùng nhập một từ tiếng Anh vào ô "Tra từ điển tiếng Anh" rồi bấm nút mũi tên hoặc phím Tìm trên bàn phím (hoặc chạm trực tiếp vào một từ trong bài đọc). App chuẩn hóa từ và mở bảng trượt `WordSheet`, tự động gọi Free Dictionary API (chờ tối đa 8 giây) để hiển thị phiên âm và tối đa 3 nghĩa tiếng Anh kèm loại từ. Khi bấm nút loa, app phát tệp âm thanh thật từ API bằng `just_audio`; nếu từ không có tệp âm thanh hoặc phát lỗi, app tự động chuyển sang đọc bằng `flutter_tts`. Người dùng nhập nghĩa tiếng Việt rồi bấm "Thêm vào flashcard", app lưu đầy đủ các trường (`term`, `meaning_vi`, `part_of_speech`, `phonetic`, `definition_en`, `example_en`, `audio_url`, `source = 'Free Dictionary API'`) vào bảng `words` và đưa thẻ vào lượt ôn. Nếu nhập từ không hợp lệ (trống hoặc chỉ có số), ô tìm kiếm báo lỗi tại chỗ. Nếu từ không tồn tại (404) hoặc mất mạng, bảng trượt hiện thông báo rõ ràng kèm nút "Tra trên Cambridge" để mở trình duyệt ngoài và vẫn cho phép người dùng tự nhập nghĩa tiếng Việt để lưu thẻ.

## 13. Hạn chế và việc còn nợ
- Chưa kiểm chứng thực tế trên máy ảo và điện thoại Android thật với `env.json` thật (đặc biệt là nghe audio `just_audio` thực tế và mở trình duyệt bằng `url_launcher` trên Android 11+).
- Free Dictionary API là dịch vụ cộng đồng miễn phí, không có cam kết tốc độ hay độ ổn định; khi quay video demo nên thử trước vài từ quen thuộc (`habit`, `schedule`, `deadline`, `luggage`).
- Màn hình Ôn thẻ (`ReviewScreen`) hiện hiển thị `term`, `partOfSpeech`, `phonetic`, `meaningVi`, `exampleEn` và phát âm bằng `flutter_tts`; chưa phát `audio_url` hay hiện `definition_en` trong màn hình ôn (giữ nguyên phần lõi theo quy ước Phase 7).

## 14. Bàn giao cho phase sau
- **Domain & Parser:** `DictionaryEntry`, `DictionaryMeaning`, `parseDictionaryResponse`, `cambridgeDictionaryUri` trong `lib/features/dictionary/domain/dictionary_entry.dart`.
- **Repository & Providers:**
  - `DictionaryRepository`, `DictionaryLookupResult`, `freeDictionarySource`, `dictionaryRepositoryProvider` trong `lib/features/dictionary/data/dictionary_repository.dart`.
  - `dictionaryLookupProvider` trong `lib/features/dictionary/providers/dictionary_providers.dart`.
  - `WordAudioPlayer`, `wordAudioPlayerProvider`, `externalLookupLauncherProvider` trong `lib/features/dictionary/data/word_audio_player.dart`.
- **Các bước cần chạy trước khi chốt Phase 8.2 + 8.3 hoặc mở Phase 8.4:**
  1. Tạo `env.json` với `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY` thật của dự án nhóm.
  2. Đẩy `supabase/migrations/20261217000001_reading_passages.sql` lên Supabase chung và chạy `supabase/tests/reading_check.sql`.
  3. Build `flutter build apk --release --dart-define-from-file=env.json` (nhớ đặt `$env:GRADLE_OPTS='-Dorg.gradle.project.kotlin.incremental=false'` nếu build trên Windows).
  4. Chạy thử trọn luồng 8.2, 8.3 và vòng học lõi trên máy ảo + điện thoại thật, chụp đủ ảnh vào `docs/screenshots/phase-08-2/` và `docs/screenshots/phase-08-3/`, rồi cập nhật trạng thái trong `docs/bang-chuc-nang.md`.

## 15. Chuẩn bị vấn đáp
1. **Vì sao phải dùng thêm `dio` cho từ điển trong khi app đã có `http` / `supabase_flutter`?** Theo bộ công nghệ đã chốt của đồ án, `dio` dùng cho API bên ngoài (Free Dictionary API) vì cấu hình timeout (8 giây), `validateStatus` (chấp nhận cả 200 và 404 mà không văng ngoại lệ) và quản lý đóng client rất gọn, tách biệt hẳn với client kết nối Supabase.
2. **Nếu Free Dictionary API trả về nhiều mục `phonetics` hoặc thiếu `audio` thì app xử lý thế nào?** Hàm `parseDictionaryResponse` duyệt qua mảng `phonetics` để tìm phiên âm hợp lệ đầu tiên, chuẩn hóa URL bắt đầu bằng `//` thành `https://`, ưu tiên file có `-us` (giọng Mỹ), và nếu vẫn không có audio (hoặc mạng lỗi lúc phát) thì `WordSheet` tự động rơi về `flutter_tts`.
3. **Vì sao phải khai báo `<queries>` trong `AndroidManifest.xml` cho `url_launcher`?** Từ Android 11 (API 30) trở lên, Android giới hạn khả năng kiểm tra các ứng dụng cài trên máy (Package Visibility). Nếu không khai báo `<intent>` `ACTION_VIEW` với `scheme="https"`, lệnh mở trình duyệt ngoài có thể thất bại trên các máy Android mới.
4. **Free Dictionary API bị chậm hoặc chết giữa lúc demo thì app có bị treo không?** Không. `DictionaryRepository` đặt giới hạn chờ tối đa 8 giây và app đã tắt cơ chế tự thử lại của Riverpod (`noAutoRetry`), nên quá 8 giây app hiện thông báo lỗi mạng kèm nút "Thử lại" và nút "Tra trên Cambridge", đồng thời người dùng vẫn tự nhập nghĩa tiếng Việt để lưu thẻ được.
5. **Làm sao kiểm thử phần parse JSON từ điển mà không phụ thuộc vào việc API có đang hoạt động hay không?** Nhóm lưu các mẫu JSON phản hồi thật của API (đầy đủ trường và thiếu trường) trong `test/fixtures/` và viết unit test đọc từ file cục bộ; các widget test thì override `dictionaryLookupProvider`, `wordAudioPlayerProvider` và `externalLookupLauncherProvider` bằng bản giả.
