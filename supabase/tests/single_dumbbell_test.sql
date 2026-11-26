-- =============================================================================
-- RECOMP · Single-dumbbell program test (migration 15)
-- -----------------------------------------------------------------------------
-- Run AFTER all migrations (1–17), in Supabase → SQL Editor. Everything is
-- ROLLED BACK at the end. Success = "ALL SINGLE-DUMBBELL TESTS PASSED (changes rolled back)".
--
-- Starts every strength day of weeks 1–3 (as catch-ups, "today" is frozen at the
-- Sunday of week 3) and checks what the workout engine would actually receive:
-- exercises, order, sets, targets, tempo, rest, unilateral / timed modes,
-- and that week 1 → 2 → 3 progress as designed.
-- =============================================================================

begin;

create or replace function public.recomp_today() returns date
language sql stable set search_path = '' as $$ select date '2026-11-29' $$;

insert into auth.users (id, email) values
  ('00000000-0000-4000-8000-0000000000d1', 'single-dumbbell-test@example.invalid');
insert into public.user_programs (id, user_id, start_date) values
  ('00000000-0000-4000-8000-0000000000d2', '00000000-0000-4000-8000-0000000000d1', date '2026-11-09');

set local role authenticated;
select set_config('request.jwt.claims',
  '{"sub":"00000000-0000-4000-8000-0000000000d1","role":"authenticated"}', true);

do $$
declare
  p constant uuid := '00000000-0000-4000-8000-0000000000d2';
  d date; sid uuid; n int;
  w1 int; w2 int; w3 int;
