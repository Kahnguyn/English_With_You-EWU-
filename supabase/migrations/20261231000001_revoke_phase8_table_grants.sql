-- Thu hồi quyền thừa trên các bảng tạo sau 20261216000001_api_grants.sql.
-- Giữ nguyên quy ước: anon không có quyền nào; authenticated không có TRUNCATE (bỏ qua RLS), TRIGGER, REFERENCES.

revoke all on
  public.reading_passages,
  public.badges,
  public.user_badges
from anon;

revoke truncate, trigger, references on
  public.reading_passages,
  public.badges,
  public.user_badges
from authenticated;
