-- CTRL Wonder Studio customer accounts, authenticated voting, and order history.
-- New tables only; does not modify the catalog, analytics, or existing admin policies.
-- Requires email/password auth with email verification and a permitted account.html redirect.
begin;
create table public.ctrlwonder_customer_profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null check (length(btrim(display_name)) between 1 and 60),
  created_at timestamptz not null default now()
);
alter table public.ctrlwonder_customer_profiles enable row level security;
revoke all on public.ctrlwonder_customer_profiles from public, anon, authenticated;
grant select on public.ctrlwonder_customer_profiles to authenticated;
grant insert (user_id,display_name) on public.ctrlwonder_customer_profiles to authenticated;
grant update (display_name) on public.ctrlwonder_customer_profiles to authenticated;
create policy own_profile_select on public.ctrlwonder_customer_profiles for select to authenticated using ((select auth.uid())=user_id and not coalesce((select auth.jwt()->>'is_anonymous')::boolean,false));
create policy own_profile_insert on public.ctrlwonder_customer_profiles for insert to authenticated with check ((select auth.uid())=user_id and not coalesce((select auth.jwt()->>'is_anonymous')::boolean,false));
create policy own_profile_update on public.ctrlwonder_customer_profiles for update to authenticated using ((select auth.uid())=user_id and not coalesce((select auth.jwt()->>'is_anonymous')::boolean,false)) with check ((select auth.uid())=user_id and not coalesce((select auth.jwt()->>'is_anonymous')::boolean,false));

create table public.ctrlwonder_member_vote_totals (
  poll_key text not null,
  choice text not null,
  votes bigint not null default 0 check (votes>=0),
  primary key(poll_key,choice)
);
insert into public.ctrlwonder_member_vote_totals(poll_key,choice) values ('founding-ability-v1','kinetic_command'),('founding-ability-v1','gravity_forge');
alter table public.ctrlwonder_member_vote_totals enable row level security;
revoke all on public.ctrlwonder_member_vote_totals from public, anon, authenticated;
grant select on public.ctrlwonder_member_vote_totals to anon, authenticated;
create policy public_totals_read on public.ctrlwonder_member_vote_totals for select to anon, authenticated using (true);

create table public.ctrlwonder_member_votes (
  poll_key text not null,
  choice text not null,
  voter_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key(poll_key,voter_id),
  foreign key (poll_key,choice) references public.ctrlwonder_member_vote_totals(poll_key,choice)
);
alter table public.ctrlwonder_member_votes enable row level security;
revoke all on public.ctrlwonder_member_votes from public, anon, authenticated;
grant select on public.ctrlwonder_member_votes to authenticated;
grant insert (poll_key,choice,voter_id) on public.ctrlwonder_member_votes to authenticated;
create policy own_vote_read on public.ctrlwonder_member_votes for select to authenticated using ((select auth.uid())=voter_id and not coalesce((select auth.jwt()->>'is_anonymous')::boolean,false));
create policy own_vote_insert on public.ctrlwonder_member_votes for insert to authenticated with check ((select auth.uid())=voter_id and not coalesce((select auth.jwt()->>'is_anonymous')::boolean,false) and poll_key='founding-ability-v1' and choice in ('kinetic_command','gravity_forge'));
create index ctrlwonder_member_votes_voter_idx on public.ctrlwonder_member_votes(voter_id,created_at desc);
-- Only the trigger can increment the public tally. Voter identities are never public.
create schema ctrlwonder_private;
revoke all on schema ctrlwonder_private from public, anon, authenticated;
create function ctrlwonder_private.increment_member_vote_tally() returns trigger language plpgsql security definer set search_path='' as $$
begin
  if (select auth.uid()) is distinct from new.voter_id or (select auth.uid()) is null or coalesce((select auth.jwt()->>'is_anonymous')::boolean,false) then
    raise exception 'Verified member required' using errcode='42501';
  end if;
  update public.ctrlwonder_member_vote_totals set votes=votes+1 where poll_key=new.poll_key and choice=new.choice;
  if not found then raise exception 'Poll option unavailable'; end if;
  return new;
end;
$$;
revoke execute on function ctrlwonder_private.increment_member_vote_tally() from public, anon, authenticated;
create trigger ctrlwonder_count_member_vote after insert on public.ctrlwonder_member_votes for each row execute function ctrlwonder_private.increment_member_vote_tally();

create table public.ctrlwonder_customer_orders (
  id uuid primary key default gen_random_uuid(),
  buyer_id uuid references auth.users(id) on delete set null,
  order_number text not null unique check(length(order_number) between 1 and 100),
  status text not null check(status in ('pending_payment','paid','submitted','in_production','shipped','delivered','canceled','refunded')),
  total_cents bigint not null check(total_cents>=0),
  currency text not null default 'USD' check(currency ~ '^[A-Z]{3}$'),
  item_summary jsonb not null default '[]'::jsonb check(jsonb_typeof(item_summary)='array'),
  created_at timestamptz not null default now()
);
alter table public.ctrlwonder_customer_orders enable row level security;
revoke all on public.ctrlwonder_customer_orders from public, anon, authenticated;
-- Order records can be created/updated by a trusted checkout/webhook backend only.
grant select on public.ctrlwonder_customer_orders to authenticated;
grant select, insert, update, delete on public.ctrlwonder_customer_orders to service_role;
create policy own_orders_read on public.ctrlwonder_customer_orders for select to authenticated using ((select auth.uid())=buyer_id and not coalesce((select auth.jwt()->>'is_anonymous')::boolean,false));
create index ctrlwonder_customer_orders_buyer_idx on public.ctrlwonder_customer_orders(buyer_id,created_at desc);
commit;
