-- MY ARC: хэрэглэгч бүрийн өгөгдөл.
-- Supabase → SQL Editor → New query → энэ файлыг бүтнээр нь хуулж → Run.
-- Дахин ажиллуулахад аюулгүй.

create table if not exists public.user_data (
  user_id    uuid primary key references auth.users (id) on delete cascade,
  data       jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

-- Row Level Security: хэрэглэгч зөвхөн ӨӨРИЙН мөрийг харж, өөрчилнө.
alter table public.user_data enable row level security;

drop policy if exists "Users read own data" on public.user_data;
create policy "Users read own data"
  on public.user_data for select
  to authenticated
  using ((select auth.uid()) = user_id);

drop policy if exists "Users insert own data" on public.user_data;
create policy "Users insert own data"
  on public.user_data for insert
  to authenticated
  with check ((select auth.uid()) = user_id);

drop policy if exists "Users update own data" on public.user_data;
create policy "Users update own data"
  on public.user_data for update
  to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

drop policy if exists "Users delete own data" on public.user_data;
create policy "Users delete own data"
  on public.user_data for delete
  to authenticated
  using ((select auth.uid()) = user_id);

-- Нэвтэрсэн хэрэглэгчид API-аар хандах эрх (нэвтрээгүй хүнд олгохгүй).
revoke all on public.user_data from anon;
grant select, insert, update, delete on public.user_data to authenticated;
