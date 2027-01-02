-- ALAMRY NEWS | Private consultation-admin setup
-- Run in Supabase SQL Editor AFTER creating the admin in Authentication > Users.
-- Replace the UUID placeholder below with that user's ID from Authentication > Users.
-- Never paste a password or service-role key here.

create table if not exists public.consultation_admins (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

alter table public.consultation_admins enable row level security;
revoke all on public.consultation_admins from public, anon, authenticated;
grant select on public.consultation_admins to authenticated;

drop policy if exists "Admins can view their own admin record" on public.consultation_admins;
create policy "Admins can view their own admin record"
  on public.consultation_admins
  for select
  to authenticated
  using (user_id = (select auth.uid()));

-- Add the account you created. Replace ONLY the UUID text.
insert into public.consultation_admins (user_id)
values ('db0b0fbb-05d1-4a54-b321-ecc2fd752c7c'::uuid)
on conflict (user_id) do nothing;

-- Return pending consultations only to an authenticated administrator.
create or replace function public.admin_list_pending_consultations()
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
set search_path = pg_catalog, public
as $$
begin
  if auth.uid() is null or not exists (
    select 1 from public.consultation_admins a where a.user_id = auth.uid()
  ) then
    raise exception 'Not authorized';
  end if;

  return query
    select c.id, c.ticket, c.name, c.contact, c.gov, c.crop, c.question, c.created_at
    from public.consultations c
    where c.status = 'قيد المراجعة'
    order by c.created_at asc;
end;
$$;

-- Publish an answer only after verifying the caller is an administrator.
create or replace function public.publish_consultation_answer(
  p_id uuid,
  p_answer text,
  p_expert text
)
returns void
language plpgsql
security definer
set search_path = pg_catalog, public
as $$
begin
  if auth.uid() is null or not exists (
    select 1 from public.consultation_admins a where a.user_id = auth.uid()
  ) then
    raise exception 'Not authorized';
  end if;

  if p_answer is null or length(trim(p_answer)) = 0 then
    raise exception 'Answer cannot be empty';
  end if;

  if p_expert is null or length(trim(p_expert)) = 0 then
    raise exception 'Expert name cannot be empty';
  end if;

  update public.consultations
  set answer = trim(p_answer),
      expert = trim(p_expert),
      status = 'تمت الإجابة'
  where id = p_id
    and status = 'قيد المراجعة';

  if not found then
    raise exception 'Consultation not found or already answered';
  end if;
end;
$$;

revoke all on function public.admin_list_pending_consultations() from public, anon;
revoke all on function public.publish_consultation_answer(uuid, text, text) from public, anon;
grant execute on function public.admin_list_pending_consultations() to authenticated;
grant execute on function public.publish_consultation_answer(uuid, text, text) to authenticated;
