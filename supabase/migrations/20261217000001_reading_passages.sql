-- Phase 8.2: graded reading passages. Learners tap a word to add it to their own cards
-- (public.words with owner_id; the words_enroll_owner trigger puts it in their reviews). No table for "saved words".
-- The passages are inserted here, not in seed.sql, so `supabase db push` adds them to the shared project
-- without re-running the old seed. `supabase db reset` (migrations, then seed) still ends with the same data.

create table public.reading_passages (
  id         uuid primary key default gen_random_uuid(),
  title      text not null,
  level      text,
  content    text not null, -- plain text; paragraphs separated by a blank line
  source     text not null,
  sort_order int not null default 0,
  created_at timestamptz not null default now()
);

alter table public.reading_passages enable row level security;

create policy "reading_passages: read" on public.reading_passages for select to authenticated using (true);
create policy "reading_passages: admin write" on public.reading_passages for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

-- New tables need their own grant (see 20261216000001_api_grants.sql). anon gets nothing.
grant select, insert, update, delete on public.reading_passages to authenticated;

insert into public.reading_passages (id, title, level, content, source, sort_order) values
('33333333-0000-0000-0000-000000000001', 'My Morning Routine', 'A1',
'My name is Lan. I am a student in Ho Chi Minh City. Every day, I wake up at six o''clock. First, I open the window and drink a glass of water. Then I take a shower and get dressed.

I always eat breakfast with my mother. We usually have bread and eggs. Sometimes we have noodle soup. My mother says breakfast is the most important meal of the day.

After breakfast, I check my schedule for the day. I commute to school by bus. The bus is often crowded, but it is cheap and convenient. I like to listen to music on the bus.

In the evening, I help my family with the chores. I wash the dishes and do the laundry. Before bed, I read a book for twenty minutes. It is a good habit, and it helps me relax.',
'EWU tự viết', 1),

('33333333-0000-0000-0000-000000000002', 'A Weekend Trip to Da Lat', 'A2',
'Last weekend, my friends and I went on a short trip to Da Lat. We made a reservation at a small hotel near the lake two weeks before. We took the night bus because the fare was cheaper than a plane ticket.

When we arrived, the weather was cool and fresh. We left our luggage at the hotel and went sightseeing. We visited the flower gardens, the old railway station and a famous coffee shop on a hill. Our guide told us many interesting stories about the city.

On Sunday morning, we explored the local market. It was crowded, but the food was delicious. I bought some strawberry jam as a souvenir for my parents.

Our bus home had a one-hour delay, so we were a little tired. Still, it was a wonderful trip. I want to go back to Da Lat next year.',
'EWU tự viết', 2),

('33333333-0000-0000-0000-000000000003', 'At the Hotel', 'A2',
'Mr. Nam arrived at the hotel at two o''clock in the afternoon. He walked to the front desk and said, "Good afternoon. I''d like to check in, please. I have a reservation for three nights."

The receptionist smiled and asked for his passport. She looked at her computer and said, "Yes, Mr. Nam. Your room is on the fifth floor. Breakfast is served from six to ten in the restaurant downstairs."

Mr. Nam asked, "Can I pay in a foreign currency?" The receptionist answered, "We accept dollars and euros, but the price is in Vietnamese dong. You can also pay by card."

A young man helped Mr. Nam with his heavy luggage. The room was clean and tidy, and it had a beautiful view of the river. Mr. Nam was exhausted after his long flight, so he decided to take a nap before dinner.',
'EWU tự viết', 3),

('33333333-0000-0000-0000-000000000004', 'Working From Home', 'B1',
'In recent years, many companies have allowed their employees to work from home. For some people, this is a great opportunity. They no longer waste hours on a long commute, and they can spend more time with their families.

However, working from home is not always easy. Without colleagues around, it can be difficult to stay focused. Some people find that they work longer hours because their office is also their living room. Others feel lonely after weeks without face-to-face meetings.

To stay productive, experts recommend a few simple habits. First, keep a regular schedule and start work at the same time every day. Second, create a quiet, well-organized space that is only used for work. Third, take short breaks to stretch and rest your eyes.

Communication is another important skill. When you cannot talk to your team in person, you need to write clear messages and respect every deadline. With the right effort, working from home can help people improve both their work and their quality of life.',
'EWU tự viết', 4);
