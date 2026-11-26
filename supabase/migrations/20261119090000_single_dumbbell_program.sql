-- =============================================================================
-- RECOMP · Migration 15 · Weeks 1–3: single 3 kg dumbbell program
-- -----------------------------------------------------------------------------
-- Owner request: for the next 3 weeks the only equipment is ONE 3 kg dumbbell
-- plus bodyweight. Weeks 1–3 therefore get a new strength plan built on
-- unilateral work, tempo and controlled lowering, with a different progression
-- each week (adaptation → volume → difficulty). The weekly schedule itself
-- (Mon lower · Tue walking · Wed upper+core · Thu recovery · Fri full+core ·
-- Sat walking · Sun rest) was already correct and is NOT touched.
--
-- What this migration does
--   1. Adds 9 exercises to exercise_library (idempotent upsert).
--   2. Rewrites the Romanian-deadlift wording for ONE dumbbell held with both hands.
--   3. Rewrites program_exercises for weeks 1–3, Mon / Wed / Fri, IN PLACE:
--        - rows whose exercise stays on that day keep their id, so the
--          program_exercise_id link of past workouts survives;
--        - rows no longer in the plan are removed (past workouts keep their
--          own snapshot of name / sets / reps / tempo; only the link is nulled,
--          which is what the FK is declared to do);
--        - new rows are inserted.
--   Weeks 4–12 are NOT changed: the equipment for week 4 onwards is decided
--   after week 3. Weeks 4–12 still describe the earlier two-dumbbell plan.
--
-- Nothing user-owned is touched (no sessions, sets, walking, measurements,
-- photos). No schema change. Safe to re-run. Run after migration 13 (independent of 14).
-- =============================================================================

begin;

