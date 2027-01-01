-- ALAMRY NEWS: enable video uploads inside articles
-- Run once in Supabase Dashboard > SQL Editor.

alter table public.articles
add column if not exists video_url text;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'article-videos',
  'article-videos',
  true,
  52428800,
  array['video/mp4', 'video/webm', 'video/quicktime']
)
on conflict (id) do update
set
  public = true,
  file_size_limit = 52428800,
  allowed_mime_types = array['video/mp4', 'video/webm', 'video/quicktime'];

drop policy if exists "Public can view article videos" on storage.objects;
create policy "Public can view article videos"
on storage.objects for select
to public
using (bucket_id = 'article-videos');

drop policy if exists "Admins can upload article videos" on storage.objects;
create policy "Admins can upload article videos"
on storage.objects for insert
to authenticated
with check (
  bucket_id = 'article-videos'
  and (storage.foldername(name))[1] = auth.uid()::text
  and exists (
    select 1 from public.profiles p
    where p.user_id = auth.uid() and p.is_admin = true
  )
);

drop policy if exists "Admins can update article videos" on storage.objects;
create policy "Admins can update article videos"
on storage.objects for update
to authenticated
using (
  bucket_id = 'article-videos'
  and (storage.foldername(name))[1] = auth.uid()::text
  and exists (
    select 1 from public.profiles p
    where p.user_id = auth.uid() and p.is_admin = true
  )
)
with check (
  bucket_id = 'article-videos'
  and (storage.foldername(name))[1] = auth.uid()::text
  and exists (
    select 1 from public.profiles p
    where p.user_id = auth.uid() and p.is_admin = true
  )
);

drop policy if exists "Admins can delete article videos" on storage.objects;
create policy "Admins can delete article videos"
on storage.objects for delete
to authenticated
using (
  bucket_id = 'article-videos'
  and (storage.foldername(name))[1] = auth.uid()::text
  and exists (
    select 1 from public.profiles p
    where p.user_id = auth.uid() and p.is_admin = true
  )
);
