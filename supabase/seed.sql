-- Shared content for every environment: 3 vocabulary decks (20 words each) and 3 grammar lessons (8 exercises each).
-- Fixed ids so demo_progress.sql can reference them.
-- Demo accounts and their fake progress are NOT here (they need passwords): see supabase/demo_progress.sql.

insert into public.decks (id, title, description, level, sort_order) values
  ('11111111-0000-0000-0000-000000000001', 'Daily Life', 'Từ vựng sinh hoạt hằng ngày', 'A2', 1),
  ('11111111-0000-0000-0000-000000000002', 'Travel', 'Từ vựng du lịch, sân bay, khách sạn', 'A2', 2),
  ('11111111-0000-0000-0000-000000000003', 'Work & Study', 'Từ vựng công việc và học tập', 'B1', 3);

insert into public.words (deck_id, term, part_of_speech, phonetic, meaning_vi, example_en, source)
select '11111111-0000-0000-0000-000000000001'::uuid, w.*, 'EWU team' from (values
  ('wake up', 'phrasal verb', '/weɪk ʌp/', 'thức dậy', 'I usually wake up at six o''clock.'),
  ('breakfast', 'noun', '/ˈbrekfəst/', 'bữa sáng', 'She never skips breakfast.'),
  ('commute', 'verb', '/kəˈmjuːt/', 'đi lại (đi làm, đi học) hằng ngày', 'He commutes to work by bus.'),
  ('grocery', 'noun', '/ˈɡroʊsəri/', 'hàng tạp hóa, thực phẩm', 'We buy groceries every weekend.'),
  ('laundry', 'noun', '/ˈlɔːndri/', 'việc giặt giũ; quần áo cần giặt', 'I do the laundry on Sundays.'),
  ('neighbor', 'noun', '/ˈneɪbər/', 'hàng xóm', 'Our neighbor has a friendly dog.'),
  ('chore', 'noun', '/tʃɔːr/', 'việc nhà', 'Washing dishes is my least favorite chore.'),
  ('appointment', 'noun', '/əˈpɔɪntmənt/', 'cuộc hẹn', 'I have a doctor''s appointment at 3 p.m.'),
  ('tidy', 'adjective', '/ˈtaɪdi/', 'gọn gàng, ngăn nắp', 'Please keep your room tidy.'),
  ('exhausted', 'adjective', '/ɪɡˈzɔːstɪd/', 'kiệt sức', 'I was exhausted after the long day.'),
  ('recipe', 'noun', '/ˈresəpi/', 'công thức nấu ăn', 'This recipe is easy to follow.'),
  ('bill', 'noun', '/bɪl/', 'hóa đơn', 'Can we pay the electricity bill online?'),
  ('habit', 'noun', '/ˈhæbɪt/', 'thói quen', 'Reading before bed is a good habit.'),
  ('schedule', 'noun', '/ˈskedʒuːl/', 'lịch trình', 'My schedule is very busy this week.'),
  ('relax', 'verb', '/rɪˈlæks/', 'thư giãn', 'I like to relax with music after work.'),
  ('borrow', 'verb', '/ˈbɑːroʊ/', 'mượn', 'Can I borrow your umbrella?'),
  ('recently', 'adverb', '/ˈriːsntli/', 'gần đây', 'I have recently started jogging.'),
  ('convenient', 'adjective', '/kənˈviːniənt/', 'thuận tiện', 'The supermarket near my house is very convenient.'),
  ('forget', 'verb', '/fərˈɡet/', 'quên', 'Don''t forget to lock the door.'),
  ('healthy', 'adjective', '/ˈhelθi/', 'khỏe mạnh, lành mạnh', 'Vegetables are part of a healthy diet.')
) as w(term, part_of_speech, phonetic, meaning_vi, example_en);