-- 1. New exercises ----------------------------------------------------------
insert into public.exercise_library (
  id, name, category, target_muscles, equipment, measure_type, side_mode,
  tempo_eccentric_s, tempo_pause_s, tempo_concentric_s, default_rest_seconds, difficulty,
  description, starting_position, execution_steps, breathing, common_mistakes, safe_modifications,
  movement_type, progression_step, progression_headroom, regression_room, max_extra_sets
) values
  ('single-leg-glute-bridge', 'Single-Leg Glute Bridge', 'lower_body', '{glutes,hamstrings,core}', 'bodyweight', 'reps', 'per_side',
   2, 2, 2, 60, 'beginner',
   'Hip lift on one leg that works the buttock muscles (glutes).',
   'Lie on your back on a folded towel or carpet. Bend one knee with that foot flat on the floor. Hold the other leg straight in the air, in line with the bent thigh. Arms by your sides.',
   array['Press through the heel of the foot on the floor.',
         'Squeeze your buttocks and lift the hips until shoulders, hips and knee form a straight line.',
         'Keep both hips level. Do not let one side drop.',
         'Hold for 2 seconds at the top.',
         'Lower the hips slowly. Finish all reps on one side, then switch.'],
   'Breathe out as you lift, breathe in as you lower.',
   array['Arching the lower back at the top.', 'Letting the hips tilt to one side.', 'Pushing through the toes instead of the heel.'],
   array['Keep both feet on the floor (a two-leg glute bridge) if one leg feels too hard.'],
   'isolation', 1, 3, 4, 1),

  ('single-leg-romanian-deadlift', 'Single-Leg Romanian Deadlift', 'lower_body', '{hamstrings,glutes,lower_back}', 'dumbbells', 'reps', 'per_side',
   3, 1, 1, 90, 'beginner',
   'Balancing on one leg while bending forward from the hips, to work the back of the legs and the buttocks.',
   'Stand on one leg with a slight bend in the knee. Hold the dumbbell in the hand on the opposite side, or hold nothing. Keep the other foot just off the floor behind you.',
   array['Keep the back flat and look at the floor a little way ahead of you.',
         'Push the hips back and lean forward while the free leg lifts straight behind you.',
         'Lower the dumbbell down the front of the standing leg until you feel a stretch in the back of the leg, or before the back starts to round.',
         'Squeeze your buttocks and stand back up. Finish all reps on one leg, then switch.'],
   'Breathe in as you lower, breathe out as you stand up.',
   array['Rounding the back.', 'Turning the hips open to the side.', 'Locking the standing knee straight.'],
   array['Rest one hand lightly on a wall or chair for balance.', 'Do it without the dumbbell while you learn the balance.', 'Keep the toes of the free foot touching the floor behind you.'],
   'compound', 1, 2, 3, 1),

  ('single-leg-calf-raise', 'Single-Leg Calf Raise', 'lower_body', '{calves}', 'bodyweight', 'reps', 'per_side',
   2, 1, 2, 60, 'beginner',
   'Rising onto the toes of one foot to work the calf muscles.',
   'Stand tall next to a wall and rest one hand on it lightly. Lift one foot off the floor behind you.',
   array['Push through the ball of the standing foot and rise as high as you can.',
         'Hold for 1 second at the top.',
         'Lower the heel slowly, taking 2 seconds.',
         'Finish all reps on one foot, then switch.'],
   'Breathe out as you rise, breathe in as you lower.',
   array['Bending the standing knee.', 'Rolling the ankle outward.', 'Dropping down too fast.'],
   array['Keep both feet on the floor (a two-leg calf raise) if one leg is too hard.', 'Hold a wall or chair for balance.'],
   'isolation', 1, 3, 4, 1),

  ('one-arm-shoulder-press', 'One-Arm Shoulder Press', 'upper_body', '{shoulders,triceps}', 'dumbbells', 'reps', 'per_side',
   2, 1, 2, 60, 'beginner',
   'Pressing one dumbbell overhead, one arm at a time.',
   'Stand with feet hip-width apart. Hold the dumbbell at shoulder height with the palm facing forward. Let the other arm hang relaxed by your side.',
   array['Tighten your stomach muscles gently and keep your ribs down.',
         'Press the dumbbell straight up until the arm is almost straight.',
         'Hold for 1 second at the top.',
         'Lower slowly back to shoulder height. Finish all reps on one arm, then switch.'],
   'Breathe out as you press, breathe in as you lower.',
   array['Leaning back and arching the lower back.', 'Shrugging the shoulder up towards the ear.', 'Pressing forward instead of straight up.'],
   array['Sit on a chair with back support.', 'Use no weight if 3 kg is too heavy.'],
   'compound', 1, 2, 3, 1),

  ('one-arm-floor-press', 'One-Arm Floor Press', 'upper_body', '{chest,triceps,shoulders}', 'dumbbells', 'reps', 'per_side',
   3, 1, 1, 60, 'beginner',
   'Pressing one dumbbell upward while lying on the floor.',
   'Lie on your back on the floor (a folded towel or carpet is fine) with both knees bent and feet flat. Hold the dumbbell in one hand with the arm straight above your chest. Rest the other hand on your stomach.',
   array['Lower the dumbbell slowly until the upper arm touches the floor.',
         'Pause for 1 second without relaxing the arm.',
         'Press the dumbbell back up until the arm is straight, above your shoulder.',
         'Finish all reps on one arm, then switch.'],
   'Breathe in as you lower, breathe out as you press.',
   array['Letting the elbow flare far out to the side.', 'Bouncing the arm off the floor.', 'Letting the wrist bend backward.'],
   array['Use no weight if 3 kg is too heavy.', 'Lower only part of the way.'],
   'compound', 1, 2, 3, 1),

  ('one-arm-bicep-curl', 'One-Arm Bicep Curl', 'upper_body', '{biceps,forearms}', 'dumbbells', 'reps', 'per_side',
   2, 1, 2, 60, 'beginner',
   'Bending one elbow to lift the dumbbell towards the shoulder.',
   'Stand tall with feet hip-width apart. Hold the dumbbell with the arm hanging down and the palm facing forward. Let the other arm hang relaxed by your side.',
   array['Keep the upper arm still, close to your body.',
         'Bend the elbow and curl the dumbbell up towards the shoulder.',
         'Hold for 1 second at the top.',
         'Lower slowly until the arm is almost straight. Finish all reps on one arm, then switch.'],
   'Breathe out as you lift, breathe in as you lower.',
   array['Swinging the body to lift the weight.', 'Letting the elbow drift forward.', 'Lowering too fast.'],
   array['Sit on a chair for support.', 'Use no weight if 3 kg is too heavy.'],
   'isolation', 1, 3, 4, 1),

  ('side-plank', 'Side Plank', 'core', '{core,shoulders,hip_abductors}', 'bodyweight', 'seconds', 'per_side',
   null, null, null, 60, 'beginner',
   'Holding the body in a straight line on one forearm, to work the sides of the stomach.',
   'Lie on your side with your legs straight and your feet one on top of the other. Place the lower forearm on the floor with the elbow directly under the shoulder.',
   array['Press the forearm into the floor and lift your hips so your body forms a straight line from head to feet.',
         'Keep the hips lifted and your neck relaxed, looking straight ahead.',
         'Hold the position and breathe steadily for the full time.',
         'Lower with control. Finish one side, then switch to the other side.'],
   'Breathe slowly and steadily. Do not hold your breath.',
   array['Letting the hips sag towards the floor.', 'Rolling the chest forward or backward.', 'Holding the breath.'],
   array['Bend both knees and keep them on the floor (a knees-down side plank).', 'Place the top foot in front of the bottom foot for balance.', 'Shorten the hold time.'],
   'core', 5, 15, 10, 0),

  ('push-up', 'Push-up', 'upper_body', '{chest,shoulders,triceps,core}', 'bodyweight', 'reps', 'none',
   3, 1, 1, 60, 'beginner',
   'A floor push-up that works the chest, the shoulders and the back of the arms.',
   'Place your hands on the floor slightly wider than your shoulders, directly under them. Stretch your legs back so your body forms a straight line from head to heels, resting on your toes.',
   array['Tighten your stomach muscles gently and keep your body in one straight line.',
         'Bend the elbows and lower the chest slowly towards the floor.',
         'Pause for 1 second just above the floor.',
         'Press the floor away to straighten the arms.'],
   'Breathe in as you lower, breathe out as you press.',
   array['Letting the hips sag or rise up.', 'Elbows flaring straight out to the sides.', 'Only going down a short way.'],
   array['Incline push-up: put your hands on a sturdy surface such as a table, bench or sofa edge. The higher the surface, the easier it is.', 'Push-up from the knees.', 'Wall push-up if both are too hard.'],
   'compound', 2, 4, 4, 1),

  ('weighted-russian-twist', 'Weighted Russian Twist', 'core', '{core}', 'dumbbells', 'reps', 'per_side',
   2, 0, 2, 60, 'beginner',
   'Turning the upper body from side to side while holding a dumbbell, to work the stomach muscles.',
   'Sit on the floor with your knees bent. Lean back a little with a straight back, and keep your feet on the floor or lift them slightly. Hold the dumbbell with both hands in front of your chest.',
   array['Keep your back straight, your chest up and the dumbbell close to your body.',
         'Turn the upper body and the dumbbell slowly towards one side.',
         'Return to the centre with control.',
         'Finish all reps towards one side, then switch to the other side.'],
   'Breathe out as you turn, breathe in as you return to the centre.',
   array['Rounding the back.', 'Moving only the arms instead of turning the upper body.', 'Moving too fast.'],
   array['Keep your feet on the floor.', 'Use no weight if 3 kg is too heavy.', 'Make the turn smaller.'],
   'core', 1, 2, 3, 1)
