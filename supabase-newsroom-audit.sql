-- ALAMRY NEWS: read-only database audit before enabling newsroom roles and scheduled publishing
-- Safe to run in Supabase SQL Editor. This script does not modify any data or policies.

-- 1) Existing table columns and data types
select
  table_name,
  column_name,
  data_type,
  is_nullable,
  column_default
from information_schema.columns
where table_schema = 'public'
  and table_name in ('articles', 'profiles', 'categories')
order by table_name, ordinal_position;

-- 2) Constraints (including status/check constraints and foreign keys)
select
  tc.table_name,
  tc.constraint_name,
  tc.constraint_type,
  kcu.column_name,
  ccu.table_name as foreign_table_name,
  ccu.column_name as foreign_column_name,
  check_constraints.check_clause
from information_schema.table_constraints tc
left join information_schema.key_column_usage kcu
  on tc.constraint_schema = kcu.constraint_schema
 and tc.constraint_name = kcu.constraint_name
 and tc.table_name = kcu.table_name
left join information_schema.constraint_column_usage ccu
  on tc.constraint_schema = ccu.constraint_schema
 and tc.constraint_name = ccu.constraint_name
left join information_schema.check_constraints
  on tc.constraint_schema = check_constraints.constraint_schema
 and tc.constraint_name = check_constraints.constraint_name
where tc.table_schema = 'public'
  and tc.table_name in ('articles', 'profiles', 'categories')
order by tc.table_name, tc.constraint_type, tc.constraint_name;

-- 3) RLS enabled state
select
  n.nspname as schema_name,
  c.relname as table_name,
  c.relrowsecurity as rls_enabled,
  c.relforcerowsecurity as rls_forced
from pg_class c
join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public'
  and c.relname in ('articles', 'profiles', 'categories')
order by c.relname;

-- 4) Existing RLS policies (policy expressions are shown for review)
select
  schemaname,
  tablename,
  policyname,
  permissive,
  roles,
  cmd,
  qual,
  with_check
from pg_policies
where schemaname = 'public'
  and tablename in ('articles', 'profiles', 'categories')
order by tablename, policyname;

-- 5) Existing article status values and counts
select status, count(*) as article_count
from public.articles
group by status
order by status;