begin
  -- Every strength day of weeks 1–3: right size, one-dumbbell equipment, ranges respected.
  foreach d in array array[date '2026-11-09', date '2026-11-11', date '2026-11-13',
                           date '2026-11-16', date '2026-11-18', date '2026-11-20',
                           date '2026-11-23', date '2026-11-25', date '2026-11-27'] loop
    select out_session_id into sid from public.start_workout_session(p, d);
    select count(*) into n from public.workout_exercises where session_id = sid;
    if n <> (case extract(isodow from d)::int when 1 then 5 else 7 end) then
      raise exception 'SINGLE-DUMBBELL TEST FAILED: % has % exercises', d, n;
    end if;
    if exists (select 1 from public.workout_exercises we join public.exercise_library e on e.id = we.exercise_id
               where we.session_id = sid and e.id in ('dumbbell-glute-bridge', 'dumbbell-reverse-lunge', 'dumbbell-calf-raise',
                     'shoulder-press', 'bicep-curl', 'lateral-raise', 'bent-over-row', 'dumbbell-sumo-squat', 'sumo-squat')) then
      raise exception 'SINGLE-DUMBBELL TEST FAILED: % uses an exercise that needs two dumbbells', d;
    end if;
    if exists (select 1 from public.workout_exercises we
               where we.session_id = sid and (we.prescribed_sets not between 2 and 3 or we.rest_seconds not between 60 and 90)) then
      raise exception 'SINGLE-DUMBBELL TEST FAILED: % has a set count outside 2–3 or rest outside 60–90 s', d;
    end if;
    update public.workout_sessions set status = 'stopped', performed_at = now(), completed_at = now() where id = sid;
  end loop;

  -- Monday: goblet squat 4-1-1 → week 3 adds the 2 s pause at the bottom; lunge and single-leg RDL slow to 4 s lowering.
  select prescribed_target into w1 from public.workout_exercises we join public.workout_sessions s on s.id = we.session_id
    where s.scheduled_date = date '2026-11-09' and we.exercise_id = 'goblet-squat';
  select prescribed_target into w2 from public.workout_exercises we join public.workout_sessions s on s.id = we.session_id
    where s.scheduled_date = date '2026-11-16' and we.exercise_id = 'goblet-squat';
  select prescribed_target into w3 from public.workout_exercises we join public.workout_sessions s on s.id = we.session_id
    where s.scheduled_date = date '2026-11-23' and we.exercise_id = 'goblet-squat';
  if w1 <> 12 or w2 <> 14 or w3 <> 14 then
    raise exception 'SINGLE-DUMBBELL TEST FAILED: goblet squat reps W1/W2/W3 = %/%/% (expected 12/14/14)', w1, w2, w3;
  end if;

  if not exists (select 1 from public.workout_exercises we join public.workout_sessions s on s.id = we.session_id
                 where s.scheduled_date = date '2026-11-09' and we.exercise_id = 'goblet-squat'
                   and (we.tempo_eccentric_s, we.tempo_pause_s, we.tempo_concentric_s) = (4, 1, 1))
     or not exists (select 1 from public.workout_exercises we join public.workout_sessions s on s.id = we.session_id
                    where s.scheduled_date = date '2026-11-23' and we.exercise_id = 'goblet-squat'
                      and (we.tempo_eccentric_s, we.tempo_pause_s, we.tempo_concentric_s) = (4, 2, 1)) then
    raise exception 'SINGLE-DUMBBELL TEST FAILED: goblet squat tempo should be 4-1-1 in week 1 and 4-2-1 in week 3';
  end if;

  if not exists (select 1 from public.workout_exercises we join public.workout_sessions s on s.id = we.session_id
                 where s.scheduled_date = date '2026-11-23' and we.exercise_id in ('reverse-lunge', 'single-leg-romanian-deadlift')
                   and we.tempo_eccentric_s = 4 and we.side_mode = 'per_side' having count(*) = 2) then
    raise exception 'SINGLE-DUMBBELL TEST FAILED: week 3 lunge and single-leg RDL must lower for 4 s, one side at a time';
  end if;

  -- Wednesday: side plank is a timed hold done on each side; dead bug keeps its controlled library tempo.
  if not exists (select 1 from public.workout_exercises we join public.workout_sessions s on s.id = we.session_id
                 where s.scheduled_date = date '2026-11-11' and we.exercise_id = 'side-plank' and we.order_index = 7
                   and we.measure_type = 'seconds' and we.side_mode = 'per_side' and we.prescribed_target = 20
                   and we.tempo_eccentric_s is null) then
    raise exception 'SINGLE-DUMBBELL TEST FAILED: week 1 side plank should be a 20 s hold per side without a tempo';
  end if;
  if not exists (select 1 from public.workout_exercises we join public.workout_sessions s on s.id = we.session_id
                 where s.scheduled_date = date '2026-11-18' and we.exercise_id = 'side-plank' and we.prescribed_target = 20
                   and we.prescribed_sets = 3)
     or not exists (select 1 from public.workout_exercises we join public.workout_sessions s on s.id = we.session_id
                    where s.scheduled_date = date '2026-11-25' and we.exercise_id = 'side-plank' and we.prescribed_target = 25) then
    raise exception 'SINGLE-DUMBBELL TEST FAILED: side plank should be 2×20 s, then 3×20 s (a set, not seconds), then 25 s in week 3';
  end if;
  if not exists (select 1 from public.workout_exercises we join public.workout_sessions s on s.id = we.session_id
                 where s.scheduled_date = date '2026-11-11' and we.exercise_id = 'dead-bug' and we.side_mode = 'per_side'
                   and (we.tempo_eccentric_s, we.tempo_pause_s, we.tempo_concentric_s) = (2, 1, 2)) then
    raise exception 'SINGLE-DUMBBELL TEST FAILED: dead bug should be per side with its controlled 2-1-2 tempo';
  end if;
  if not exists (select 1 from public.workout_exercises we join public.workout_sessions s on s.id = we.session_id
                 where s.scheduled_date = date '2026-11-25' and we.exercise_id = 'one-arm-bicep-curl'
                   and (we.tempo_eccentric_s, we.tempo_pause_s, we.tempo_concentric_s) = (2, 2, 2)) then
    raise exception 'SINGLE-DUMBBELL TEST FAILED: week 3 curl should pause 2 s at the top (2-2-2)';
  end if;

  -- Friday: push-up range, Russian twist per side, plank 30 s → 35 s.
  if not exists (select 1 from public.workout_exercises we join public.workout_sessions s on s.id = we.session_id
                 where s.scheduled_date = date '2026-11-13' and we.exercise_id = 'push-up' and we.prescribed_target = 8
                   and (we.tempo_eccentric_s, we.tempo_pause_s, we.tempo_concentric_s) = (3, 1, 1))
     or not exists (select 1 from public.workout_exercises we join public.workout_sessions s on s.id = we.session_id
                    where s.scheduled_date = date '2026-11-13' and we.exercise_id = 'weighted-russian-twist' and we.side_mode = 'per_side')
     or not exists (select 1 from public.workout_exercises we join public.workout_sessions s on s.id = we.session_id
                    where s.scheduled_date = date '2026-11-13' and we.exercise_id = 'plank' and we.prescribed_target = 30)
     or not exists (select 1 from public.workout_exercises we join public.workout_sessions s on s.id = we.session_id
                    where s.scheduled_date = date '2026-11-27' and we.exercise_id = 'plank' and we.prescribed_target = 35) then
    raise exception 'SINGLE-DUMBBELL TEST FAILED: Friday push-up / Russian twist / plank prescriptions are wrong';
  end if;

  -- The weekly schedule of the revised program.
  if (select string_agg(activity_type, ',' order by day_of_week) from public.program_days where week_number = 2)
     <> 'lower_body,walking,upper_body_core,pilates,full_body_core,aerobic,rest' then
    raise exception 'SINGLE-DUMBBELL TEST FAILED: the weekly schedule is not Mon lower · Tue walking · Wed upper · Thu pilates · Fri full · Sat aerobic · Sun rest';
  end if;
end;
$$;

reset role;
rollback;

select 'ALL SINGLE-DUMBBELL TESTS PASSED (changes rolled back)' as result;
