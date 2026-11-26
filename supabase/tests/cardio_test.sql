-- =============================================================================
-- RECOMP · Cardio test (migrations 16–17): Saturday aerobic, walking alternative,
--          saved videos, Mat Pilates sessions, owner-only access
-- -----------------------------------------------------------------------------
-- Run AFTER all migrations (1–17), in Supabase → SQL Editor. Everything is ROLLED
-- BACK at the end. Success = "ALL CARDIO TESTS PASSED (changes rolled back)".
-- Program starts Monday 9 Nov 2026; "today" is frozen at Saturday 21 Nov (week 2).
-- =============================================================================

begin;

create or replace function public.recomp_today() returns date
language sql stable set search_path = '' as $$ select date '2026-11-21' $$;

insert into auth.users (id, email) values
  ('00000000-0000-4000-8000-0000000000c1', 'cardio-a@example.invalid'),
  ('00000000-0000-4000-8000-0000000000c2', 'cardio-b@example.invalid');
insert into public.user_programs (id, user_id, start_date) values
  ('00000000-0000-4000-8000-0000000000c3', '00000000-0000-4000-8000-0000000000c1', date '2026-11-09');

-- ----------------------------------------------------------------------------- A
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-4000-8000-0000000000c1","role":"authenticated"}', true);

do $$
declare
  a constant uuid := '00000000-0000-4000-8000-0000000000c1';
  p constant uuid := '00000000-0000-4000-8000-0000000000c3';
  s uuid; created boolean; n int;
begin
  -- Saturday senam BL for week 1, done on the day.
  insert into public.aerobic_sessions (user_id, scheduled_date, activity_date, category, duration_minutes, intensity, rpe, video_title, video_url)
  values (a, date '2026-11-14', date '2026-11-14', 'senam_bl', 25, 'moderate', 6, 'Senam BL', 'https://www.youtube.com/watch?v=m3v3PN5bvZo');

  -- One log per scheduled Saturday.
  begin
    insert into public.aerobic_sessions (user_id, scheduled_date, activity_date, category, duration_minutes, intensity)
    values (a, date '2026-11-14', date '2026-11-14', 'aerobic', 20, 'light');
    raise exception 'CARDIO TEST FAILED: two logs for one scheduled Saturday';
  exception when unique_violation then null; end;

  -- An extra session (no scheduled day) is fine and never needs a Saturday.
  insert into public.aerobic_sessions (user_id, activity_date, category, duration_minutes, intensity, low_impact)
  values (a, date '2026-11-18', 'aerobic', 20, 'light', true);

  -- Catch-up: week 2's Saturday session logged on Saturday 21 is fine; week 1's logged later is fine too.
  insert into public.aerobic_sessions (user_id, scheduled_date, activity_date, category, duration_minutes, intensity)
  values (a, date '2026-11-21', date '2026-11-21', 'aerobic', 30, 'vigorous');

  -- Rules.
  begin insert into public.aerobic_sessions (user_id, scheduled_date, activity_date, category, duration_minutes, intensity)
        values (a, date '2026-11-10', date '2026-11-10', 'aerobic', 20, 'light');
        raise exception 'CARDIO TEST FAILED: a Tuesday accepted as the aerobic day';
  exception when check_violation then null; end;
  begin insert into public.aerobic_sessions (user_id, scheduled_date, activity_date, category, duration_minutes, intensity)
        values (a, date '2026-11-07', date '2026-11-07', 'aerobic', 20, 'light');
        raise exception 'CARDIO TEST FAILED: a Saturday before the program accepted';
  exception when check_violation then null; end;
  begin insert into public.aerobic_sessions (user_id, activity_date, category, duration_minutes, intensity)
        values (a, date '2026-11-22', 'aerobic', 20, 'light');
        raise exception 'CARDIO TEST FAILED: a future session accepted';
  exception when check_violation then null; end;
  begin insert into public.aerobic_sessions (user_id, scheduled_date, activity_date, category, duration_minutes, intensity)
        values (a, date '2026-11-28', date '2026-11-20', 'aerobic', 20, 'light');
        raise exception 'CARDIO TEST FAILED: counted for a week that had not started';
  exception when check_violation then null; end;
  begin insert into public.aerobic_sessions (user_id, activity_date, category, duration_minutes, intensity)
        values (a, date '2026-11-18', 'yoga', 20, 'light');
        raise exception 'CARDIO TEST FAILED: unknown category accepted';
  exception when check_violation then null; end;
  begin insert into public.aerobic_sessions (user_id, activity_date, category, duration_minutes, intensity)
        values (a, date '2026-11-18', 'aerobic', 20, 'extreme');
        raise exception 'CARDIO TEST FAILED: unknown intensity accepted';
  exception when check_violation then null; end;
  begin insert into public.aerobic_sessions (user_id, activity_date, category, duration_minutes, intensity)
        values (a, date '2026-11-18', 'aerobic', 0, 'light');
        raise exception 'CARDIO TEST FAILED: zero minutes accepted';
  exception when check_violation then null; end;
  begin insert into public.aerobic_sessions (user_id, activity_date, category, duration_minutes, intensity, rpe)
        values (a, date '2026-11-18', 'aerobic', 20, 'light', 11);
        raise exception 'CARDIO TEST FAILED: RPE 11 accepted';
  exception when check_violation then null; end;
  begin insert into public.aerobic_sessions (user_id, activity_date, category, duration_minutes, intensity, video_url)
        values (a, date '2026-11-18', 'aerobic', 20, 'light', 'http://example.com/x');
        raise exception 'CARDIO TEST FAILED: insecure video URL accepted';
  exception when check_violation then null; end;

  -- Walking can stand in for Saturday's cardio: scheduled to a Saturday, with an optional intensity.
  insert into public.walking_activities (user_id, activity_date, scheduled_date, duration_minutes, distance_km, intensity)
  values (a, date '2026-11-21', date '2026-11-21', 30, 2.5, 'moderate');
  begin insert into public.walking_activities (user_id, activity_date, scheduled_date, duration_minutes, distance_km)
        values (a, date '2026-11-15', date '2026-11-15', 30, 2.5);
        raise exception 'CARDIO TEST FAILED: a Sunday accepted as a program walk';
  exception when check_violation then null; end;
  begin insert into public.walking_activities (user_id, activity_date, duration_minutes, distance_km, intensity)
        values (a, date '2026-11-18', 30, 2.5, 'brisk');
        raise exception 'CARDIO TEST FAILED: unknown walking intensity accepted';
  exception when check_violation then null; end;

  -- Saved videos: only real YouTube links; the migration never inserted any.
  select count(*) into n from public.cardio_videos;
  if n <> 0 then raise exception 'CARDIO TEST FAILED: videos were pre-filled (% rows)', n; end if;
  insert into public.cardio_videos (user_id, category, title, channel, url)
  values (a, 'senam_bl', 'My senam video', 'BodyFit by Bagus', 'https://www.youtube.com/watch?v=m3v3PN5bvZo');
  begin insert into public.cardio_videos (user_id, category, title, url) values (a, 'aerobic', 'x', 'https://example.com/watch?v=m3v3PN5bvZo');
        raise exception 'CARDIO TEST FAILED: non-YouTube video accepted';
  exception when check_violation then null; end;
  begin insert into public.cardio_videos (user_id, category, title, url) values (a, 'aerobic', 'x', 'http://www.youtube.com/watch?v=m3v3PN5bvZo');
        raise exception 'CARDIO TEST FAILED: insecure YouTube URL accepted';
  exception when check_violation then null; end;
  begin insert into public.cardio_videos (user_id, category, title, url) values (a, 'senam_bl', 'dup', 'https://www.youtube.com/watch?v=m3v3PN5bvZo');
        raise exception 'CARDIO TEST FAILED: duplicate video accepted';
  exception when unique_violation then null; end;

  -- A Mat Pilates session is an ordinary workout session of its own type (Thursday 12 Nov, a catch-up).
  select out_session_id, out_created into s, created from public.start_workout_session(p, date '2026-11-12');
  if not created or not exists (select 1 from public.workout_sessions where id = s and activity_type = 'pilates') then
    raise exception 'CARDIO TEST FAILED: Thursday did not start a pilates session';
  end if;
  if exists (select 1 from public.workout_exercises where session_id = s and prescribed_sets = 0) then
    raise exception 'CARDIO TEST FAILED: bad Pilates snapshot';
  end if;
  update public.workout_exercises set status = 'completed', completed_sets = prescribed_sets where session_id = s;
  update public.workout_sessions set status = 'completed', performed_at = now(), completed_at = now() where id = s;
  -- Feedback on a Pilates session is allowed but never adjusts anything.
  perform public.save_workout_feedback(s, 'just_right', false, null, null);
  if exists (select 1 from public.adaptive_adjustments) then
    raise exception 'CARDIO TEST FAILED: a Pilates session created an adaptive adjustment';
  end if;
