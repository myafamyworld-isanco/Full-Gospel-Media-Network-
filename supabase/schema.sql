-- FULL GOSPEL MEDIA NETWORK
-- Presenter accounts and two-tier administrator permissions.
-- Run in Supabase Dashboard > SQL Editor.

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null,
  phone text,
  role text not null default 'presenter' check (role in ('presenter', 'admin')),
  admin_level text not null default 'presenter' check (admin_level in ('presenter', 'owner', 'manager')),
  approval_status text not null default 'pending' check (approval_status in ('pending', 'approved', 'rejected')),
  preferred_destination text not null default 'youtube' check (preferred_destination in ('youtube', 'facebook', 'both')),
  programme_details text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint profiles_admin_level_consistency check (
    (role = 'presenter' and admin_level = 'presenter')
    or (role = 'admin' and admin_level in ('owner', 'manager'))
  )
);

-- Safe upgrade when the earlier starter schema is already installed.
alter table public.profiles add column if not exists admin_level text not null default 'presenter';
alter table public.profiles drop constraint if exists profiles_admin_level_check;
alter table public.profiles drop constraint if exists profiles_admin_level_consistency;
alter table public.profiles add constraint profiles_admin_level_consistency check (
  (role = 'presenter' and admin_level = 'presenter')
  or (role = 'admin' and admin_level in ('owner', 'manager'))
);

create or replace function public.is_network_admin()
returns boolean language sql stable security definer set search_path = public
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role = 'admin' and approval_status = 'approved'
  );
$$;

create or replace function public.is_network_owner()
returns boolean language sql stable security definer set search_path = public
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role = 'admin'
      and admin_level = 'owner' and approval_status = 'approved'
  );
$$;

revoke all on function public.is_network_admin() from public;
revoke all on function public.is_network_owner() from public;
grant execute on function public.is_network_admin() to authenticated;
grant execute on function public.is_network_owner() to authenticated;

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public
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
create trigger on_auth_user_created_fgm after insert on auth.users
for each row execute procedure public.handle_new_user();

-- Authenticated managers cannot promote themselves, change administrator levels,
-- or edit either administrator's profile. The owner can manage administrator roles.
create or replace function public.protect_network_admin_roles()
returns trigger language plpgsql security definer set search_path = public
as $$
begin
  if auth.uid() is not null and not public.is_network_owner() then
    if new.role is distinct from old.role
       or new.admin_level is distinct from old.admin_level then
      raise exception 'Only the primary network administrator can change administrator roles.';
    end if;
    if old.role = 'admin' then
      raise exception 'The secondary administrator cannot modify administrator accounts.';
    end if;
  end if;
  return new;
end;
$$;

drop trigger if exists protect_network_admin_roles_fgm on public.profiles;
create trigger protect_network_admin_roles_fgm
before update on public.profiles
for each row execute procedure public.protect_network_admin_roles();

alter table public.profiles enable row level security;

drop policy if exists "Presenter can read own profile" on public.profiles;
create policy "Presenter can read own profile" on public.profiles
for select to authenticated
using (auth.uid() = id or public.is_network_admin());

drop policy if exists "Admin can update profiles" on public.profiles;
drop policy if exists "Owner and manager can update permitted profiles" on public.profiles;
create policy "Owner and manager can update permitted profiles" on public.profiles
for update to authenticated
using (
  public.is_network_owner()
  or (public.is_network_admin() and role = 'presenter')
)
with check (
  public.is_network_owner()
  or (public.is_network_admin() and role = 'presenter')
);

grant select, update on public.profiles to authenticated;

-- FIRST ADMIN (owner) bootstrap:
-- Register the primary administrator through the website first, then run:
-- update public.profiles set role='admin', admin_level='owner',
-- approval_status='approved', updated_at=now()
-- where id=(select id from auth.users where lower(email)=lower('PRIMARY-ADMIN-EMAIL'));
--
-- SECOND ADMIN (manager) bootstrap:
-- Have the second person register with their own email, then run:
-- update public.profiles set role='admin', admin_level='manager',
-- approval_status='approved', updated_at=now()
-- where id=(select id from auth.users where lower(email)=lower('SECOND-ADMIN-EMAIL'));
--
-- Never place a Supabase secret/service-role key in browser code.

-- PUBLIC WEBSITE CONTENT: posts, scriptures, image and video uploads.
create table if not exists public.network_content (
  id bigint generated by default as identity primary key,
  content_type text not null check (content_type in ('post','scripture','image','video','youtube')),
  title text not null,
  body text,
  media_url text,
  published boolean not null default false,
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
alter table public.network_content enable row level security;
drop policy if exists "Public can read published network content" on public.network_content;
create policy "Public can read published network content" on public.network_content
for select to anon, authenticated using (published = true or public.is_network_admin());
drop policy if exists "Admins manage network content" on public.network_content;
create policy "Admins manage network content" on public.network_content
for all to authenticated using (public.is_network_admin()) with check (public.is_network_admin());
grant select on public.network_content to anon, authenticated;
grant insert, update, delete on public.network_content to authenticated;
grant usage, select on sequence public.network_content_id_seq to authenticated;

-- SINGLE ROW OF PUBLIC WEBSITE APPEARANCE SETTINGS.
create table if not exists public.site_settings (
  id integer primary key check (id = 1),
  settings jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);
alter table public.site_settings enable row level security;
drop policy if exists "Public can read website design" on public.site_settings;
create policy "Public can read website design" on public.site_settings
for select to anon, authenticated using (true);
drop policy if exists "Admins manage website design" on public.site_settings;
create policy "Admins manage website design" on public.site_settings
for all to authenticated using (public.is_network_admin()) with check (public.is_network_admin());
grant select on public.site_settings to anon, authenticated;
grant insert, update on public.site_settings to authenticated;

-- Publicly viewable media; only approved network administrators can upload/delete.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'network-media', 'network-media', true, 52428800,
  array['image/jpeg','image/png','image/webp','image/gif','video/mp4','video/webm','video/quicktime']
)
on conflict (id) do update set
  public = true,
  file_size_limit = 52428800,
  allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "Public can view network media" on storage.objects;
create policy "Public can view network media" on storage.objects
for select to anon, authenticated using (bucket_id = 'network-media');
drop policy if exists "Admins upload network media" on storage.objects;
create policy "Admins upload network media" on storage.objects
for insert to authenticated with check (bucket_id = 'network-media' and public.is_network_admin());
drop policy if exists "Admins update network media" on storage.objects;
create policy "Admins update network media" on storage.objects
for update to authenticated using (bucket_id = 'network-media' and public.is_network_admin())
with check (bucket_id = 'network-media' and public.is_network_admin());
drop policy if exists "Admins delete network media" on storage.objects;
create policy "Admins delete network media" on storage.objects
for delete to authenticated using (bucket_id = 'network-media' and public.is_network_admin());
