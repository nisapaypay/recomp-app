-- RECOMP migration 14 — start the next workout early
--
-- Until now start_workout_session refused every future date. The owner asked
-- to be able to start the NEXT scheduled strength workout before its day
-- (e.g. Friday's on Thursday). The session is still recorded for its
-- scheduled date (performed_at = when it was actually done); the calendar
-- never shifts. Only the next one: a later workout is refused while an
-- earlier strength workout (from today on) is still open.
--
-- Replaces the function from migration 10 with an identical body except for
-- the future-date rule. No table or data changes. Safe to re-run.

begin;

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
  -- Early start: only the NEXT strength workout. Refused while a strength
  -- workout scheduled from today up to the requested day is still open, so
  -- workouts are done in order (adaptive progression relies on it).
  if p_scheduled_date > v_today and exists (
    select 1
    from generate_series(greatest(v_today, v_start), p_scheduled_date - 1, interval '1 day') as g(d)
    join public.program_days pd
      on pd.week_number = (g.d::date - v_start) / 7 + 1
     and pd.day_of_week = extract(isodow from g.d)::int
    where pd.activity_type in ('lower_body', 'upper_body_core', 'full_body_core')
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
  if v_activity is null or v_activity not in ('lower_body', 'upper_body_core', 'full_body_core') then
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

commit;
