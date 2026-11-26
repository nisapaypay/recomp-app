-- =============================================================================
-- RECOMP · Migration 17 · Revised training plan: Mat Pilates library + program,
--                         strength weeks 1–3 with 2–3 set ranges
-- -----------------------------------------------------------------------------
-- 1. 15 new exercises (11 "pilates" + 4 "mobility"): The Hundred, Roll Up,
--    Single-Leg Circles, Single-Leg / Double-Leg Stretch, Criss Cross, Shoulder
--    Bridge, Side Kick Series, Swimming, Plank Leg Lift, Spine Stretch Forward,
--    Hip Flexor Stretch, Mermaid Stretch, Child's Pose, Pilates Breathing.
--    progression_step = 0: Pilates progresses through variation, tempo, duration
--    and control — the adaptive "more reps" rule never touches it.
-- 2. Thursday (all 12 weeks) = an intermediate Mat Pilates + Mobility session in
--    five stages (warm-up & breathing → core activation → main Pilates →
--    mobility & flexibility → cooldown), 25–35 minutes, no equipment.
--    Weeks go in blocks of three (Foundation → Control → Challenge → Refine) so
--    progress comes from variation and control, not just repetitions.
-- 3. Strength weeks 1–3 (Mon / Wed / Fri) follow the revised plan:
--      Week 1  the prescribed sets (low end of each 2–3 range) and reps;
--      Week 2  ADD REPS or ADD A SET — never both on one exercise;
--      Week 3  same volume, harder tempo / pause (and +5 s on holds).
--    Rows are updated IN PLACE (same id) so the links of past workouts survive;
--    rows no longer used are removed (their snapshots stay in the history).
-- Weeks 4–12 strength is NOT touched (equipment is decided after week 3).
--
-- Needs migrations 15 (new strength exercises) and 16 (Pilates / aerobic days).
-- Nothing user-owned is changed. No new tables. Safe to re-run.
-- =============================================================================

begin;

-- Guards: fail with a clear message instead of leaving a half-updated plan.
do $$
begin
  if not exists (select 1 from public.exercise_library where id = 'single-leg-glute-bridge') then
    raise exception 'Run migration 15 (single_dumbbell_program) first';
  end if;
  if exists (select 1 from public.program_days where day_of_week = 4 and activity_type <> 'pilates') then
    raise exception 'Run migration 16 (pilates_aerobic_schedule) first';
  end if;
end;
$$;

