-- =============================================================================
-- RECOMP · Early start test (migration 14, extended by 16 for Mat Pilates)
-- -----------------------------------------------------------------------------
-- Run AFTER all migrations (1–17), in Supabase → SQL Editor. Everything is
-- ROLLED BACK at the end. Success = "ALL EARLY START TESTS PASSED (changes rolled back)".
--
-- Program starts Monday 9 Nov 2026. "Today" is frozen at Thursday 12 Nov
-- (Mat Pilates day). Order of workouts: Pilates Thu 12 → Full Body Fri 13 → Lower Body Mon 16.
-- =============================================================================

begin;

create or replace function public.recomp_today() returns date
language sql stable set search_path = '' as $$ select date '2026-11-12' $$;

insert into auth.users (id, email) values
  ('00000000-0000-4000-8000-0000000000e1', 'early-test@example.invalid');
insert into public.user_programs (id, user_id, start_date) values
  ('00000000-0000-4000-8000-0000000000e2', '00000000-0000-4000-8000-0000000000e1', date '2026-11-09');

set local role authenticated;
select set_config('request.jwt.claims',
  '{"sub":"00000000-0000-4000-8000-0000000000e1","role":"authenticated"}', true);

do $$
declare
  p constant uuid := '00000000-0000-4000-8000-0000000000e2';
  fri uuid; thu uuid; created boolean;
begin
  -- Monday 16 is far ahead (Pilates today and Friday 13 still open) → refused.
  begin
    perform public.start_workout_session(p, date '2026-11-16');
    raise exception 'EARLY START TEST FAILED: started a workout beyond the next one';
  exception when raise_exception then
    if sqlerrm <> 'not_yet_scheduled' then raise; end if;
  end;

  -- Friday 13 may not jump the queue while today's Mat Pilates session is still open.
  begin
    perform public.start_workout_session(p, date '2026-11-13');
    raise exception 'EARLY START TEST FAILED: Friday started before today''s Pilates session was done';
  exception when raise_exception then
    if sqlerrm <> 'not_yet_scheduled' then raise; end if;
  end;

  -- Today's Pilates session is a workout of its own activity type; finish it.
  select out_session_id, out_created into thu, created from public.start_workout_session(p, date '2026-11-12');
  if not created or not exists (select 1 from public.workout_sessions where id = thu and activity_type = 'pilates' and day_of_week = 4) then
    raise exception 'EARLY START TEST FAILED: Thursday should start a pilates session';
  end if;
  if (select count(*) from public.workout_exercises where session_id = thu) not between 11 and 14 then
    raise exception 'EARLY START TEST FAILED: Pilates snapshot has the wrong number of exercises';
  end if;
  update public.workout_sessions set status = 'completed', completed_at = now(), performed_at = now() where id = thu;

  -- Friday 13 is now the next workout → allowed early, stored for its scheduled date.
  select out_session_id, out_created into fri, created from public.start_workout_session(p, date '2026-11-13');
  if not created then raise exception 'EARLY START TEST FAILED: next workout could not be started early'; end if;
  if not exists (select 1 from public.workout_sessions
                 where id = fri and scheduled_date = date '2026-11-13' and day_of_week = 5
                   and activity_type = 'full_body_core') then
    raise exception 'EARLY START TEST FAILED: early session not stored for its scheduled date';
  end if;
  if not exists (select 1 from public.workout_exercises where session_id = fri) then
    raise exception 'EARLY START TEST FAILED: early session has no exercise snapshot';
  end if;

  -- Finish Friday → Monday 16 becomes the next workout and may start early.
  update public.workout_sessions set status = 'completed', completed_at = now(), performed_at = now() where id = fri;
  select out_session_id, out_created into fri, created from public.start_workout_session(p, date '2026-11-16');
  if not created then raise exception 'EARLY START TEST FAILED: Monday not startable after Friday was completed'; end if;

  -- A rest/walking day is still never a workout.
  update public.workout_sessions set status = 'stopped' where id = fri;
  begin
    perform public.start_workout_session(p, date '2026-11-14');
    raise exception 'EARLY START TEST FAILED: started a rest day';
  exception when raise_exception then
    if sqlerrm not in ('not_a_workout_day', 'not_yet_scheduled') then raise; end if;
  end;
end $$;

reset role;
select 'ALL EARLY START TESTS PASSED (changes rolled back)' as result;
rollback;