end;
$$;

-- ----------------------------------------------------------------------------- B (another user)
select set_config('request.jwt.claims', '{"sub":"00000000-0000-4000-8000-0000000000c2","role":"authenticated"}', true);

do $$
declare b constant uuid := '00000000-0000-4000-8000-0000000000c2';
begin
  if (select count(*) from public.aerobic_sessions) <> 0 or (select count(*) from public.cardio_videos) <> 0 then
    raise exception 'CARDIO TEST FAILED: B can see A''s aerobic sessions or videos';
  end if;
  begin
    insert into public.aerobic_sessions (user_id, activity_date, category, duration_minutes, intensity)
    values ('00000000-0000-4000-8000-0000000000c1', date '2026-11-18', 'aerobic', 20, 'light');
    raise exception 'CARDIO TEST FAILED: B logged an aerobic session for A';
  exception when insufficient_privilege then null; end;
  begin
    insert into public.cardio_videos (user_id, category, title, url)
    values ('00000000-0000-4000-8000-0000000000c1', 'aerobic', 'x', 'https://www.youtube.com/watch?v=aaaaaaaaaaa');
    raise exception 'CARDIO TEST FAILED: B saved a video for A';
  exception when insufficient_privilege then null; end;
  update public.aerobic_sessions set duration_minutes = 1;
  delete from public.cardio_videos;
end;
$$;

reset role;
do $$
begin
  if (select count(*) from public.aerobic_sessions where duration_minutes = 1) <> 0 then
    raise exception 'CARDIO TEST FAILED: B changed A''s aerobic sessions';
  end if;
  if (select count(*) from public.cardio_videos) <> 1 then
    raise exception 'CARDIO TEST FAILED: B deleted A''s video';
  end if;
end;
$$;

-- anon cannot touch the new tables at all.
set local role anon;
do $$
begin
  begin perform count(*) from public.aerobic_sessions; raise exception 'CARDIO TEST FAILED: anon read aerobic_sessions';
  exception when insufficient_privilege then null; end;
  begin perform count(*) from public.cardio_videos; raise exception 'CARDIO TEST FAILED: anon read cardio_videos';
  exception when insufficient_privilege then null; end;
end;
$$;

reset role;
select 'ALL CARDIO TESTS PASSED (changes rolled back)' as result;
rollback;