-- 1. Library -------------------------------------------------------------------------------
insert into public.exercise_library (
  id, name, category, target_muscles, equipment, measure_type, side_mode,
  tempo_eccentric_s, tempo_pause_s, tempo_concentric_s, default_rest_seconds, difficulty,
  description, starting_position, execution_steps, breathing, common_mistakes, safe_modifications,
  movement_type, progression_step, progression_headroom, regression_room, max_extra_sets
) values
  ('pilates-breathing', 'Pilates Breathing', 'pilates', '{core}', 'bodyweight', 'seconds', 'none',
   null, null, null, 15, 'beginner',
   'Slow side-rib breathing that wakes up the deep stomach muscles.',
   'Lie on your back with the knees bent and the feet flat. Rest your hands on the sides of your lower ribs. Keep your spine long and your neck relaxed.',
   array['Breathe in slowly through the nose and feel the ribs widen sideways under your hands.', 'Breathe out through the mouth, as if fogging a mirror, and draw the lower stomach gently towards the spine.', 'Keep the shoulders relaxed and the lower back softly lengthened.', 'Repeat smoothly for the whole time.'],
   'Breathe in for about 4 seconds and out for about 4 seconds.',
   array['Lifting the shoulders towards the ears.', 'Pushing the stomach out as you breathe in.', 'Holding the breath.'],
   array['Sit on a chair if lying down is uncomfortable.'],
   'mobility', 0, 0, 0, 0),

  ('the-hundred', 'The Hundred', 'pilates', '{core,hip_flexors}', 'bodyweight', 'seconds', 'none',
   null, null, null, 20, 'intermediate',
   'Classic Pilates breathing exercise with small arm pumps while the head and shoulders are curled up.',
   'Lie on your back. Lift the head and shoulders off the mat and look at your stomach. Hold the legs in tabletop (knees bent over the hips), or lower them only as far as the lower back stays flat. Arms long by your hips, a few centimetres off the floor.',
   array['Pump the arms up and down in small, quick movements.', 'Breathe in for 5 pumps and out for 5 pumps.', 'Keep the stomach pulled in and the lower back flat on the floor.', 'Keep the neck long. Lower the head at any time if the neck gets tired.'],
   'In for 5 pumps, out for 5 pumps.',
   array['Lower back arching off the floor.', 'Straining the neck or pushing the chin forward.', 'Holding the breath.'],
   array['Keep the head down and only pump the arms.', 'Keep both feet on the floor with the knees bent.', 'Keep the knees in tabletop instead of straightening the legs.'],
   'core', 0, 0, 0, 0),

  ('roll-up', 'Roll Up', 'pilates', '{core,hip_flexors}', 'bodyweight', 'reps', 'none',
   3, 0, 3, 20, 'intermediate',
   'Slow sit-up that moves through the spine one section at a time.',
   'Lie on your back with the legs long and the feet flexed. Stretch the arms overhead.',
   array['Breathe in and bring the arms up over the chest.', 'Breathe out, nod the chin and slowly peel the head, shoulders and then the back off the mat.', 'Reach forward over the legs and pull the stomach in.', 'Breathe in at the top, then roll back down slowly, one section at a time.'],
   'Breathe out as you roll up, in at the top, out as you roll down.',
   array['Using a swing or a jerk to come up.', 'Letting the feet lift off the floor.', 'Collapsing on the way down.'],
   array['Bend the knees and keep the feet on the floor.', 'Roll up only halfway and come back down.'],
   'core', 0, 0, 0, 0),

  ('single-leg-circles', 'Single-Leg Circles', 'pilates', '{core,hip_flexors}', 'bodyweight', 'reps', 'per_side',
   2, 0, 2, 20, 'intermediate',
   'Controlled leg circles while the pelvis stays still, to train hip control and core stability.',
   'Lie on your back with one leg straight on the floor and the other leg pointing to the ceiling. Arms long by your sides, pelvis level.',
   array['Draw a small circle with the raised leg, moving from the hip.', 'Keep the pelvis and lower back still. Make the circle only as big as you can control.', 'Do half of the circles in one direction, then reverse.', 'Finish all reps on one leg, then switch.'],
   'Breathe in for the first half of each circle and out for the second half.',
   array['Rocking the pelvis or lower back.', 'Making the circles too big.', 'Bending the supporting leg.'],
   array['Bend the supporting knee and keep the foot on the floor.', 'Slightly bend the raised knee.', 'Make smaller circles.'],
   'core', 0, 0, 0, 0),

  ('single-leg-stretch', 'Single-Leg Stretch', 'pilates', '{core}', 'bodyweight', 'reps', 'none',
   1, 0, 1, 20, 'intermediate',
   'Alternating knee pulls with the head and shoulders curled up, for stomach strength and coordination.',
   'Lie on your back and lift the head and shoulders. Bring both knees over the hips (tabletop) and rest your hands on your shins.',
   array['Stretch one leg out long at an angle you can control while the other knee comes towards the chest.', 'Switch legs smoothly and keep the stomach pulled in.', 'Keep the head and shoulders curled up and the lower back flat.', 'One repetition is one pull with each leg.'],
   'Breathe in for one switch and out for the next.',
   array['Lower back lifting off the floor.', 'Dropping the head and shoulders back down.', 'Moving too fast.'],
   array['Keep the head down on the mat.', 'Keep the stretched leg higher.'],
   'core', 0, 0, 0, 0),

  ('double-leg-stretch', 'Double-Leg Stretch', 'pilates', '{core}', 'bodyweight', 'reps', 'none',
   2, 0, 2, 20, 'intermediate',
   'Both arms and legs reach out long and then circle back in, for stronger stomach control.',
   'Lie on your back with the head and shoulders lifted and the knees pulled into the chest. Hold the shins with your hands.',
   array['Breathe in and stretch the arms overhead and the legs out long, at an angle you can control.', 'Breathe out, sweep the arms around in a circle and pull the knees back to the chest.', 'Keep the lower back flat and the head and shoulders lifted.'],
   'Breathe in as you stretch out, breathe out as you circle in.',
   array['Lower back arching away from the floor.', 'Lowering the legs too far.', 'Straining the neck.'],
   array['Keep the head down on the mat.', 'Extend the legs higher.', 'Reach the arms forward instead of overhead.'],
   'core', 0, 0, 0, 0),

  ('criss-cross', 'Criss Cross', 'pilates', '{core}', 'bodyweight', 'reps', 'none',
   1, 0, 1, 20, 'intermediate',
   'Alternating turns of the upper body towards the opposite bent knee, for the side stomach muscles.',
   'Lie on your back with your hands lightly behind the head. Lift the head and shoulders and bring the knees over the hips.',
   array['Stretch one leg out long and turn the upper body towards the opposite bent knee.', 'Turn from the ribs and keep the elbows wide.', 'Switch sides smoothly. One repetition is a turn to the right and a turn to the left.', 'Keep the lower back flat.'],
   'Breathe out as you turn to each side.',
   array['Pulling on the neck with the hands.', 'Moving only the elbows instead of turning the ribs.', 'Moving too fast.'],
   array['Keep the head down and turn the shoulders only a little.', 'Keep both feet on the floor.'],
   'core', 0, 0, 0, 0),

  ('shoulder-bridge', 'Shoulder Bridge', 'pilates', '{glutes,hamstrings,core}', 'bodyweight', 'reps', 'per_side',
   2, 1, 2, 20, 'intermediate',
   'Hip lift one section of the spine at a time, then lifting one leg, to train hip and spine control.',
   'Lie on your back with the knees bent and the feet flat, hip-width apart. Arms long by your sides.',
   array['Curl the tailbone up and peel the spine off the mat one section at a time.', 'Lift until shoulders, hips and knees form a straight line.', 'Lift one leg straight up while the pelvis stays level. Hold briefly.', 'Lower the leg, then roll the spine down slowly. Finish all reps on one leg, then switch.'],
   'Breathe out as you lift, in as you hold, out as you lower.',
   array['Arching the lower back at the top.', 'Letting the hips drop or tilt on the side of the lifted leg.', 'Pushing through the toes.'],
   array['Keep both feet on the floor and only do the bridge.', 'Lift the leg only a little.'],
   'core', 0, 0, 0, 0),

  ('side-kick-series', 'Side Kick Series', 'pilates', '{hip_abductors,glute_medius,core}', 'bodyweight', 'reps', 'per_side',
   2, 0, 2, 20, 'intermediate',
   'Lying on your side and swinging the top leg forward and back with a still trunk, for hip control.',
   'Lie on one side in a straight line with your head resting on the lower arm. Bring both legs slightly forward of the body and lift the top leg to hip height.',
   array['Keep the trunk still and tighten the stomach gently.', 'Swing the top leg forward twice, then reach it back as far as you can while the pelvis stays still.', 'Keep the foot flexed and the leg at hip height.', 'Finish all reps on one side, then switch.'],
   'Breathe in as the leg swings forward and out as it reaches back.',
   array['Rolling the hips forward or back.', 'Letting the top leg drop.', 'Swinging with the whole body.'],
   array['Rest the top hand on the floor in front of you for support.', 'Make the swing smaller.', 'Bend the bottom knee for balance.'],
   'core', 0, 0, 0, 0),

  ('swimming', 'Swimming', 'pilates', '{lower_back,upper_back,glutes}', 'bodyweight', 'seconds', 'none',
   null, null, null, 20, 'intermediate',
   'Lying face down and lifting opposite arm and leg in a small flutter, for back and posture strength.',
   'Lie face down with the arms stretched overhead and the legs long. Rest the forehead on the mat.',
   array['Draw the stomach lightly up away from the floor.', 'Lift the head, both arms and both legs a little.', 'Flutter opposite arm and leg up and down in small movements.', 'Keep the neck long and breathe steadily. Rest the head down if it gets tiring.'],
   'Breathe in for 5 flutters and out for 5 flutters.',
   array['Lifting the head or legs too high and crunching the lower back.', 'Kicking from the knees.', 'Holding the breath.'],
   array['Lift only the arms, or only the legs.', 'Keep the head down on the mat.'],
   'core', 0, 0, 0, 0),

  ('plank-leg-lift', 'Plank Leg Lift', 'pilates', '{core,glutes,shoulders}', 'bodyweight', 'reps', 'per_side',
   2, 1, 2, 20, 'intermediate',
   'Forearm plank with a slow leg lift, to train the core and the buttock muscles (glutes) to keep the pelvis still.',
   'Forearm plank: elbows under the shoulders and the body in one long line from head to heels.',
   array['Tighten your stomach gently and keep the body in one line.', 'Lift one leg slowly, only as high as the hips.', 'Hold for 1 second without letting the hips twist or drop.', 'Lower it with control. Finish all reps on one leg, then switch.'],
   'Breathe out as you lift the leg, breathe in as you lower it.',
   array['Hips sagging or rising.', 'Twisting the hips as the leg lifts.', 'Holding the breath.'],
   array['Do the plank on the knees.', 'Lift the leg only a little.', 'Place the forearms on a sturdy surface to make it easier.'],
   'core', 0, 0, 0, 0),

  ('spine-stretch-forward', 'Spine Stretch Forward', 'mobility', '{lower_back,hamstrings}', 'bodyweight', 'reps', 'none',
   3, 0, 3, 15, 'beginner',
   'Seated forward curve of the spine, one section at a time.',
   'Sit tall with the legs straight and about shoulder-width apart, feet flexed. Reach the arms forward at shoulder height.',
   array['Breathe in and sit up tall.', 'Breathe out, drop the chin and curve forward one section at a time, as if reaching over a big ball.', 'Breathe in at the bottom, then build the spine back up slowly to sitting tall.'],
   'Breathe out as you curve forward, in as you come back up.',
   array['Hunching the shoulders up.', 'Collapsing the chest.', 'Pushing the head forward first.'],
   array['Bend the knees slightly or sit on a folded towel.', 'Sit with your back against a wall.'],
   'mobility', 0, 0, 0, 0),

  ('hip-flexor-stretch', 'Hip Flexor Stretch', 'mobility', '{hip_flexors,quadriceps}', 'bodyweight', 'seconds', 'per_side',
   null, null, null, 15, 'beginner',
   'Half-kneeling stretch for the front of the hip.',
   'Kneel on one knee (use a folded towel) with the other foot forward and the front knee bent over the ankle. Rest your hands on the front thigh.',
   array['Tuck the tailbone under and tighten the stomach gently.', 'Shift the hips slightly forward until you feel a stretch at the front of the back hip.', 'Keep the chest tall and breathe slowly.', 'Hold, then switch sides.'],
   'Breathe slowly and steadily. Do not hold your breath.',
   array['Arching the lower back.', 'Letting the front knee move past the toes.', 'Leaning to the side.'],
   array['Place a cushion under the kneeling knee.', 'Hold a wall or chair for balance.'],
   'mobility', 0, 0, 0, 0),

  ('mermaid-stretch', 'Mermaid Stretch', 'mobility', '{lats,core}', 'bodyweight', 'seconds', 'per_side',
   null, null, null, 15, 'beginner',
   'Seated side bend that opens the side of the body and the ribs.',
   'Sit on the floor with the legs folded to one side, or cross-legged. Place one hand on the floor beside you.',
   array['Breathe in and grow tall.', 'Breathe out and reach the top arm up and over, bending sideways from the waist.', 'Keep both hips on the floor and the chest facing forward.', 'Hold and breathe into the stretched side. Finish one side, then switch.'],
   'Breathe in to grow tall, breathe out to bend.',
   array['Leaning forward.', 'Lifting one hip off the floor.', 'Hunching the shoulders.'],
   array['Sit cross-legged or on a folded towel.', 'Keep the hand on the floor and lean a little less.'],
   'mobility', 0, 0, 0, 0),

  ('childs-pose', 'Child''s Pose', 'mobility', '{lower_back,upper_back}', 'bodyweight', 'seconds', 'none',
   null, null, null, 15, 'beginner',
   'Resting forward fold that lengthens the back and relaxes the hips.',
   'Kneel on the floor with the big toes together and the knees apart.',
   array['Sit the hips back towards the heels.', 'Stretch the arms long in front and rest the forehead down.', 'Breathe slowly into the back and the ribs.'],
   'Breathe slowly and deeply.',
   array['Forcing the hips down.', 'Holding the breath.'],
   array['Place a cushion between the hips and heels.', 'Rest the forehead on a folded towel.', 'Sit and fold forward on a chair if kneeling hurts.'],
   'mobility', 0, 0, 0, 0)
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

