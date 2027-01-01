-- ALAMRY NEWS: separate editorial workflow from public publication status
-- Safe migration: preserves the existing articles.status values and public visibility rules.

alter table public.articles
  add column if not exists editorial_stage text not null default 'draft';

update public.articles
set editorial_stage = case
  when status = 'published' then 'published'
  else 'draft'
end
where editorial_stage is null
   or editorial_stage not in ('draft','review','ready','published');

do $$
begin
  if not exists (
    select 1
    from pg_constraint
    where conname = 'articles_editorial_stage_check'
      and conrelid = 'public.articles'::regclass
  ) then
    alter table public.articles
      add constraint articles_editorial_stage_check
      check (editorial_stage in ('draft','review','ready','published'));
  end if;
end $$;

comment on column public.articles.editorial_stage is
  'Editorial workflow stage; independent from status which controls public publication.';