insert into public.words (deck_id, term, part_of_speech, phonetic, meaning_vi, example_en, source)
select '11111111-0000-0000-0000-000000000002'::uuid, w.*, 'EWU team' from (values
  ('passport', 'noun', '/ˈpæspɔːrt/', 'hộ chiếu', 'Don''t forget your passport at the airport.'),
  ('luggage', 'noun', '/ˈlʌɡɪdʒ/', 'hành lý', 'My luggage was too heavy.'),
  ('departure', 'noun', '/dɪˈpɑːrtʃər/', 'sự khởi hành', 'The departure time is 9:45.'),
  ('destination', 'noun', '/ˌdestɪˈneɪʃn/', 'điểm đến', 'Da Nang is a popular destination.'),
  ('reservation', 'noun', '/ˌrezərˈveɪʃn/', 'sự đặt chỗ trước', 'I made a reservation for two nights.'),
  ('itinerary', 'noun', '/aɪˈtɪnəreri/', 'lịch trình chuyến đi', 'Our itinerary includes three cities.'),
  ('sightseeing', 'noun', '/ˈsaɪtsiːɪŋ/', 'việc tham quan', 'We went sightseeing in Hue.'),
  ('souvenir', 'noun', '/ˌsuːvəˈnɪr/', 'quà lưu niệm', 'I bought a souvenir for my sister.'),
  ('delay', 'noun', '/dɪˈleɪ/', 'sự trì hoãn', 'There is a two-hour delay.'),
  ('board', 'verb', '/bɔːrd/', 'lên (tàu, xe, máy bay)', 'Passengers can board the plane now.'),
  ('currency', 'noun', '/ˈkɜːrənsi/', 'tiền tệ', 'What currency do they use in Japan?'),
  ('accommodation', 'noun', '/əˌkɑːməˈdeɪʃn/', 'chỗ ở', 'The price includes accommodation.'),
  ('abroad', 'adverb', '/əˈbrɔːd/', 'ở nước ngoài', 'She wants to study abroad.'),
  ('guide', 'noun', '/ɡaɪd/', 'hướng dẫn viên', 'Our guide spoke excellent English.'),
  ('landmark', 'noun', '/ˈlændmɑːrk/', 'địa danh nổi tiếng', 'The bridge is a famous landmark.'),
  ('check in', 'phrasal verb', '/tʃek ɪn/', 'làm thủ tục (nhận phòng, lên máy bay)', 'We checked in at the hotel at noon.'),
  ('explore', 'verb', '/ɪkˈsplɔːr/', 'khám phá', 'Let''s explore the old town.'),
  ('fare', 'noun', '/fer/', 'giá vé (xe, tàu)', 'The bus fare is ten thousand dong.'),
  ('round trip', 'noun', '/ˌraʊnd ˈtrɪp/', 'chuyến khứ hồi', 'A round trip ticket is cheaper.'),
  ('crowded', 'adjective', '/ˈkraʊdɪd/', 'đông đúc', 'The beach was crowded on Sunday.')
) as w(term, part_of_speech, phonetic, meaning_vi, example_en);

