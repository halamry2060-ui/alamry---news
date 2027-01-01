-- ALAMRY NEWS: metadata for images and videos in the newsroom media library
-- Run once in Supabase SQL Editor while signed in as project owner.

create table if not exists public.alamry_media_metadata (
  storage_url text primary key,
  media_type text not null check (media_type in ('صورة','فيديو')),
  editorial_title text not null default '',
  description text not null default '',
  keywords text[] not null default '{}',
  updated_by uuid references auth.users(id) on delete set null,
  updated_at timestamptz not null default now()
);

-- Add category safely to existing installations as well.
alter table public.alamry_media_metadata
  add column if not exists category text not null default 'عام';

alter table public.alamry_media_metadata enable row level security;

drop policy if exists "Admins can read ALAMRY media metadata" on public.alamry_media_metadata;
create policy "Admins can read ALAMRY media metadata"
on public.alamry_media_metadata
for select
to authenticated
using (
  exists (
    select 1 from public.profiles p
    where p.user_id = auth.uid() and p.is_admin = true
  )
);

drop policy if exists "Admins can insert ALAMRY media metadata" on public.alamry_media_metadata;
create policy "Admins can insert ALAMRY media metadata"
on public.alamry_media_metadata
for insert
to authenticated
with check (
  exists (
    select 1 from public.profiles p
    where p.user_id = auth.uid() and p.is_admin = true
  )
);

drop policy if exists "Admins can update ALAMRY media metadata" on public.alamry_media_metadata;
create policy "Admins can update ALAMRY media metadata"
on public.alamry_media_metadata
for update
to authenticated
using (
  exists (
    select 1 from public.profiles p
    where p.user_id = auth.uid() and p.is_admin = true
  )
)
with check (
  exists (
    select 1 from public.profiles p
    where p.user_id = auth.uid() and p.is_admin = true
  )
);

drop policy if exists "Admins can delete ALAMRY media metadata" on public.alamry_media_metadata;
create policy "Admins can delete ALAMRY media metadata"
on public.alamry_media_metadata
for delete
to authenticated
using (
  exists (
    select 1 from public.profiles p
    where p.user_id = auth.uid() and p.is_admin = true
  )
);