on conflict (id) do update set
  name = excluded.name, category = excluded.category, target_muscles = excluded.target_muscles,
  equipment = excluded.equipment, measure_type = excluded.measure_type, side_mode = excluded.side_mode,
  tempo_eccentric_s = excluded.tempo_eccentric_s, tempo_pause_s = excluded.tempo_pause_s,
  tempo_concentric_s = excluded.tempo_concentric_s, default_rest_seconds = excluded.default_rest_seconds,
  difficulty = excluded.difficulty, description = excluded.description,
  starting_position = excluded.starting_position, execution_steps = excluded.execution_steps,
  breathing = excluded.breathing, common_mistakes = excluded.common_mistakes,
  safe_modifications = excluded.safe_modifications, movement_type = excluded.movement_type,
  progression_step = excluded.progression_step, progression_headroom = excluded.progression_headroom,
  regression_room = excluded.regression_room, max_extra_sets = excluded.max_extra_sets;

-- 2. Romanian deadlift: ONE dumbbell, held with both hands ---------------------
update public.exercise_library set
  description       = 'Bending forward from the hips with a flat back while holding one dumbbell with both hands.',
  starting_position = 'Stand with feet hip-width apart, holding the dumbbell with both hands in front of your thighs.',
  execution_steps   = array['Keep a slight bend in the knees.',
                            'Push the hips back and slide the dumbbell down the front of the legs.',
                            'Keep the back flat. Stop when you feel a stretch in the back of the legs, or before the back starts to round.',
                            'Squeeze your buttocks and push the hips forward to stand up.'],
  common_mistakes   = array['Rounding the back.', 'Bending the knees into a squat.', 'Letting the dumbbell drift away from the legs.']