-- 2 + 3. Program rows, in place ---------------------------------------------------------------
-- Several Pilates sessions have more than ten exercises, so the (week, day, order) uniqueness is
-- made DEFERRABLE: rows can swap places inside one transaction (no parking values needed).
alter table public.program_exercises
  drop constraint if exists program_exercises_week_number_day_of_week_order_index_key;
alter table public.program_exercises
  add constraint program_exercises_week_number_day_of_week_order_index_key
  unique (week_number, day_of_week, order_index) deferrable initially immediate;
set constraints public.program_exercises_week_number_day_of_week_order_index_key deferred;

create temporary table new_plan (
  week_number smallint, day_of_week smallint, order_index smallint, exercise_id text,
  sets smallint, target_min smallint, target_max smallint,
  tempo_e smallint, tempo_p smallint, tempo_c smallint, rest_seconds smallint, notes text
) on commit drop;

insert into new_plan values
  (1, 1, 1, 'goblet-squat', 3, 12, 15, 4, 1, 1, null, null),
  (2, 1, 1, 'goblet-squat', 3, 14, 17, 4, 1, 1, null, null),
  (3, 1, 1, 'goblet-squat', 3, 14, 17, 4, 2, 1, null, null),
  (1, 1, 2, 'single-leg-glute-bridge', 3, 12, 12, 2, 2, 2, null, null),
  (2, 1, 2, 'single-leg-glute-bridge', 3, 14, 14, 2, 2, 2, null, null),
  (3, 1, 2, 'single-leg-glute-bridge', 3, 14, 14, 2, 2, 2, null, null),
  (1, 1, 3, 'reverse-lunge', 3, 10, 12, 3, 1, 1, null, null),
  (2, 1, 3, 'reverse-lunge', 3, 12, 14, 3, 1, 1, null, null),
  (3, 1, 3, 'reverse-lunge', 3, 12, 14, 4, 2, 1, null, null),
  (1, 1, 4, 'single-leg-romanian-deadlift', 3, 10, 12, 3, 1, 1, null, 'No weight is fine while you learn the balance'),
  (2, 1, 4, 'single-leg-romanian-deadlift', 3, 12, 14, 3, 1, 1, null, 'No weight is fine while you learn the balance'),
  (3, 1, 4, 'single-leg-romanian-deadlift', 3, 12, 14, 4, 1, 1, null, 'No weight is fine while you learn the balance'),
  (1, 1, 5, 'single-leg-calf-raise', 2, 15, 15, 2, 1, 2, null, null),
  (2, 1, 5, 'single-leg-calf-raise', 3, 15, 15, 2, 1, 2, null, null),
  (3, 1, 5, 'single-leg-calf-raise', 3, 15, 15, 2, 2, 2, null, null),
  (1, 3, 1, 'one-arm-shoulder-press', 2, 10, 12, 2, 1, 2, null, null),
  (2, 3, 1, 'one-arm-shoulder-press', 3, 10, 12, 2, 1, 2, null, null),
  (3, 3, 1, 'one-arm-shoulder-press', 3, 10, 12, 2, 2, 2, null, null),
  (1, 3, 2, 'one-arm-dumbbell-row', 3, 12, 15, 2, 1, 2, null, null),
  (2, 3, 2, 'one-arm-dumbbell-row', 3, 14, 17, 2, 1, 2, null, null),
  (3, 3, 2, 'one-arm-dumbbell-row', 3, 14, 17, 2, 2, 2, null, null),
  (1, 3, 3, 'one-arm-floor-press', 2, 10, 12, 3, 1, 1, null, null),
  (2, 3, 3, 'one-arm-floor-press', 3, 10, 12, 3, 1, 1, null, null),
  (3, 3, 3, 'one-arm-floor-press', 3, 10, 12, 3, 2, 1, null, null),
  (1, 3, 4, 'one-arm-bicep-curl', 2, 12, 12, 2, 1, 2, null, null),
  (2, 3, 4, 'one-arm-bicep-curl', 2, 14, 14, 2, 1, 2, null, null),
  (3, 3, 4, 'one-arm-bicep-curl', 2, 14, 14, 2, 2, 2, null, null),
  (1, 3, 5, 'overhead-triceps-extension', 2, 12, 15, 3, 1, 2, null, 'Hold one dumbbell with both hands'),
  (2, 3, 5, 'overhead-triceps-extension', 2, 14, 17, 3, 1, 2, null, 'Hold one dumbbell with both hands'),
  (3, 3, 5, 'overhead-triceps-extension', 2, 14, 17, 3, 2, 2, null, 'Hold one dumbbell with both hands'),
  (1, 3, 6, 'dead-bug', 3, 10, 10, null, null, null, null, 'Slow and controlled'),
  (2, 3, 6, 'dead-bug', 3, 12, 12, null, null, null, null, 'Slow and controlled'),
  (3, 3, 6, 'dead-bug', 3, 12, 12, null, null, null, null, 'Slow and controlled'),
  (1, 3, 7, 'side-plank', 2, 20, 30, null, null, null, null, 'Seconds'),
  (2, 3, 7, 'side-plank', 3, 20, 30, null, null, null, null, 'Seconds'),
  (3, 3, 7, 'side-plank', 3, 25, 35, null, null, null, null, 'Seconds'),
  (1, 5, 1, 'goblet-squat', 3, 12, 12, 4, 1, 1, null, null),
  (2, 5, 1, 'goblet-squat', 3, 14, 14, 4, 1, 1, null, null),
  (3, 5, 1, 'goblet-squat', 3, 14, 14, 4, 2, 1, null, null),
  (1, 5, 2, 'dumbbell-romanian-deadlift', 3, 15, 15, 3, 1, 1, null, 'Hold one dumbbell with both hands'),
  (2, 5, 2, 'dumbbell-romanian-deadlift', 3, 17, 17, 3, 1, 1, null, 'Hold one dumbbell with both hands'),
  (3, 5, 2, 'dumbbell-romanian-deadlift', 3, 17, 17, 4, 1, 1, null, 'Hold one dumbbell with both hands'),
  (1, 5, 3, 'reverse-lunge', 2, 10, 10, 3, 1, 1, null, null),
  (2, 5, 3, 'reverse-lunge', 3, 10, 10, 3, 1, 1, null, null),
  (3, 5, 3, 'reverse-lunge', 3, 10, 10, 4, 2, 1, null, null),
  (1, 5, 4, 'one-arm-dumbbell-row', 3, 12, 12, 2, 1, 2, null, null),
  (2, 5, 4, 'one-arm-dumbbell-row', 3, 14, 14, 2, 1, 2, null, null),
  (3, 5, 4, 'one-arm-dumbbell-row', 3, 14, 14, 2, 2, 2, null, null),
  (1, 5, 5, 'push-up', 2, 8, 12, 3, 1, 1, null, 'Use an incline push-up if this is too hard'),
  (2, 5, 5, 'push-up', 3, 8, 12, 3, 1, 1, null, 'Use an incline push-up if this is too hard'),
  (3, 5, 5, 'push-up', 3, 8, 12, 3, 2, 1, null, 'Use an incline push-up if this is too hard'),
  (1, 5, 6, 'weighted-russian-twist', 2, 12, 12, 2, 0, 2, null, 'Hold the dumbbell with both hands'),
  (2, 5, 6, 'weighted-russian-twist', 3, 12, 12, 2, 0, 2, null, 'Hold the dumbbell with both hands'),
  (3, 5, 6, 'weighted-russian-twist', 3, 12, 12, 2, 0, 2, null, 'Hold the dumbbell with both hands'),
  (1, 5, 7, 'plank', 2, 30, 45, null, null, null, null, 'Seconds'),
  (2, 5, 7, 'plank', 3, 30, 45, null, null, null, null, 'Seconds'),
  (3, 5, 7, 'plank', 3, 35, 50, null, null, null, null, 'Seconds'),
  (1, 4, 1, 'pilates-breathing', 1, 60, 60, null, null, null, 15, 'Warm-up & breathing'),
  (1, 4, 2, 'dead-bug', 2, 6, 6, null, null, null, 20, 'Core activation'),
  (1, 4, 3, 'the-hundred', 1, 40, 40, null, null, null, 20, 'Main Pilates · knees bent in tabletop, or feet on the floor'),
  (1, 4, 4, 'roll-up', 1, 5, 5, 3, 0, 3, 20, 'Main Pilates'),
  (1, 4, 5, 'single-leg-circles', 1, 5, 5, 2, 0, 2, 20, 'Main Pilates'),
  (1, 4, 6, 'single-leg-stretch', 2, 8, 8, 1, 0, 1, 20, 'Main Pilates'),
  (1, 4, 7, 'shoulder-bridge', 2, 5, 5, 2, 1, 2, 20, 'Main Pilates'),
  (1, 4, 8, 'side-kick-series', 2, 8, 8, 2, 0, 2, 20, 'Main Pilates'),
  (1, 4, 9, 'swimming', 2, 20, 20, null, null, null, 20, 'Main Pilates'),
  (1, 4, 10, 'spine-stretch-forward', 1, 6, 6, 3, 0, 3, 15, 'Mobility & flexibility'),
  (1, 4, 11, 'hip-flexor-stretch', 1, 40, 40, null, null, null, 15, 'Mobility & flexibility'),
  (1, 4, 12, 'childs-pose', 1, 45, 45, null, null, null, 15, 'Cooldown'),
  (2, 4, 1, 'pilates-breathing', 1, 60, 60, null, null, null, 15, 'Warm-up & breathing'),
  (2, 4, 2, 'dead-bug', 2, 8, 8, null, null, null, 20, 'Core activation'),
  (2, 4, 3, 'the-hundred', 1, 50, 50, null, null, null, 20, 'Main Pilates · knees bent in tabletop, or feet on the floor'),
  (2, 4, 4, 'roll-up', 1, 6, 6, 3, 0, 3, 20, 'Main Pilates'),
  (2, 4, 5, 'single-leg-circles', 1, 6, 6, 2, 0, 2, 20, 'Main Pilates'),
  (2, 4, 6, 'single-leg-stretch', 2, 10, 10, 1, 0, 1, 20, 'Main Pilates'),
  (2, 4, 7, 'shoulder-bridge', 2, 6, 6, 2, 1, 2, 20, 'Main Pilates'),
  (2, 4, 8, 'side-kick-series', 2, 10, 10, 2, 0, 2, 20, 'Main Pilates'),
  (2, 4, 9, 'swimming', 2, 25, 25, null, null, null, 20, 'Main Pilates'),
  (2, 4, 10, 'spine-stretch-forward', 1, 8, 8, 3, 0, 3, 15, 'Mobility & flexibility'),
  (2, 4, 11, 'hip-flexor-stretch', 1, 45, 45, null, null, null, 15, 'Mobility & flexibility'),
  (2, 4, 12, 'childs-pose', 1, 45, 45, null, null, null, 15, 'Cooldown'),
  (3, 4, 1, 'pilates-breathing', 1, 60, 60, null, null, null, 15, 'Warm-up & breathing'),
  (3, 4, 2, 'dead-bug', 2, 8, 8, null, null, null, 20, 'Core activation'),
  (3, 4, 3, 'the-hundred', 1, 60, 60, null, null, null, 20, 'Main Pilates · knees bent in tabletop, or feet on the floor'),
  (3, 4, 4, 'roll-up', 1, 6, 6, 4, 0, 4, 20, 'Main Pilates'),
  (3, 4, 5, 'single-leg-circles', 1, 6, 6, 3, 0, 3, 20, 'Main Pilates'),
  (3, 4, 6, 'single-leg-stretch', 2, 10, 10, 1, 0, 1, 20, 'Main Pilates'),
  (3, 4, 7, 'shoulder-bridge', 2, 6, 6, 2, 2, 2, 20, 'Main Pilates'),
  (3, 4, 8, 'side-kick-series', 2, 10, 10, 3, 0, 3, 20, 'Main Pilates'),
  (3, 4, 9, 'swimming', 2, 30, 30, null, null, null, 20, 'Main Pilates'),
  (3, 4, 10, 'spine-stretch-forward', 1, 8, 8, 3, 0, 3, 15, 'Mobility & flexibility'),
  (3, 4, 11, 'hip-flexor-stretch', 1, 50, 50, null, null, null, 15, 'Mobility & flexibility'),
  (3, 4, 12, 'childs-pose', 1, 45, 45, null, null, null, 15, 'Cooldown'),
  (4, 4, 1, 'pilates-breathing', 1, 60, 60, null, null, null, 15, 'Warm-up & breathing'),
  (4, 4, 2, 'dead-bug', 2, 8, 8, null, null, null, 20, 'Core activation'),
  (4, 4, 3, 'the-hundred', 1, 60, 60, null, null, null, 20, 'Main Pilates · legs a little lower, only while the lower back stays flat'),
  (4, 4, 4, 'roll-up', 1, 6, 6, 4, 0, 4, 20, 'Main Pilates'),
  (4, 4, 5, 'single-leg-circles', 1, 6, 6, 3, 0, 3, 20, 'Main Pilates'),
  (4, 4, 6, 'double-leg-stretch', 2, 8, 8, 2, 0, 2, 20, 'Main Pilates'),
  (4, 4, 7, 'shoulder-bridge', 2, 6, 6, 2, 2, 2, 20, 'Main Pilates'),
  (4, 4, 8, 'plank-leg-lift', 2, 5, 5, 2, 1, 2, 20, 'Main Pilates · plank variation'),
  (4, 4, 9, 'side-kick-series', 2, 10, 10, 3, 0, 3, 20, 'Main Pilates'),
  (4, 4, 10, 'swimming', 2, 30, 30, null, null, null, 20, 'Main Pilates'),
  (4, 4, 11, 'spine-stretch-forward', 1, 8, 8, 3, 0, 3, 15, 'Mobility & flexibility'),
  (4, 4, 12, 'mermaid-stretch', 1, 30, 30, null, null, null, 15, 'Mobility & flexibility'),
  (4, 4, 13, 'hip-flexor-stretch', 1, 45, 45, null, null, null, 15, 'Mobility & flexibility'),
  (4, 4, 14, 'childs-pose', 1, 45, 45, null, null, null, 15, 'Cooldown'),
  (5, 4, 1, 'pilates-breathing', 1, 60, 60, null, null, null, 15, 'Warm-up & breathing'),
  (5, 4, 2, 'dead-bug', 2, 8, 8, null, null, null, 20, 'Core activation'),
  (5, 4, 3, 'the-hundred', 1, 70, 70, null, null, null, 20, 'Main Pilates · legs a little lower, only while the lower back stays flat'),
  (5, 4, 4, 'roll-up', 1, 6, 6, 4, 1, 4, 20, 'Main Pilates'),
  (5, 4, 5, 'single-leg-circles', 1, 8, 8, 3, 0, 3, 20, 'Main Pilates'),
  (5, 4, 6, 'double-leg-stretch', 2, 10, 10, 2, 0, 2, 20, 'Main Pilates'),
  (5, 4, 7, 'shoulder-bridge', 2, 6, 6, 2, 2, 2, 20, 'Main Pilates'),
  (5, 4, 8, 'plank-leg-lift', 2, 6, 6, 2, 1, 2, 20, 'Main Pilates · plank variation'),
  (5, 4, 9, 'side-kick-series', 2, 10, 10, 3, 0, 3, 20, 'Main Pilates'),
  (5, 4, 10, 'swimming', 2, 30, 30, null, null, null, 20, 'Main Pilates'),
  (5, 4, 11, 'spine-stretch-forward', 1, 8, 8, 3, 0, 3, 15, 'Mobility & flexibility'),
  (5, 4, 12, 'mermaid-stretch', 1, 30, 30, null, null, null, 15, 'Mobility & flexibility'),
  (5, 4, 13, 'hip-flexor-stretch', 1, 50, 50, null, null, null, 15, 'Mobility & flexibility'),
  (5, 4, 14, 'childs-pose', 1, 45, 45, null, null, null, 15, 'Cooldown'),
  (6, 4, 1, 'pilates-breathing', 1, 60, 60, null, null, null, 15, 'Warm-up & breathing'),
  (6, 4, 2, 'dead-bug', 2, 10, 10, null, null, null, 20, 'Core activation'),
  (6, 4, 3, 'the-hundred', 1, 80, 80, null, null, null, 20, 'Main Pilates · legs a little lower, only while the lower back stays flat'),
  (6, 4, 4, 'roll-up', 1, 8, 8, 4, 1, 4, 20, 'Main Pilates'),
  (6, 4, 5, 'single-leg-circles', 1, 8, 8, 3, 0, 3, 20, 'Main Pilates'),
  (6, 4, 6, 'double-leg-stretch', 2, 10, 10, 2, 0, 2, 20, 'Main Pilates'),
  (6, 4, 7, 'shoulder-bridge', 2, 8, 8, 2, 2, 2, 20, 'Main Pilates'),
  (6, 4, 8, 'plank-leg-lift', 2, 6, 6, 2, 1, 2, 20, 'Main Pilates · plank variation'),
  (6, 4, 9, 'side-kick-series', 2, 12, 12, 3, 0, 3, 20, 'Main Pilates'),
  (6, 4, 10, 'swimming', 2, 35, 35, null, null, null, 20, 'Main Pilates'),
  (6, 4, 11, 'spine-stretch-forward', 1, 10, 10, 3, 0, 3, 15, 'Mobility & flexibility'),
  (6, 4, 12, 'mermaid-stretch', 1, 40, 40, null, null, null, 15, 'Mobility & flexibility'),
  (6, 4, 13, 'hip-flexor-stretch', 1, 50, 50, null, null, null, 15, 'Mobility & flexibility'),
  (6, 4, 14, 'childs-pose', 1, 45, 45, null, null, null, 15, 'Cooldown'),
  (7, 4, 1, 'pilates-breathing', 1, 60, 60, null, null, null, 15, 'Warm-up & breathing'),
  (7, 4, 2, 'dead-bug', 2, 10, 10, null, null, null, 20, 'Core activation'),
  (7, 4, 3, 'the-hundred', 1, 80, 80, null, null, null, 20, 'Main Pilates · legs at about 45 degrees if the lower back stays flat'),
  (7, 4, 4, 'roll-up', 1, 8, 8, 4, 1, 4, 20, 'Main Pilates'),
  (7, 4, 5, 'single-leg-circles', 1, 8, 8, 3, 0, 3, 20, 'Main Pilates'),
  (7, 4, 6, 'criss-cross', 2, 10, 10, 1, 0, 1, 20, 'Main Pilates'),
  (7, 4, 7, 'shoulder-bridge', 2, 8, 8, 3, 2, 3, 20, 'Main Pilates'),
  (7, 4, 8, 'plank-leg-lift', 2, 6, 6, 2, 1, 2, 20, 'Main Pilates · plank variation'),
  (7, 4, 9, 'side-kick-series', 2, 12, 12, 3, 0, 3, 20, 'Main Pilates'),
  (7, 4, 10, 'swimming', 2, 35, 35, null, null, null, 20, 'Main Pilates'),
  (7, 4, 11, 'spine-stretch-forward', 1, 10, 10, 4, 0, 4, 15, 'Mobility & flexibility'),
  (7, 4, 12, 'mermaid-stretch', 1, 40, 40, null, null, null, 15, 'Mobility & flexibility'),
  (7, 4, 13, 'hip-flexor-stretch', 1, 50, 50, null, null, null, 15, 'Mobility & flexibility'),
  (7, 4, 14, 'childs-pose', 1, 60, 60, null, null, null, 15, 'Cooldown'),
  (8, 4, 1, 'pilates-breathing', 1, 60, 60, null, null, null, 15, 'Warm-up & breathing'),
  (8, 4, 2, 'dead-bug', 2, 10, 10, null, null, null, 20, 'Core activation'),
  (8, 4, 3, 'the-hundred', 1, 80, 80, null, null, null, 20, 'Main Pilates · legs at about 45 degrees if the lower back stays flat'),
  (8, 4, 4, 'roll-up', 1, 8, 8, 4, 1, 4, 20, 'Main Pilates'),
  (8, 4, 5, 'single-leg-circles', 1, 8, 8, 3, 0, 3, 20, 'Main Pilates'),
  (8, 4, 6, 'criss-cross', 2, 12, 12, 1, 0, 1, 20, 'Main Pilates'),
  (8, 4, 7, 'shoulder-bridge', 2, 8, 8, 3, 2, 3, 20, 'Main Pilates'),
  (8, 4, 8, 'plank-leg-lift', 2, 8, 8, 2, 1, 2, 20, 'Main Pilates · plank variation'),
  (8, 4, 9, 'side-kick-series', 2, 12, 12, 3, 0, 3, 20, 'Main Pilates'),
  (8, 4, 10, 'swimming', 2, 40, 40, null, null, null, 20, 'Main Pilates'),
  (8, 4, 11, 'spine-stretch-forward', 1, 10, 10, 4, 0, 4, 15, 'Mobility & flexibility'),
  (8, 4, 12, 'mermaid-stretch', 1, 40, 40, null, null, null, 15, 'Mobility & flexibility'),
  (8, 4, 13, 'hip-flexor-stretch', 1, 50, 50, null, null, null, 15, 'Mobility & flexibility'),
  (8, 4, 14, 'childs-pose', 1, 60, 60, null, null, null, 15, 'Cooldown'),
  (9, 4, 1, 'pilates-breathing', 1, 60, 60, null, null, null, 15, 'Warm-up & breathing'),
  (9, 4, 2, 'dead-bug', 2, 10, 10, null, null, null, 20, 'Core activation'),
  (9, 4, 3, 'the-hundred', 1, 90, 90, null, null, null, 20, 'Main Pilates · legs at about 45 degrees if the lower back stays flat'),
  (9, 4, 4, 'roll-up', 1, 10, 10, 4, 1, 4, 20, 'Main Pilates'),
  (9, 4, 5, 'single-leg-circles', 1, 10, 10, 3, 0, 3, 20, 'Main Pilates'),
  (9, 4, 6, 'criss-cross', 2, 12, 12, 1, 0, 1, 20, 'Main Pilates'),
  (9, 4, 7, 'shoulder-bridge', 2, 10, 10, 3, 2, 3, 20, 'Main Pilates'),
  (9, 4, 8, 'plank-leg-lift', 2, 8, 8, 2, 1, 2, 20, 'Main Pilates · plank variation'),
  (9, 4, 9, 'side-kick-series', 2, 12, 12, 3, 0, 3, 20, 'Main Pilates'),
  (9, 4, 10, 'swimming', 2, 40, 40, null, null, null, 20, 'Main Pilates'),
  (9, 4, 11, 'spine-stretch-forward', 1, 10, 10, 4, 0, 4, 15, 'Mobility & flexibility'),
  (9, 4, 12, 'mermaid-stretch', 1, 45, 45, null, null, null, 15, 'Mobility & flexibility'),
  (9, 4, 13, 'hip-flexor-stretch', 1, 60, 60, null, null, null, 15, 'Mobility & flexibility'),
  (9, 4, 14, 'childs-pose', 1, 60, 60, null, null, null, 15, 'Cooldown'),
  (10, 4, 1, 'pilates-breathing', 1, 60, 60, null, null, null, 15, 'Warm-up & breathing'),
  (10, 4, 2, 'dead-bug', 2, 10, 10, null, null, null, 20, 'Core activation'),
  (10, 4, 3, 'the-hundred', 1, 90, 90, null, null, null, 20, 'Main Pilates · legs at about 45 degrees if the lower back stays flat'),
  (10, 4, 4, 'roll-up', 1, 10, 10, 5, 0, 5, 20, 'Main Pilates'),
  (10, 4, 5, 'single-leg-circles', 1, 10, 10, 3, 0, 3, 20, 'Main Pilates'),
  (10, 4, 6, 'criss-cross', 2, 12, 12, 1, 0, 1, 20, 'Main Pilates'),
  (10, 4, 7, 'shoulder-bridge', 2, 10, 10, 3, 2, 3, 20, 'Main Pilates'),
  (10, 4, 8, 'plank-leg-lift', 2, 8, 8, 2, 1, 2, 20, 'Main Pilates · plank variation'),
  (10, 4, 9, 'side-kick-series', 2, 12, 12, 3, 0, 3, 20, 'Main Pilates'),
  (10, 4, 10, 'swimming', 2, 40, 40, null, null, null, 20, 'Main Pilates'),
  (10, 4, 11, 'spine-stretch-forward', 1, 10, 10, 4, 0, 4, 15, 'Mobility & flexibility'),
  (10, 4, 12, 'mermaid-stretch', 1, 45, 45, null, null, null, 15, 'Mobility & flexibility'),
  (10, 4, 13, 'hip-flexor-stretch', 1, 60, 60, null, null, null, 15, 'Mobility & flexibility'),
  (10, 4, 14, 'childs-pose', 1, 60, 60, null, null, null, 15, 'Cooldown'),
  (11, 4, 1, 'pilates-breathing', 1, 60, 60, null, null, null, 15, 'Warm-up & breathing'),
  (11, 4, 2, 'dead-bug', 2, 12, 12, null, null, null, 20, 'Core activation'),
  (11, 4, 3, 'the-hundred', 1, 100, 100, null, null, null, 20, 'Main Pilates · legs at about 45 degrees if the lower back stays flat'),
  (11, 4, 4, 'roll-up', 1, 10, 10, 5, 1, 5, 20, 'Main Pilates'),
  (11, 4, 5, 'single-leg-circles', 1, 10, 10, 3, 0, 3, 20, 'Main Pilates'),
  (11, 4, 6, 'criss-cross', 2, 12, 12, 1, 0, 1, 20, 'Main Pilates'),
  (11, 4, 7, 'shoulder-bridge', 2, 10, 10, 3, 2, 3, 20, 'Main Pilates'),
  (11, 4, 8, 'plank-leg-lift', 2, 8, 8, 2, 1, 2, 20, 'Main Pilates · plank variation'),
  (11, 4, 9, 'side-kick-series', 2, 12, 12, 3, 0, 3, 20, 'Main Pilates'),
  (11, 4, 10, 'swimming', 2, 40, 40, null, null, null, 20, 'Main Pilates'),
  (11, 4, 11, 'spine-stretch-forward', 1, 10, 10, 4, 0, 4, 15, 'Mobility & flexibility'),
  (11, 4, 12, 'mermaid-stretch', 1, 45, 45, null, null, null, 15, 'Mobility & flexibility'),
  (11, 4, 13, 'hip-flexor-stretch', 1, 60, 60, null, null, null, 15, 'Mobility & flexibility'),
  (11, 4, 14, 'childs-pose', 1, 60, 60, null, null, null, 15, 'Cooldown'),
  (12, 4, 1, 'pilates-breathing', 1, 60, 60, null, null, null, 15, 'Warm-up & breathing'),
  (12, 4, 2, 'dead-bug', 2, 12, 12, null, null, null, 20, 'Core activation'),
  (12, 4, 3, 'the-hundred', 1, 100, 100, null, null, null, 20, 'Main Pilates · legs at about 45 degrees if the lower back stays flat'),
  (12, 4, 4, 'roll-up', 1, 10, 10, 5, 1, 5, 20, 'Main Pilates'),
  (12, 4, 5, 'single-leg-circles', 1, 10, 10, 3, 0, 3, 20, 'Main Pilates'),
  (12, 4, 6, 'criss-cross', 2, 14, 14, 1, 0, 1, 20, 'Main Pilates'),
  (12, 4, 7, 'shoulder-bridge', 2, 10, 10, 3, 2, 3, 20, 'Main Pilates'),
  (12, 4, 8, 'plank-leg-lift', 2, 10, 10, 2, 1, 2, 20, 'Main Pilates · plank variation'),
  (12, 4, 9, 'side-kick-series', 2, 12, 12, 3, 0, 3, 20, 'Main Pilates'),
  (12, 4, 10, 'swimming', 2, 45, 45, null, null, null, 20, 'Main Pilates'),
  (12, 4, 11, 'spine-stretch-forward', 1, 10, 10, 4, 0, 4, 15, 'Mobility & flexibility'),
  (12, 4, 12, 'mermaid-stretch', 1, 45, 45, null, null, null, 15, 'Mobility & flexibility'),
  (12, 4, 13, 'hip-flexor-stretch', 1, 60, 60, null, null, null, 15, 'Mobility & flexibility'),
  (12, 4, 14, 'childs-pose', 1, 60, 60, null, null, null, 15, 'Cooldown');

