alter table public.ledger_entries add column category text not null default 'Outros' check (char_length(trim(category)) between 1 and 80);
alter table public.habits add constraint habits_id_owner_unique unique(id,user_id);
create table public.habit_logs (
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
 habit_id uuid not null,
 log_date date not null default current_date,
 created_at timestamptz not null default now(),
 foreign key(habit_id,user_id) references public.habits(id,user_id) on delete cascade,
 unique(habit_id,log_date)
);
create table public.debts (
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
 title text not null check(char_length(trim(title)) between 1 and 200),
 cents bigint not null check(cents>0),
 paid_cents bigint not null default 0 check(paid_cents>=0 and paid_cents<=cents),
 created_at timestamptz not null default now()
);
alter table public.habit_logs enable row level security;
alter table public.debts enable row level security;
create policy owner_access on public.habit_logs for all to authenticated using ((select auth.uid())=user_id) with check ((select auth.uid())=user_id);
create policy owner_access on public.debts for all to authenticated using ((select auth.uid())=user_id) with check ((select auth.uid())=user_id);
grant select,insert,update,delete on public.habit_logs,public.debts to authenticated;
create index habit_logs_owner_idx on public.habit_logs(user_id);
create index debts_owner_idx on public.debts(user_id);