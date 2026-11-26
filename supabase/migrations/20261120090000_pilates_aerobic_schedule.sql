-- =============================================================================
-- RECOMP · Migration 16 · Thursday = Mat Pilates, Saturday = Aerobic / Senam BL
-- -----------------------------------------------------------------------------
-- Revised 12-week training program (owner request):
--   Mon Lower Body · Tue Walking · Wed Upper Body + Core ·
--   Thu Intermediate Mat Pilates + Mobility · Fri Full Body + Core ·
--   Sat Aerobic / Senam BL (walking is an allowed alternative) · Sun Rest.
--
-- 1. Constraints are loosened ADDITIVELY (nothing existing becomes invalid):
--    program_days / workout_sessions accept 'pilates', program_days accepts
--    'aerobic' (with a cardio target, like walking), exercise_library accepts
--    the category 'pilates'.
-- 2. program_days: Thursday → 'pilates', Saturday → 'aerobic' (weeks 1–12) and
--    new, gradually increasing session targets for Tuesday walking and Saturday
--    cardio. The columns keep their old names (walking_target_*_minutes) but
--    now hold the session target of any cardio day.
-- 3. walking_activities.intensity (optional talk-test level) and the
--    scheduled-walk check now also accepts the Saturday cardio day, so a
--    Saturday walk can stand in for aerobic.
-- 4. aerobic_sessions  — one log per Saturday (+ extra sessions), with category
--                        (Senam BL / Aerobic), duration, perceived intensity.
--    cardio_videos     — the owner's own saved videos (never invented here).
--    Both: owner-only RLS, same validation style as walking.
-- 5. start_workout_session also starts a Pilates session (it is run by the same
--    workout engine as strength); the "next workout" rule covers Pilates too.
--
-- No row of workout history, walking, measurements or photos is changed.
-- Safe to re-run. Run after migrations 1–15.
-- =============================================================================

begin;

-- 1. Constraints (additive) -----------------------------------------------------
alter table public.program_days drop constraint if exists program_days_activity_type_check;
alter table public.program_days add constraint program_days_activity_type_check check (
  activity_type in ('lower_body', 'walking', 'upper_body_core', 'recovery', 'full_body_core', 'pilates', 'aerobic', 'rest')
);

alter table public.program_days drop constraint if exists program_days_walking_targets;
alter table public.program_days add constraint program_days_walking_targets check (
  (activity_type in ('walking', 'aerobic')
    and walking_target_min_minutes is not null
    and walking_target_max_minutes >= walking_target_min_minutes)
  or (activity_type not in ('walking', 'aerobic')
    and walking_target_min_minutes is null
    and walking_target_max_minutes is null)
);

alter table public.workout_sessions drop constraint if exists workout_sessions_activity_type_check;
alter table public.workout_sessions add constraint workout_sessions_activity_type_check check (
  activity_type in ('lower_body', 'upper_body_core', 'full_body_core', 'recovery', 'pilates')
);

alter table public.exercise_library drop constraint if exists exercise_library_category_check;
alter table public.exercise_library add constraint exercise_library_category_check check (
  category in ('lower_body', 'upper_body', 'core', 'full_body', 'mobility', 'pilates')
);

-- 2. Schedule + session targets ---------------------------------------------------
update public.program_days set activity_type = 'pilates'
where day_of_week = 4 and activity_type in ('recovery', 'pilates');

-- Targets are SESSION targets (minutes), not video lengths. They grow gradually.
update public.program_days set
  activity_type = case when day_of_week = 6 then 'aerobic' else 'walking' end,
  walking_target_min_minutes = case
    when day_of_week = 2 then case when week_number <= 2 then 25 when week_number <= 8 then 25 else 30 end
    else case when week_number <= 2 then 20 when week_number <= 8 then 20 else 25 end end,
  walking_target_max_minutes = case
    when day_of_week = 2 then case when week_number <= 2 then 30 else 35 end
    else case when week_number <= 2 then 25 else 30 end end
where day_of_week in (2, 6);

comment on table public.program_days is
  'Fixed 12-week schedule (Mon Lower, Tue Walking, Wed Upper/Core, Thu Mat Pilates, Fri Full/Core, Sat Aerobic, Sun Rest). walking_target_*_minutes = session target of the cardio days (walking AND aerobic).';

