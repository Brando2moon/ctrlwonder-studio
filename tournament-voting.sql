-- CTRL Wonder Studio: founding community poll. Apply to the existing project after restoration.
-- No existing catalog or analytics tables are modified.
begin;
create table public.ctrlwonder_tournament_votes (
  poll_key text not null check (poll_key = 'founding-ability-v1'),
  choice text not null check (choice in ('kinetic_command', 'gravity_forge')),
  voter_id uuid not null,
  created_at timestamptz not null default now(),
  primary key (poll_key, voter_id)
);
alter table public.ctrlwonder_tournament_votes enable row level security;
revoke all on table public.ctrlwonder_tournament_votes from public, anon, authenticated;
grant select (poll_key, choice) on public.ctrlwonder_tournament_votes to anon, authenticated;
grant insert (poll_key, choice, voter_id) on public.ctrlwonder_tournament_votes to anon, authenticated;
create policy "read founding poll choices" on public.ctrlwonder_tournament_votes for select to anon, authenticated using (poll_key = 'founding-ability-v1');
create policy "cast a founding poll vote" on public.ctrlwonder_tournament_votes for insert to anon, authenticated with check (poll_key = 'founding-ability-v1' and choice in ('kinetic_command','gravity_forge'));
create index ctrlwonder_tournament_votes_choice_idx on public.ctrlwonder_tournament_votes(poll_key, choice);
create function public.ctrlwonder_tournament_results(p_poll_key text)
returns table(choice text, votes bigint)
language sql stable security invoker set search_path = '' as $$
  select v.choice, count(v.choice) as votes from public.ctrlwonder_tournament_votes v
  where v.poll_key = p_poll_key and v.poll_key = 'founding-ability-v1' group by v.choice order by v.choice;
$$;
revoke execute on function public.ctrlwonder_tournament_results(text) from public;
grant execute on function public.ctrlwonder_tournament_results(text) to anon, authenticated;
commit;
