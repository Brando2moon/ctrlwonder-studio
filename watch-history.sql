-- Public studio videos and private, account-linked playback history.
begin;
create table public.ctrlwonder_video_catalog (
 video_id text primary key check(video_id ~ '^[a-z0-9][a-z0-9-]{0,79}$'),
 title text not null check(length(btrim(title)) between 1 and 160),
 description text not null default '' check(length(description)<=2000),
 media_url text not null check(media_url like 'https://%'),
 poster_url text check(poster_url is null or poster_url like 'https://%'),
 published boolean not null default false,
 published_at timestamptz not null default now()
);
alter table public.ctrlwonder_video_catalog enable row level security;
revoke all on public.ctrlwonder_video_catalog from public,anon,authenticated;
grant select on public.ctrlwonder_video_catalog to anon,authenticated;
grant select,insert,update,delete on public.ctrlwonder_video_catalog to service_role;
create policy public_published_videos on public.ctrlwonder_video_catalog for select to anon,authenticated using(published);
create table public.ctrlwonder_watch_history (
 user_id uuid not null references auth.users(id) on delete cascade,
 video_id text not null references public.ctrlwonder_video_catalog(video_id) on delete cascade,
 position_seconds integer not null check(position_seconds>=0),
 duration_seconds integer not null check(duration_seconds between 1 and 86400),
 completed boolean not null default false,
 last_watched_at timestamptz not null default now(),
 primary key(user_id,video_id),
 check(position_seconds<=duration_seconds)
);
alter table public.ctrlwonder_watch_history enable row level security;
revoke all on public.ctrlwonder_watch_history from public,anon,authenticated;
grant select on public.ctrlwonder_watch_history to authenticated;
grant insert(user_id,video_id,position_seconds,duration_seconds,completed,last_watched_at) on public.ctrlwonder_watch_history to authenticated;
grant update(position_seconds,duration_seconds,completed,last_watched_at) on public.ctrlwonder_watch_history to authenticated;
create policy watch_own_select on public.ctrlwonder_watch_history for select to authenticated using((select auth.uid())=user_id and not coalesce((select auth.jwt()->>'is_anonymous')::boolean,false));
create policy watch_own_insert on public.ctrlwonder_watch_history for insert to authenticated with check((select auth.uid())=user_id and not coalesce((select auth.jwt()->>'is_anonymous')::boolean,false) and exists(select 1 from public.ctrlwonder_video_catalog v where v.video_id=ctrlwonder_watch_history.video_id and v.published));
create policy watch_own_update on public.ctrlwonder_watch_history for update to authenticated using((select auth.uid())=user_id and not coalesce((select auth.jwt()->>'is_anonymous')::boolean,false)) with check((select auth.uid())=user_id and not coalesce((select auth.jwt()->>'is_anonymous')::boolean,false) and exists(select 1 from public.ctrlwonder_video_catalog v where v.video_id=ctrlwonder_watch_history.video_id and v.published));
create index ctrlwonder_watch_history_recent_idx on public.ctrlwonder_watch_history(user_id,last_watched_at desc);
create function public.ctrlwonder_record_watch(p_video_id text,p_position_seconds integer,p_duration_seconds integer,p_completed boolean) returns void language sql security invoker set search_path='' as $$
 insert into public.ctrlwonder_watch_history as h(user_id,video_id,position_seconds,duration_seconds,completed,last_watched_at)
 values((select auth.uid()),p_video_id,p_position_seconds,p_duration_seconds,p_completed,now())
 on conflict(user_id,video_id) do update set position_seconds=excluded.position_seconds,duration_seconds=excluded.duration_seconds,completed=h.completed or excluded.completed,last_watched_at=excluded.last_watched_at;
$$;
revoke execute on function public.ctrlwonder_record_watch(text,integer,integer,boolean) from public,anon;
grant execute on function public.ctrlwonder_record_watch(text,integer,integer,boolean) to authenticated;
commit;