insert into public.words (deck_id, term, part_of_speech, phonetic, meaning_vi, example_en, source)
select '11111111-0000-0000-0000-000000000003'::uuid, w.*, 'EWU team' from (values
  ('deadline', 'noun', '/ˈdedlaɪn/', 'hạn chót', 'The deadline for the report is Friday.'),
  ('assignment', 'noun', '/əˈsaɪnmənt/', 'bài tập, nhiệm vụ được giao', 'I finished my English assignment.'),
  ('colleague', 'noun', '/ˈkɑːliːɡ/', 'đồng nghiệp', 'My colleagues are very helpful.'),
  ('meeting', 'noun', '/ˈmiːtɪŋ/', 'cuộc họp', 'The meeting starts at nine.'),
  ('presentation', 'noun', '/ˌpriːzenˈteɪʃn/', 'bài thuyết trình', 'She gave a great presentation.'),
  ('improve', 'verb', '/ɪmˈpruːv/', 'cải thiện', 'I want to improve my speaking skills.'),
  ('skill', 'noun', '/skɪl/', 'kỹ năng', 'Teamwork is an important skill.'),
  ('experience', 'noun', '/ɪkˈspɪriəns/', 'kinh nghiệm', 'He has five years of experience.'),
  ('apply', 'verb', '/əˈplaɪ/', 'nộp đơn, ứng tuyển', 'She applied for a job at a bank.'),
  ('salary', 'noun', '/ˈsæləri/', 'tiền lương', 'The salary is paid monthly.'),
  ('responsible', 'adjective', '/rɪˈspɑːnsəbl/', 'chịu trách nhiệm', 'Who is responsible for this project?'),
  ('submit', 'verb', '/səbˈmɪt/', 'nộp (bài, hồ sơ)', 'Please submit your homework online.'),
  ('lecture', 'noun', '/ˈlektʃər/', 'bài giảng', 'The lecture was very interesting.'),
  ('research', 'noun', '/ˈriːsɜːrtʃ/', 'nghiên cứu', 'They are doing research on climate change.'),
  ('graduate', 'verb', '/ˈɡrædʒueɪt/', 'tốt nghiệp', 'He will graduate next year.'),
  ('knowledge', 'noun', '/ˈnɑːlɪdʒ/', 'kiến thức', 'Reading increases your knowledge.'),
  ('achieve', 'verb', '/əˈtʃiːv/', 'đạt được', 'You can achieve your goals with hard work.'),
  ('opportunity', 'noun', '/ˌɑːpərˈtuːnəti/', 'cơ hội', 'This is a great opportunity for you.'),
  ('interview', 'noun', '/ˈɪntərvjuː/', 'cuộc phỏng vấn', 'I have a job interview tomorrow.'),
  ('effort', 'noun', '/ˈefərt/', 'nỗ lực', 'Learning a language takes effort.')
) as w(term, part_of_speech, phonetic, meaning_vi, example_en);

-- Grammar --------------------------------------------------------------------

