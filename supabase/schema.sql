-- FULL GOSPEL MEDIA NETWORK
-- Supabase starter schema for presenter accounts and administrator approval.
-- Run this in Supabase Dashboard > SQL Editor after creating your project.

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null,
  phone text,
  role text not null default 'presenter' check (role in ('presenter', 'admin')),
  approval_status text not null default 'pending' check (approval_status in ('pending', 'approved', 'rejected')),
  preferred_destination text not null default 'youtube' check (preferred_destination in ('youtube', 'facebook', 'both')),
  programme_details text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create or replace function public.is_network_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role = 'admin' and approval_status = 'approved'
  );
$$;

revoke all on function public.is_network_admin() from public;
grant execute on function public.is_network_admin() to authenticated;

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, full_name, phone, preferred_destination, programme_details)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'full_name', 'Presenter'),
    new.raw_user_meta_data->>'phone',
    coalesce(new.raw_user_meta_data->>'preferred_destination', 'youtube'),
    new.raw_user_meta_data->>'programme_details'
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created_fgm on auth.users;
create trigger on_auth_user_created_fgm
  after insert on auth.users
  for each row execute procedure public.handle_new_user();

alter table public.profiles enable row level security;

drop policy if exists "Presenter can read own profile" on public.profiles;
create policy "Presenter can read own profile"
  on public.profiles for select
  to authenticated
  using (auth.uid() = id or public.is_network_admin());

drop policy if exists "Admin can update profiles" on public.profiles;
create policy "Admin can update profiles"
  on public.profiles for update
  to authenticated
  using (public.is_network_admin())
  with check (public.is_network_admin());

-- Users cannot grant themselves admin access or approve themselves.
-- Only an existing approved admin can change role or approval_status.
-- First administrator bootstrap instructions are in SUPABASE_SETUP.md.


-- Explicit browser permissions; row-level security still limits which rows can be read or changed.
grant select, update on public.profiles to authenticated;