-- 3. Walking: intensity + Saturday alternative -------------------------------------
alter table public.walking_activities add column if not exists intensity text;
alter table public.walking_activities drop constraint if exists walking_intensity_check;
alter table public.walking_activities add constraint walking_intensity_check
  check (intensity is null or intensity in ('light', 'moderate', 'vigorous'));
comment on column public.walking_activities.intensity is
  'Optional perceived intensity by the talk test: light / moderate / vigorous. NULL = not recorded.';

create or replace function public.walking_activities_validate()
returns trigger
language plpgsql
security invoker            -- program lookup runs with the caller's RLS
set search_path = ''
as $$
begin
  if new.activity_date > public.recomp_today() then
    raise exception 'walk_in_future' using errcode = '23514';
  end if;
  -- A scheduled walk is the Tuesday walk, or the Saturday cardio day (walking is an allowed alternative).
  if new.scheduled_date is not null and not exists (
    select 1
    from public.user_programs p
    join public.program_days d
      on d.week_number = (new.scheduled_date - p.start_date) / 7 + 1
     and d.day_of_week = extract(isodow from new.scheduled_date)::int
    where p.user_id = new.user_id
      and new.scheduled_date between p.start_date and p.end_date
      and d.activity_type in ('walking', 'aerobic')
  ) then
    raise exception 'not_a_program_walk' using errcode = '23514';
  end if;
  return new;
end;
$$;

-- 4. Aerobic sessions ----------------------------------------------------------------
create table if not exists public.aerobic_sessions (
  id               uuid primary key default gen_random_uuid(),
  user_id          uuid not null references auth.users (id) on delete cascade,
  -- Program Saturday this log counts for; NULL = an additional session.
  scheduled_date   date,
  -- Date it was actually done (Asia/Jakarta).
  activity_date    date not null,
  category         text not null check (category in ('senam_bl', 'aerobic')),
  duration_minutes smallint not null check (duration_minutes between 1 and 300),
  -- Talk test: light = can talk or sing · moderate = can talk, breathing faster · vigorous = a few words per breath.
  intensity        text not null check (intensity in ('light', 'moderate', 'vigorous')),
  rpe              smallint check (rpe between 1 and 10),
  low_impact       boolean not null default false,
  video_title      text check (video_title is null or length(video_title) <= 150),
  video_url        text check (video_url is null or (length(video_url) <= 300 and video_url ~ '^https://')),
  notes            text check (notes is null or length(notes) <= 500),
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now(),
  constraint aerobic_scheduled_is_saturday
    check (scheduled_date is null or extract(isodow from scheduled_date) = 6),
  constraint aerobic_not_before_scheduled_week
    check (scheduled_date is null or activity_date >= scheduled_date - (extract(isodow from scheduled_date)::int - 1))
);

create unique index if not exists aerobic_one_log_per_scheduled_day_idx
  on public.aerobic_sessions (user_id, scheduled_date) where scheduled_date is not null;
create index if not exists aerobic_sessions_user_date_idx on public.aerobic_sessions (user_id, activity_date desc);

create or replace function public.aerobic_sessions_validate()
returns trigger
language plpgsql
security invoker
set search_path = ''
as $$
begin
  if new.activity_date > public.recomp_today() then
    raise exception 'session_in_future' using errcode = '23514';
  end if;
  if new.scheduled_date is not null and not exists (
    select 1
    from public.user_programs p
    join public.program_days d
      on d.week_number = (new.scheduled_date - p.start_date) / 7 + 1
     and d.day_of_week = extract(isodow from new.scheduled_date)::int
    where p.user_id = new.user_id
      and new.scheduled_date between p.start_date and p.end_date
      and d.activity_type = 'aerobic'
  ) then
    raise exception 'not_a_program_aerobic_day' using errcode = '23514';
  end if;
  return new;
end;
$$;

drop trigger if exists aerobic_sessions_validate on public.aerobic_sessions;
create trigger aerobic_sessions_validate
  before insert or update on public.aerobic_sessions
  for each row execute function public.aerobic_sessions_validate();
drop trigger if exists set_updated_at on public.aerobic_sessions;
create trigger set_updated_at before update on public.aerobic_sessions
  for each row execute function public.set_updated_at();