where id = 'dumbbell-romanian-deadlift';

-- 3. Weeks 1–3 · Monday / Wednesday / Friday ----------------------------------
create temporary table new_plan (
  week_number smallint, day_of_week smallint, order_index smallint, exercise_id text,
  sets smallint, target_min smallint, target_max smallint,
  tempo_e smallint, tempo_p smallint, tempo_c smallint, notes text
) on commit drop;

insert into new_plan values
  (1, 1, 1, 'goblet-squat', 3, 12, 15, 4, 1, 1, null),
  (2, 1, 1, 'goblet-squat', 3, 14, 17, 4, 1, 1, null),
  (3, 1, 1, 'goblet-squat', 3, 14, 17, 4, 2, 1, null),
  (1, 1, 2, 'single-leg-glute-bridge', 3, 12, 12, 2, 2, 2, null),
  (2, 1, 2, 'single-leg-glute-bridge', 3, 14, 14, 2, 2, 2, null),
  (3, 1, 2, 'single-leg-glute-bridge', 3, 14, 14, 2, 2, 2, null),
  (1, 1, 3, 'reverse-lunge', 3, 10, 12, 3, 1, 1, null),
  (2, 1, 3, 'reverse-lunge', 3, 12, 14, 3, 1, 1, null),
  (3, 1, 3, 'reverse-lunge', 3, 12, 14, 4, 2, 1, null),
  (1, 1, 4, 'single-leg-romanian-deadlift', 3, 10, 12, 3, 1, 1, 'No weight is fine while you learn the balance'),
  (2, 1, 4, 'single-leg-romanian-deadlift', 3, 12, 14, 3, 1, 1, 'No weight is fine while you learn the balance'),
  (3, 1, 4, 'single-leg-romanian-deadlift', 3, 12, 14, 4, 1, 1, 'No weight is fine while you learn the balance'),
  (1, 1, 5, 'single-leg-calf-raise', 3, 15, 15, 2, 1, 2, null),
  (2, 1, 5, 'single-leg-calf-raise', 3, 17, 17, 2, 1, 2, null),
  (3, 1, 5, 'single-leg-calf-raise', 3, 17, 17, 2, 2, 2, null),
  (1, 3, 1, 'one-arm-shoulder-press', 3, 10, 12, 2, 1, 2, null),
  (2, 3, 1, 'one-arm-shoulder-press', 3, 12, 14, 2, 1, 2, null),
  (3, 3, 1, 'one-arm-shoulder-press', 3, 12, 14, 2, 2, 2, null),
  (1, 3, 2, 'one-arm-dumbbell-row', 3, 12, 15, 2, 1, 2, null),
  (2, 3, 2, 'one-arm-dumbbell-row', 3, 14, 17, 2, 1, 2, null),
  (3, 3, 2, 'one-arm-dumbbell-row', 3, 14, 17, 2, 2, 2, null),
  (1, 3, 3, 'one-arm-floor-press', 3, 10, 12, 3, 1, 1, null),
  (2, 3, 3, 'one-arm-floor-press', 3, 12, 14, 3, 1, 1, null),
  (3, 3, 3, 'one-arm-floor-press', 3, 12, 14, 3, 2, 1, null),
  (1, 3, 4, 'one-arm-bicep-curl', 3, 12, 12, 2, 1, 2, null),
  (2, 3, 4, 'one-arm-bicep-curl', 3, 14, 14, 2, 1, 2, null),
  (3, 3, 4, 'one-arm-bicep-curl', 3, 14, 14, 2, 2, 2, null),
  (1, 3, 5, 'overhead-triceps-extension', 3, 12, 15, 3, 1, 2, 'Hold one dumbbell with both hands'),
  (2, 3, 5, 'overhead-triceps-extension', 3, 14, 17, 3, 1, 2, 'Hold one dumbbell with both hands'),
  (3, 3, 5, 'overhead-triceps-extension', 3, 14, 17, 3, 2, 2, 'Hold one dumbbell with both hands'),
  (1, 3, 6, 'dead-bug', 3, 10, 10, null, null, null, 'Slow and controlled'),
  (2, 3, 6, 'dead-bug', 3, 12, 12, null, null, null, 'Slow and controlled'),
  (3, 3, 6, 'dead-bug', 3, 12, 12, null, null, null, 'Slow and controlled'),
  (1, 3, 7, 'side-plank', 3, 20, 30, null, null, null, 'Seconds'),
  (2, 3, 7, 'side-plank', 3, 25, 35, null, null, null, 'Seconds'),
  (3, 3, 7, 'side-plank', 3, 25, 35, null, null, null, 'Seconds'),
  (1, 5, 1, 'goblet-squat', 3, 12, 12, 4, 1, 1, null),
  (2, 5, 1, 'goblet-squat', 3, 14, 14, 4, 1, 1, null),
  (3, 5, 1, 'goblet-squat', 3, 14, 14, 4, 2, 1, null),
  (1, 5, 2, 'dumbbell-romanian-deadlift', 3, 15, 15, 3, 1, 1, 'Hold one dumbbell with both hands'),
  (2, 5, 2, 'dumbbell-romanian-deadlift', 3, 17, 17, 3, 1, 1, 'Hold one dumbbell with both hands'),
  (3, 5, 2, 'dumbbell-romanian-deadlift', 3, 17, 17, 4, 1, 1, 'Hold one dumbbell with both hands'),
  (1, 5, 3, 'reverse-lunge', 3, 10, 10, 3, 1, 1, null),
  (2, 5, 3, 'reverse-lunge', 3, 12, 12, 3, 1, 1, null),
  (3, 5, 3, 'reverse-lunge', 3, 12, 12, 4, 2, 1, null),
  (1, 5, 4, 'one-arm-dumbbell-row', 3, 12, 12, 2, 1, 2, null),
  (2, 5, 4, 'one-arm-dumbbell-row', 3, 14, 14, 2, 1, 2, null),
  (3, 5, 4, 'one-arm-dumbbell-row', 3, 14, 14, 2, 2, 2, null),
  (1, 5, 5, 'push-up', 3, 8, 12, 3, 1, 1, 'Use an incline push-up if this is too hard'),
  (2, 5, 5, 'push-up', 3, 10, 14, 3, 1, 1, 'Use an incline push-up if this is too hard'),
  (3, 5, 5, 'push-up', 3, 10, 14, 3, 2, 1, 'Use an incline push-up if this is too hard'),
  (1, 5, 6, 'weighted-russian-twist', 3, 12, 12, 2, 0, 2, 'Hold the dumbbell with both hands'),
  (2, 5, 6, 'weighted-russian-twist', 3, 14, 14, 2, 0, 2, 'Hold the dumbbell with both hands'),
  (3, 5, 6, 'weighted-russian-twist', 3, 14, 14, 2, 0, 2, 'Hold the dumbbell with both hands'),
  (1, 5, 7, 'plank', 3, 30, 45, null, null, null, 'Seconds'),
  (2, 5, 7, 'plank', 3, 35, 50, null, null, null, 'Seconds'),
  (3, 5, 7, 'plank', 3, 35, 50, null, null, null, 'Seconds');

