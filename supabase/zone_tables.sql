-- HALKK: جداول صفحة zone (داتا انتري) داخل قاعدة HALKK
-- شغّله مرة واحدة في Supabase مشروع HALKK  ←  SQL Editor  ←  New query  ←  الصق الملف كله  ←  Run
-- آمن لو اتشغّل أكتر من مرة (IF NOT EXISTS / DROP POLICY IF EXISTS). مابيلمسش أي جدول موجود.

-- 1) الجداول ---------------------------------------------------------------------
create table if not exists public.zone_shipments (
  id          uuid primary key default gen_random_uuid(),
  day         text not null,                                   -- مفتاح اليومية: 'd:<name>'
  tab         text not null check (tab in ('w','t','b','g','q','k','h')),
  pos         integer not null default 0,                      -- ترتيب الصف داخل التبويب
  data        jsonb not null default '{}'::jsonb,              -- بيانات الصف
  version     integer not null default 1,                      -- عدّاد القفل التفاؤلي
  updated_at  timestamptz not null default now(),
  updated_by  text
);

create index if not exists zone_shipments_day_tab_pos_idx on public.zone_shipments (day, tab, pos);
create index if not exists zone_shipments_updated_at_idx  on public.zone_shipments (updated_at, id);

create table if not exists public.zone_settings (
  key         text primary key,
  value       jsonb not null default '{}'::jsonb,
  version     integer not null default 1,
  updated_at  timestamptz not null default now(),
  updated_by  text
);

create index if not exists zone_settings_updated_at_idx on public.zone_settings (updated_at);

-- 2) زيادة النسخة عند كل تعديل (التطبيق بيعدّل "where id = ? and version = ?") ----------
create or replace function public.zone_bump_row()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  new.version    := old.version + 1;
  new.updated_at := now();
  return new;
end;
$$;

drop trigger if exists zone_shipments_bump on public.zone_shipments;
create trigger zone_shipments_bump before update on public.zone_shipments
  for each row execute function public.zone_bump_row();

drop trigger if exists zone_settings_bump on public.zone_settings;
create trigger zone_settings_bump before update on public.zone_settings
  for each row execute function public.zone_bump_row();

-- 3) الصلاحيات (RLS) --------------------------------------------------------------
-- ملاحظة أمنية: باقي جداول HALKK بتتعامل مع المتصفح بالمفتاح العام (anon) مباشرة، فجداول zone
-- ماشية على نفس النمط. تأمينها الحقيقي بيتم لما نمرّر كل الطلبات عبر دالة محمية (خطوة لاحقة).
alter table public.zone_shipments enable row level security;
alter table public.zone_settings  enable row level security;

grant select, insert, update, delete on public.zone_shipments to anon, authenticated;
grant select, insert, update, delete on public.zone_settings  to anon, authenticated;

drop policy if exists "zone_shipments_all" on public.zone_shipments;
create policy "zone_shipments_all" on public.zone_shipments
  for all to anon, authenticated using (true) with check (true);

drop policy if exists "zone_settings_all" on public.zone_settings;
create policy "zone_settings_all" on public.zone_settings
  for all to anon, authenticated using (true) with check (true);