-- Scope: weeks 1–3 Mon / Wed / Fri, and every Thursday.
delete from public.program_exercises pe
where ((pe.week_number between 1 and 3 and pe.day_of_week in (1, 3, 5)) or pe.day_of_week = 4)
  and not exists (
    select 1 from new_plan np
    where np.week_number = pe.week_number and np.day_of_week = pe.day_of_week and np.exercise_id = pe.exercise_id
  );

update public.program_exercises pe set
  order_index        = np.order_index,
  sets               = np.sets,
  target_min         = np.target_min,
  target_max         = np.target_max,
  tempo_eccentric_s  = np.tempo_e,
  tempo_pause_s      = np.tempo_p,
  tempo_concentric_s = np.tempo_c,
  rest_seconds       = np.rest_seconds,
  notes              = np.notes
from new_plan np
where np.week_number = pe.week_number and np.day_of_week = pe.day_of_week and np.exercise_id = pe.exercise_id;

insert into public.program_exercises (
  week_number, day_of_week, order_index, exercise_id, sets, target_min, target_max,
  tempo_eccentric_s, tempo_pause_s, tempo_concentric_s, rest_seconds, notes
)
select np.week_number, np.day_of_week, np.order_index, np.exercise_id, np.sets, np.target_min, np.target_max,
       np.tempo_e, np.tempo_p, np.tempo_c, np.rest_seconds, np.notes