-- The owner's own saved videos. This migration never inserts one: no video URL is invented.
create table if not exists public.cardio_videos (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references auth.users (id) on delete cascade,
  category    text not null check (category in ('senam_bl', 'aerobic')),
  title       text not null check (length(btrim(title)) between 1 and 150),
  channel     text check (channel is null or length(channel) <= 100),
  url         text not null check (url ~ '^https://(www\.|m\.)?(youtube\.com/(watch\?v=|shorts/|embed/)|youtu\.be/)[A-Za-z0-9_-]{11}'
                                   and length(url) <= 300),
  created_at  timestamptz not null default now(),
  unique (user_id, url)
);
create index if not exists cardio_videos_user_idx on public.cardio_videos (user_id, category);

-- Owner-only access (same model as every other personal table).
alter table public.aerobic_sessions enable row level security;
alter table public.cardio_videos enable row level security;
revoke all on table public.aerobic_sessions, public.cardio_videos from anon, authenticated;
grant select, insert, update, delete on table public.aerobic_sessions, public.cardio_videos to authenticated;

do $$
declare t text;
begin
  foreach t in array array['aerobic_sessions', 'cardio_videos'] loop
    execute format('drop policy if exists %I on public.%I', t || ': select own', t);
    execute format('drop policy if exists %I on public.%I', t || ': insert own', t);
    execute format('drop policy if exists %I on public.%I', t || ': update own', t);
    execute format('drop policy if exists %I on public.%I', t || ': delete own', t);
    execute format('create policy %I on public.%I for select to authenticated using ((select auth.uid()) = user_id)', t || ': select own', t);
    execute format('create policy %I on public.%I for insert to authenticated with check ((select auth.uid()) = user_id)', t || ': insert own', t);
    execute format('create policy %I on public.%I for update to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id)', t || ': update own', t);
    execute format('create policy %I on public.%I for delete to authenticated using ((select auth.uid()) = user_id)', t || ': delete own', t);
  end loop;
end;
$$;

-- 5. start_workout_session: strength AND Mat Pilates (same body as migration 14 otherwise) --------
create or replace function public.start_workout_session(p_program_id uuid, p_scheduled_date date)
returns table (out_session_id uuid, out_created boolean)
language plpgsql
security invoker            -- runs as the caller: RLS applies to every statement
set search_path = ''
as $$
declare
  v_uid      uuid := auth.uid();
  v_today    date := public.recomp_today();
  v_start    date;
  v_end      date;
  v_week     int;
  v_dow      int;
  v_activity text;
  v_session  uuid;
