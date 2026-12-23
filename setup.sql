create table public.applications (
  id bigint generated always as identity primary key,
  created_at timestamptz not null default now(),
  status text not null default 'قيد المراجعة'
    check (status in ('قيد المراجعة','مقبول','مرفوض')),
  answers jsonb not null
    check (jsonb_typeof(answers) = 'array' and jsonb_array_length(answers) = 10
           and length(answers::text) < 12000)
);
create unique index one_pending on public.applications (lower(answers->>1))
  where status = 'قيد المراجعة';

create table public.admins (user_id uuid primary key references auth.users on delete cascade);
alter table public.admins enable row level security;
alter table public.applications enable row level security;

create function public.is_admin() returns boolean
language sql security definer set search_path = '' as
$$ select exists (select 1 from public.admins where user_id = auth.uid()) $$;

revoke all on public.applications, public.admins from anon, authenticated;
grant insert (answers) on public.applications to anon, authenticated;
grant select, update (status) on public.applications to authenticated;

create policy "apply" on public.applications for insert to anon, authenticated with check (true);
create policy "admin read" on public.applications for select to authenticated using (public.is_admin());
create policy "admin update" on public.applications for update to authenticated
  using (public.is_admin()) with check (public.is_admin());