insert into public.grammar_lessons (id, title, level, summary, content, sort_order) values
('22222222-0000-0000-0000-000000000001', 'Present Simple – Hiện tại đơn', 'A1', 'Thói quen và sự thật hiển nhiên',
'## Cách dùng
- Thói quen, việc lặp lại: *I drink coffee every morning.*
- Sự thật hiển nhiên: *Water boils at 100°C.*

## Cấu trúc
- Khẳng định: S + V(s/es)
- Phủ định: S + do/does not + V
- Nghi vấn: Do/Does + S + V?

## Lưu ý
Ngôi thứ ba số ít (he, she, it) thêm -s/-es: *She works*, *He watches*.

## Nguồn tham khảo
- British Council LearnEnglish – Grammar: Present simple
- Cambridge Dictionary – Grammar: Present simple (I work)', 1),

('22222222-0000-0000-0000-000000000002', 'Past Simple – Quá khứ đơn', 'A2', 'Hành động đã xảy ra và kết thúc',
'## Cách dùng
Hành động đã xảy ra và kết thúc trong quá khứ, thường đi với: *yesterday, last week, in 2020, ... ago*.

## Cấu trúc
- Khẳng định: S + V-ed / V2 (bất quy tắc)
- Phủ định: S + did not + V
- Nghi vấn: Did + S + V?

## Lưu ý
Sau did/didn''t, động từ trở về nguyên mẫu: *Did you go?* (không phải *Did you went?*).

## Nguồn tham khảo
- British Council LearnEnglish – Grammar: Past simple
- Cambridge Dictionary – Grammar: Past simple (I worked)', 2),

('22222222-0000-0000-0000-000000000003', 'Comparatives – So sánh hơn', 'A2', 'So sánh hai người, hai vật',
'## Cấu trúc
- Tính từ ngắn: adj + -er + than: *taller than, cheaper than*
- Tính từ dài: more + adj + than: *more expensive than*

## Bất quy tắc
good → better, bad → worse, far → farther/further

## Lưu ý
- Tận cùng bằng -y đổi thành -ier: *happy → happier*
- Một nguyên âm + một phụ âm thì gấp đôi phụ âm: *big → bigger*

## Nguồn tham khảo
- British Council LearnEnglish – Grammar: Comparative and superlative adjectives
- Cambridge Dictionary – Grammar: Comparison: adjectives (bigger, biggest, more interesting)', 3);

insert into public.grammar_exercises (lesson_id, type, prompt, payload, sort_order) values
('22222222-0000-0000-0000-000000000001', 'fill_blank', 'She ___ (go) to school by bike.',
 '{"accepted": ["goes"], "explanation": "Chủ ngữ \"She\" là ngôi thứ ba số ít nên động từ thêm -es: go → goes."}', 1),
('22222222-0000-0000-0000-000000000001', 'fill_blank', 'They ___ (not/like) spicy food.',
 '{"accepted": ["don''t like", "do not like"], "explanation": "Chủ ngữ số nhiều \"They\" dùng do not (don''t) + động từ nguyên mẫu."}', 2),
('22222222-0000-0000-0000-000000000001', 'multiple_choice', '___ your brother play football?',
 '{"options": ["Do", "Does", "Is"], "accepted": ["Does"], "explanation": "Câu hỏi với ngôi thứ ba số ít (your brother) dùng Does + động từ nguyên mẫu."}', 3),
('22222222-0000-0000-0000-000000000001', 'reorder', 'Sắp xếp thành câu đúng',
 '{"tokens": ["every", "I", "morning", "coffee", "drink"], "accepted": ["I drink coffee every morning", "Every morning I drink coffee"], "explanation": "Trật tự câu: Chủ ngữ + động từ + tân ngữ + trạng từ thời gian."}', 4),
('22222222-0000-0000-0000-000000000001', 'fill_blank', 'Water ___ (boil) at 100 degrees Celsius.',
 '{"accepted": ["boils"], "explanation": "Sự thật hiển nhiên dùng hiện tại đơn; \"Water\" là danh từ không đếm được nên động từ thêm -s."}', 5),

('22222222-0000-0000-0000-000000000002', 'fill_blank', 'I ___ (visit) my grandparents last weekend.',
 '{"accepted": ["visited"], "explanation": "Có \"last weekend\" nên dùng quá khứ đơn; visit là động từ có quy tắc, thêm -ed."}', 1),
('22222222-0000-0000-0000-000000000002', 'fill_blank', 'We ___ (go) to Da Lat two years ago.',
 '{"accepted": ["went"], "explanation": "go là động từ bất quy tắc: go → went."}', 2),
('22222222-0000-0000-0000-000000000002', 'multiple_choice', 'Did you ___ the movie last night?',
 '{"options": ["watch", "watched", "watching"], "accepted": ["watch"], "explanation": "Sau Did, động từ ở dạng nguyên mẫu."}', 3),
('22222222-0000-0000-0000-000000000002', 'reorder', 'Sắp xếp thành câu đúng',
 '{"tokens": ["didn''t", "She", "breakfast", "eat", "yesterday"], "accepted": ["She didn''t eat breakfast yesterday", "She did not eat breakfast yesterday", "Yesterday she didn''t eat breakfast"], "explanation": "Phủ định quá khứ đơn: S + didn''t + động từ nguyên mẫu."}', 4),
('22222222-0000-0000-0000-000000000002', 'fill_blank', 'He ___ (buy) a new phone yesterday.',
 '{"accepted": ["bought"], "explanation": "buy là động từ bất quy tắc: buy → bought."}', 5),

('22222222-0000-0000-0000-000000000003', 'fill_blank', 'My house is ___ (big) than yours.',
 '{"accepted": ["bigger"], "explanation": "big có một nguyên âm + một phụ âm nên gấp đôi g rồi thêm -er."}', 1),
('22222222-0000-0000-0000-000000000003', 'fill_blank', 'This book is ___ (interesting) than that one.',
 '{"accepted": ["more interesting"], "explanation": "interesting là tính từ dài nên dùng more + tính từ."}', 2),
('22222222-0000-0000-0000-000000000003', 'multiple_choice', 'Her English is ___ than mine.',
 '{"options": ["gooder", "better", "more good"], "accepted": ["better"], "explanation": "good là tính từ bất quy tắc: good → better."}', 3),
('22222222-0000-0000-0000-000000000003', 'reorder', 'Sắp xếp thành câu đúng',
 '{"tokens": ["hotter", "The", "is", "than", "today", "weather", "yesterday"], "accepted": ["The weather today is hotter than yesterday", "Today the weather is hotter than yesterday"], "explanation": "S + be + tính từ-er + than + đối tượng so sánh."}', 4),
('22222222-0000-0000-0000-000000000003', 'fill_blank', 'She feels ___ (happy) today than yesterday.',
 '{"accepted": ["happier"], "explanation": "Tính từ tận cùng bằng -y: bỏ y, thêm -ier: happy → happier."}', 5);

-- Exercises 6–8 of each lesson (8 per lesson, every type in every lesson).
insert into public.grammar_exercises (lesson_id, type, prompt, payload, sort_order) values
('22222222-0000-0000-0000-000000000001', 'multiple_choice', 'My father ___ coffee every morning.',
 '{"options": ["drink", "drinks", "drinking"], "accepted": ["drinks"], "explanation": "\"My father\" là ngôi thứ ba số ít nên động từ thêm -s: drink → drinks."}', 6),
('22222222-0000-0000-0000-000000000001', 'reorder', 'Sắp xếp thành câu đúng',
 '{"tokens": ["not", "He", "on", "work", "does", "Sundays"], "accepted": ["He does not work on Sundays", "On Sundays he does not work"], "explanation": "Phủ định hiện tại đơn với ngôi thứ ba số ít: S + does not + động từ nguyên mẫu."}', 7),
('22222222-0000-0000-0000-000000000001', 'fill_blank', '___ (you/live) near here?',
 '{"accepted": ["Do you live"], "explanation": "Câu hỏi với chủ ngữ \"you\": Do + S + động từ nguyên mẫu?"}', 8),

('22222222-0000-0000-0000-000000000002', 'multiple_choice', 'They ___ at home yesterday evening.',
 '{"options": ["was", "were", "are"], "accepted": ["were"], "explanation": "Quá khứ của be với chủ ngữ số nhiều \"They\" là were."}', 6),
('22222222-0000-0000-0000-000000000002', 'fill_blank', 'She ___ (not/call) me last night.',
 '{"accepted": ["didn''t call", "did not call"], "explanation": "Phủ định quá khứ đơn: did not (didn''t) + động từ nguyên mẫu."}', 7),
('22222222-0000-0000-0000-000000000002', 'reorder', 'Sắp xếp thành câu đúng',
 '{"tokens": ["go", "Where", "last", "you", "did", "summer"], "accepted": ["Where did you go last summer"], "explanation": "Câu hỏi có từ để hỏi: Wh- + did + S + động từ nguyên mẫu?"}', 8),

('22222222-0000-0000-0000-000000000003', 'multiple_choice', 'A plane is ___ than a train.',
 '{"options": ["fast", "faster", "more fast"], "accepted": ["faster"], "explanation": "fast là tính từ ngắn nên thêm -er: fast → faster."}', 6),
('22222222-0000-0000-0000-000000000003', 'fill_blank', 'This road is ___ (bad) than the old one.',
 '{"accepted": ["worse"], "explanation": "bad là tính từ bất quy tắc: bad → worse."}', 7),
('22222222-0000-0000-0000-000000000003', 'reorder', 'Sắp xếp thành câu đúng',
 '{"tokens": ["expensive", "This", "than", "phone", "more", "is", "that", "one"], "accepted": ["This phone is more expensive than that one", "That phone is more expensive than this one", "That one is more expensive than this phone"], "explanation": "Tính từ dài: S + be + more + tính từ + than + đối tượng so sánh."}', 8);