begin
  if v_uid is null then
    raise exception 'not_authenticated' using errcode = '42501';
  end if;
  if p_scheduled_date is null then
    raise exception 'invalid_date';
  end if;

  -- One active session per user: return it instead of creating another.
  select s.id into v_session
  from public.workout_sessions s
  where s.user_id = v_uid and s.status in ('in_progress', 'interrupted')
  limit 1;
  if found then
    return query select v_session, false;
    return;
  end if;

  select p.start_date, p.end_date into v_start, v_end
  from public.user_programs p
  where p.id = p_program_id and p.user_id = v_uid and p.status = 'active';
  if not found then
    raise exception 'program_not_active';
  end if;
  if p_scheduled_date < v_start or p_scheduled_date > v_end then
    raise exception 'outside_program';
  end if;
  -- Early start: only the NEXT workout (strength or Mat Pilates). Refused while a
  -- workout scheduled from today up to the requested day is still open, so
  -- workouts are done in order (adaptive progression relies on it).
  if p_scheduled_date > v_today and exists (
    select 1
    from generate_series(greatest(v_today, v_start), p_scheduled_date - 1, interval '1 day') as g(d)
    join public.program_days pd
      on pd.week_number = (g.d::date - v_start) / 7 + 1
     and pd.day_of_week = extract(isodow from g.d)::int
    where pd.activity_type in ('lower_body', 'upper_body_core', 'full_body_core', 'pilates')
      and not exists (
        select 1 from public.workout_sessions s
        where s.user_id = v_uid and s.scheduled_date = g.d::date
          and s.activity_type = pd.activity_type and s.status = 'completed'
      )
  ) then
    raise exception 'not_yet_scheduled';
  end if;

  v_week := (p_scheduled_date - v_start) / 7 + 1;
  v_dow  := extract(isodow from p_scheduled_date)::int;

  select d.activity_type into v_activity
  from public.program_days d
  where d.week_number = v_week and d.day_of_week = v_dow;
  if v_activity is null or v_activity not in ('lower_body', 'upper_body_core', 'full_body_core', 'pilates') then
    raise exception 'not_a_workout_day';
  end if;

  if exists (
    select 1 from public.workout_sessions s
    where s.user_id = v_uid and s.scheduled_date = p_scheduled_date
      and s.activity_type = v_activity and s.status = 'completed'
  ) then
    raise exception 'already_completed';
  end if;

  begin
    insert into public.workout_sessions (user_id, program_id, scheduled_date, week_number, day_of_week, activity_type)
    values (v_uid, p_program_id, p_scheduled_date, v_week, v_dow, v_activity)
    returning id into v_session;
  exception when unique_violation then
    -- Lost a race with a concurrent start (double click / second device).
    select s.id into v_session
    from public.workout_sessions s
    where s.user_id = v_uid and s.status in ('in_progress', 'interrupted')
    limit 1;
    return query select v_session, false;
    return;
  end;

  -- Snapshot the SCHEDULED week/day prescription (program overrides → library
  -- defaults), plus the user's accumulated adjustments for this exercise and
  -- workout type, clamped to each exercise's safe range.
  insert into public.workout_exercises (
    session_id, user_id, program_exercise_id, exercise_id, adjustment_id, order_index, exercise_name_snapshot,
    measure_type, side_mode, prescribed_sets, prescribed_target,
    tempo_eccentric_s, tempo_pause_s, tempo_concentric_s, rest_seconds
  )
  select
    v_session, v_uid, pe.id, e.id, adj.last_id, pe.order_index, e.name,
    e.measure_type, e.side_mode,
    least(greatest(pe.sets + coalesce(adj.sets_offset, 0), 1),
          greatest(least(pe.sets + e.max_extra_sets, 4), pe.sets)),
    least(greatest(pe.target_min + coalesce(adj.target_offset, 0),
                   least(pe.target_min, greatest(pe.target_min - e.regression_room,
                                                 case when e.measure_type = 'seconds' then 10 else 4 end))),
          greatest(pe.target_max, pe.target_min + e.progression_headroom)),
    coalesce(pe.tempo_eccentric_s, e.tempo_eccentric_s),
    coalesce(pe.tempo_pause_s, e.tempo_pause_s),
    coalesce(pe.tempo_concentric_s, e.tempo_concentric_s),
    coalesce(pe.rest_seconds, e.default_rest_seconds)
  from public.program_exercises pe
  join public.exercise_library e on e.id = pe.exercise_id
  left join lateral (
    select sum(a.new_target - a.previous_target)::int as target_offset,
           sum(a.new_sets - a.previous_sets)::int     as sets_offset,
           (array_agg(a.id order by a.created_at desc))[1] as last_id
    from public.adaptive_adjustments a
    where a.user_id = v_uid and a.exercise_id = pe.exercise_id
      and a.activity_type = v_activity and a.effective_from <= v_today
      and e.progression_step > 0
  ) adj on true
  where pe.week_number = v_week and pe.day_of_week = v_dow
  order by pe.order_index;

  insert into public.workout_session_state (session_id, user_id) values (v_session, v_uid);

  return query select v_session, true;
end;
$$;

revoke all on function public.start_workout_session(uuid, date) from public, anon;
grant execute on function public.start_workout_session(uuid, date) to authenticated;

-- Sanity checks -----------------------------------------------------------------------------
do $$
begin
  if (select count(*) from public.program_days where day_of_week = 4 and activity_type <> 'pilates') > 0 then
    raise exception 'every Thursday must be pilates';
  end if;
  if (select count(*) from public.program_days where day_of_week = 6 and activity_type <> 'aerobic') > 0 then
    raise exception 'every Saturday must be aerobic';
  end if;
  if (select count(*) from public.program_days where day_of_week = 2 and activity_type <> 'walking') > 0 then
    raise exception 'every Tuesday must stay walking';
  end if;
  if (select count(*) from public.program_days) <> 84 then
    raise exception 'program_days must stay 84 rows';
  end if;
end;
$$;

commit;