-- 3a. Remove prescriptions that are no longer part of the plan.
delete from public.program_exercises pe
where pe.week_number between 1 and 3 and pe.day_of_week in (1, 3, 5)
  and not exists (
    select 1 from new_plan np
    where np.week_number = pe.week_number and np.day_of_week = pe.day_of_week and np.exercise_id = pe.exercise_id
  );

-- 3b. Park the kept rows at order 11+ so the final order can't collide (max was 6).
update public.program_exercises
set order_index = order_index + 10
where week_number between 1 and 3 and day_of_week in (1, 3, 5) and order_index <= 10;

-- 3c. Update kept rows in place (same id → history links survive).
update public.program_exercises pe set
  order_index        = np.order_index,
  sets               = np.sets,
  target_min         = np.target_min,
  target_max         = np.target_max,
  tempo_eccentric_s  = np.tempo_e,
  tempo_pause_s      = np.tempo_p,
  tempo_concentric_s = np.tempo_c,
  rest_seconds       = null,           -- library default: 60–90 s
  notes              = np.notes
from new_plan np
where np.week_number = pe.week_number and np.day_of_week = pe.day_of_week and np.exercise_id = pe.exercise_id;

-- 3d. Insert the new prescriptions.
insert into public.program_exercises (
  week_number, day_of_week, order_index, exercise_id, sets, target_min, target_max,
  tempo_eccentric_s, tempo_pause_s, tempo_concentric_s, notes
)
select np.week_number, np.day_of_week, np.order_index, np.exercise_id, np.sets, np.target_min, np.target_max,
       np.tempo_e, np.tempo_p, np.tempo_c, np.notes
