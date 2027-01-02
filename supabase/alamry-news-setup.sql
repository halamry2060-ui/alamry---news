-- ALAMRY NEWS | Supabase setup
-- Run this file once in Supabase Dashboard > SQL Editor.
-- Public visitors may submit consultations and newsletter signups.
-- Private contact details and pending consultations are never publicly selectable.

create extension if not exists pgcrypto;

create table if not exists public.consultations (
  id uuid primary key default gen_random_uuid(),
  ticket text not null unique,
  name text not null,
  contact text not null,
  gov text,
  crop text,
  question text not null,
  status text not null default 'قيد المراجعة'
    check (status in ('قيد المراجعة', 'تمت الإجابة')),
  expert text,
  answer text,
  created_at timestamptz not null default now()
);

alter table public.consultations enable row level security;

drop policy if exists "Public can submit consultations" on public.consultations;
create policy "Public can submit consultations"
  on public.consultations
  for insert
  to anon, authenticated
  with check (
    status = 'قيد المراجعة'
    and answer is null
    and expert is null
    and length(trim(name)) > 0
    and length(trim(contact)) > 0
    and length(trim(question)) > 0
  );

revoke all on public.consultations from anon, authenticated;
grant insert on public.consultations to anon, authenticated;

create or replace view public.answered_consultations
with (security_barrier = true)
as
select ticket, name, gov, crop, question, answer, status, expert, created_at
from public.consultations
where status = 'تمت الإجابة'
  and answer is not null
  and length(trim(answer)) > 0;

grant select on public.answered_consultations to anon, authenticated;

create table if not exists public.newsletter_subscribers (
  id uuid primary key default gen_random_uuid(),
  email text not null unique,
  created_at timestamptz not null default now(),
  constraint newsletter_email_format check (
    email = lower(btrim(email))
    and email ~ '^[^@ ]+@[^@ ]+\.[^@ ]+$'
  )
);

alter table public.newsletter_subscribers enable row level security;

drop policy if exists "Public can subscribe to newsletter" on public.newsletter_subscribers;
create policy "Public can subscribe to newsletter"
  on public.newsletter_subscribers
  for insert
  to anon, authenticated
  with check (
    email = lower(btrim(email))
    and email ~ '^[^@ ]+@[^@ ]+\.[^@ ]+$'
  );

revoke all on public.newsletter_subscribers from anon, authenticated;
grant insert on public.newsletter_subscribers to anon, authenticated;

-- Intentionally no public SELECT/UPDATE/DELETE permissions on either private table.
-- Manage and answer incoming consultations from the authenticated Supabase dashboard.