from new_plan np
where not exists (
  select 1 from public.program_exercises pe
  where pe.week_number = np.week_number and pe.day_of_week = np.day_of_week and pe.exercise_id = np.exercise_id
);

set constraints public.program_exercises_week_number_day_of_week_order_index_key immediate;

-- Sanity checks ------------------------------------------------------------------------------------
do $$
declare n int;
begin
  select count(*) into n from public.program_exercises where week_number between 1 and 3 and day_of_week in (1, 3, 5);
  if n <> 57 then raise exception 'weeks 1–3 strength should have 57 prescriptions, found %', n; end if;

  select count(*) into n from public.program_exercises where day_of_week = 4;
  if n <> (select count(*) from new_plan where day_of_week = 4) then
    raise exception 'Thursday prescriptions: expected %, found %', (select count(*) from new_plan where day_of_week = 4), n;
  end if;
  if exists (select 1 from public.program_exercises where day_of_week = 4 and exercise_id in
             (select id from public.exercise_library where equipment <> 'bodyweight')) then
    raise exception 'Mat Pilates must need no equipment';
  end if;
  -- Weeks 1–3 strength: one dumbbell only.
  if exists (
    select 1 from public.program_exercises pe join public.exercise_library e on e.id = pe.exercise_id
    where pe.week_number between 1 and 3 and pe.day_of_week in (1, 3, 5) and e.equipment = 'dumbbells'
      and e.id not in ('goblet-squat', 'single-leg-romanian-deadlift', 'one-arm-shoulder-press', 'one-arm-dumbbell-row',
                       'one-arm-floor-press', 'one-arm-bicep-curl', 'overhead-triceps-extension',
                       'dumbbell-romanian-deadlift', 'weighted-russian-twist')
  ) then raise exception 'weeks 1–3 strength contain an exercise that needs two dumbbells'; end if;
  -- Week 2 never adds sets AND reps on the same exercise (compared with week 1).
  if exists (
    select 1 from public.program_exercises a join public.program_exercises b
      on b.day_of_week = a.day_of_week and b.exercise_id = a.exercise_id and b.week_number = 2
    where a.week_number = 1 and a.day_of_week in (1, 3, 5)
      and b.sets > a.sets and (b.target_min > a.target_min or b.target_max > a.target_max)
  ) then raise exception 'week 2 increases both sets and reps of an exercise'; end if;
end;
$$;

commit;
