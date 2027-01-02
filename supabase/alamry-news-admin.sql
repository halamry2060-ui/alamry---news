-- ALAMRY NEWS | Secure consultation administration
-- 1) Replace ONLY the UUID below with the User UID from Supabase Authentication > Users.
-- 2) Run this whole file in Supabase SQL Editor.
-- Never put a password or service-role key in this file.

create table if not exists public.consultation_admins (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

alter table public.consultation_admins enable row level security;
revoke all on public.consultation_admins from anon, authenticated;

-- Register the intended administrator account.
insert into public.consultation_admins (user_id)
values ('REPLACE_WITH_AUTH_USER_UUID'::uuid)
on conflict (user_id) do nothing;

create or replace function public.is_consultation_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.consultation_admins a
    where a.user_id = (select auth.uid())
  );
$$;

create or replace function public.list_pending_consultations()
returns table (
  id uuid,
  ticket text,
  name text,
  contact text,
  gov text,
  crop text,
  question text,
  created_at timestamptz
)
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.is_consultation_admin() then
    raise exception 'Not authorized';
  end if;

  return query
  select c.id, c.ticket, c.name, c.contact, c.gov, c.crop, c.question, c.created_at
  from public.consultations c
  where c.status = 'قيد المراجعة'
  order by c.created_at desc;
end;
$$;

create or replace function public.publish_consultation_answer(
  p_id uuid,
  p_answer text,
  p_expert text
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.is_consultation_admin() then
    raise exception 'Not authorized';
  end if;

  if p_answer is null or length(trim(p_answer)) = 0 then
    raise exception 'Answer is required';
  end if;

  if p_expert is null or length(trim(p_expert)) = 0 then
    raise exception 'Expert name is required';
  end if;

  update public.consultations
  set answer = trim(p_answer),
      expert = trim(p_expert),
      status = 'تمت الإجابة'
  where id = p_id
    and status = 'قيد المراجعة';

  return found;
end;
$$;

revoke all on function public.is_consultation_admin() from public, anon;
revoke all on function public.list_pending_consultations() from public, anon;
revoke all on function public.publish_consultation_answer(uuid, text, text) from public, anon;

grant execute on function public.is_consultation_admin() to authenticated;
grant execute on function public.list_pending_consultations() to authenticated;
grant execute on function public.publish_consultation_answer(uuid, text, text) to authenticated;

-- Keep the private table inaccessible directly; the two admin RPCs enforce authorization.
revoke all on public.consultations from anon, authenticated;
grant insert on public.consultations to anon, authenticated;