from new_plan np
where not exists (
  select 1 from public.program_exercises pe
  where pe.week_number = np.week_number and pe.day_of_week = np.day_of_week and pe.exercise_id = np.exercise_id
);

-- 4. Sanity checks (the migration fails rather than leaving a half-updated plan) ----------
do $$
declare n int;
begin
  select count(*) into n from public.program_exercises
  where week_number between 1 and 3 and day_of_week in (1, 3, 5);
  if n <> 57 then raise exception 'weeks 1–3 should have 57 prescriptions, found %', n; end if;

  if exists (select 1 from public.program_exercises where week_number between 1 and 3 and order_index > 10) then
    raise exception 'a weeks 1–3 prescription was left parked at order 11+';
  end if;

  -- One dumbbell only: every weeks 1–3 exercise is bodyweight or one of the single-dumbbell exercises.
  if exists (
    select 1 from public.program_exercises pe join public.exercise_library e on e.id = pe.exercise_id
    where pe.week_number between 1 and 3 and e.equipment = 'dumbbells'
      and e.id not in ('goblet-squat', 'single-leg-romanian-deadlift', 'one-arm-shoulder-press', 'one-arm-dumbbell-row',
                       'one-arm-floor-press', 'one-arm-bicep-curl', 'overhead-triceps-extension',
                       'dumbbell-romanian-deadlift', 'weighted-russian-twist')
  ) then raise exception 'weeks 1–3 contain an exercise that needs two dumbbells'; end if;

  select count(*) into n from public.program_days;
  if n <> 84 then raise exception 'program_days changed (expected 84, found %)', n; end if;
end;
$$;

commit;
