-- HALKK: جدول مواقع المناديب (خريطة التتبع + خط السير)
-- شغّله مرة واحدة في Supabase مشروع HALKK  ←  SQL Editor  ←  New query  ←  الصق الملف كله  ←  Run
-- آمن لو اتشغّل أكتر من مرة (IF NOT EXISTS). لو الجدول موجود مابيغيّرش فيه حاجة ولا بيمسح داتا.

create table if not exists public.rep_locations (
  id            bigint generated always as identity primary key,
  rep_id        text not null,
  rep_name      text,
  lat           double precision not null,
  lng           double precision not null,
  status        text,
  battery_level real,
  "timestamp"   timestamptz not null default now()
);

-- يسرّع قراءة آخر موقع وخط سير يوم معين
create index if not exists rep_locations_rep_ts_idx on public.rep_locations (rep_id, "timestamp" desc);
create index if not exists rep_locations_ts_idx     on public.rep_locations ("timestamp" desc);

alter table public.rep_locations enable row level security;
grant select, insert on public.rep_locations to anon, authenticated;

-- ملاحظة أمنية: باقي جداول HALKK بتتعامل مع المتصفح بالمفتاح العام (anon)، فالجدول ده ماشي على نفس النمط.
drop policy if exists "rep_locations_select" on public.rep_locations;
create policy "rep_locations_select" on public.rep_locations for select to anon, authenticated using (true);
drop policy if exists "rep_locations_insert" on public.rep_locations;
create policy "rep_locations_insert" on public.rep_locations for insert to anon, authenticated with check (true);

-- (اختياري) مسح النقاط الأقدم من 30 يوم يدوياً:
-- delete from public.rep_locations where "timestamp" < now() - interval '30 days';
