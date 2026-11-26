/**
 * Independent transcription of the 12-week program from the RECOMP master
 * prompt (section 8). Used by `pnpm test:db` to verify the SQL seed data.
 * Format: [exercise name, sets, targetMin, targetMax]  (targets per side; seconds for Plank)
 * Keep this file written from the master prompt, NOT copied from the seed.
 *
 * Weeks 1–3 were replaced by the "single 3 kg dumbbell" update (migration 15),
 * transcribed here from that request. Weeks 4–12 are still the original plan
 * (their equipment is decided after week 3).
 */

// ---- Weeks 1–3: ONE 3 kg dumbbell + bodyweight (revised plan with 2–3 set ranges) ----------------
// Week 1 = prescription as requested (low end of every 2–3 set range).
// Week 2 = ADD REPS *or* ADD A SET (never both on one exercise): range exercises go 2 → 3 sets, the rest get +2 reps.
// Week 3 = same volume as week 2, harder tempo / pause (+5 s on holds).
const WEEK1 = {
  1: [["Goblet Squat", 3, 12, 15], ["Single-Leg Glute Bridge", 3, 12, 12], ["Reverse Lunge", 3, 10, 12], ["Single-Leg Romanian Deadlift", 3, 10, 12], ["Single-Leg Calf Raise", 2, 15, 15]],
  3: [["One-Arm Shoulder Press", 2, 10, 12], ["One-Arm Dumbbell Row", 3, 12, 15], ["One-Arm Floor Press", 2, 10, 12], ["One-Arm Bicep Curl", 2, 12, 12], ["Overhead Triceps Extension", 2, 12, 15], ["Dead Bug", 3, 10, 10], ["Side Plank", 2, 20, 30]],
  5: [["Goblet Squat", 3, 12, 12], ["Dumbbell Romanian Deadlift", 3, 15, 15], ["Reverse Lunge", 2, 10, 10], ["One-Arm Dumbbell Row", 3, 12, 12], ["Push-up", 2, 8, 12], ["Weighted Russian Twist", 2, 12, 12], ["Plank", 2, 30, 45]],
};
const WEEK2 = {
  1: [["Goblet Squat", 3, 14, 17], ["Single-Leg Glute Bridge", 3, 14, 14], ["Reverse Lunge", 3, 12, 14], ["Single-Leg Romanian Deadlift", 3, 12, 14], ["Single-Leg Calf Raise", 3, 15, 15]],
  3: [["One-Arm Shoulder Press", 3, 10, 12], ["One-Arm Dumbbell Row", 3, 14, 17], ["One-Arm Floor Press", 3, 10, 12], ["One-Arm Bicep Curl", 2, 14, 14], ["Overhead Triceps Extension", 2, 14, 17], ["Dead Bug", 3, 12, 12], ["Side Plank", 3, 20, 30]],
  5: [["Goblet Squat", 3, 14, 14], ["Dumbbell Romanian Deadlift", 3, 17, 17], ["Reverse Lunge", 3, 10, 10], ["One-Arm Dumbbell Row", 3, 14, 14], ["Push-up", 3, 8, 12], ["Weighted Russian Twist", 3, 12, 12], ["Plank", 3, 30, 45]],
};
const WEEK3 = {
  1: WEEK2[1],
  3: [["One-Arm Shoulder Press", 3, 10, 12], ["One-Arm Dumbbell Row", 3, 14, 17], ["One-Arm Floor Press", 3, 10, 12], ["One-Arm Bicep Curl", 2, 14, 14], ["Overhead Triceps Extension", 2, 14, 17], ["Dead Bug", 3, 12, 12], ["Side Plank", 3, 25, 35]],
  5: [["Goblet Squat", 3, 14, 14], ["Dumbbell Romanian Deadlift", 3, 17, 17], ["Reverse Lunge", 3, 10, 10], ["One-Arm Dumbbell Row", 3, 14, 14], ["Push-up", 3, 8, 12], ["Weighted Russian Twist", 3, 12, 12], ["Plank", 3, 35, 50]],
};

// Tempos [lowering, pause, lifting] per exercise per week (null = library default / timed hold).
const T = (a, b, c) => [a, b, c];
export const PROGRAM_TEMPOS = {
  1: {
    1: [T(4, 1, 1), T(2, 2, 2), T(3, 1, 1), T(3, 1, 1), T(2, 1, 2)],
    3: [T(2, 1, 2), T(2, 1, 2), T(3, 1, 1), T(2, 1, 2), T(3, 1, 2), null, null],
    5: [T(4, 1, 1), T(3, 1, 1), T(3, 1, 1), T(2, 1, 2), T(3, 1, 1), T(2, 0, 2), null],
  },
  2: {
    1: [T(4, 1, 1), T(2, 2, 2), T(3, 1, 1), T(3, 1, 1), T(2, 1, 2)],
    3: [T(2, 1, 2), T(2, 1, 2), T(3, 1, 1), T(2, 1, 2), T(3, 1, 2), null, null],
    5: [T(4, 1, 1), T(3, 1, 1), T(3, 1, 1), T(2, 1, 2), T(3, 1, 1), T(2, 0, 2), null],
  },
  // Week 3: 4 s lowering on lunge / Romanian deadlift (squat is already 4 s), a 2 s pause at the bottom of squat / lunge /
  // floor press / push-up and at the top of bridge, calf raise, curl, press and row.
  3: {
    1: [T(4, 2, 1), T(2, 2, 2), T(4, 2, 1), T(4, 1, 1), T(2, 2, 2)],
    3: [T(2, 2, 2), T(2, 2, 2), T(3, 2, 1), T(2, 2, 2), T(3, 2, 2), null, null],
    5: [T(4, 2, 1), T(4, 1, 1), T(4, 2, 1), T(2, 2, 2), T(3, 2, 1), T(2, 0, 2), null],
  },
};

/** Equipment rule for weeks 1–3: bodyweight, or an exercise doable with ONE dumbbell. */
export const SINGLE_DUMBBELL_EXERCISES = [
  "Goblet Squat", "Single-Leg Romanian Deadlift", "One-Arm Shoulder Press", "One-Arm Dumbbell Row", "One-Arm Floor Press",
  "One-Arm Bicep Curl", "Overhead Triceps Extension", "Dumbbell Romanian Deadlift", "Weighted Russian Twist",
];

// ---- Week 4 (still the original two-dumbbell plan; to be reviewed after week 3) ------
const WEEK4 = {
  1: [["Goblet Squat", 2, 12, 12], ["Dumbbell Glute Bridge", 2, 15, 15], ["Dumbbell Reverse Lunge", 2, 10, 10], ["Donkey Kick", 2, 15, 15], ["Dumbbell Calf Raise", 2, 15, 15]],
  3: [["Shoulder Press", 2, 10, 10], ["One-Arm Dumbbell Row", 2, 12, 12], ["Bicep Curl", 2, 12, 12], ["Lateral Raise", 2, 10, 10], ["Overhead Triceps Extension", 2, 12, 12], ["Dead Bug", 2, 10, 10]],
  5: [["Sumo Squat", 2, 12, 12], ["Dumbbell Romanian Deadlift", 2, 12, 12], ["Bent-Over Row", 2, 12, 12], ["Side-Lying Leg Raise", 2, 15, 15], ["Dumbbell Glute Bridge", 2, 15, 15], ["Plank", 2, 20, 20]],
};

const W5_8 = {
  1: [["Goblet Squat", 3, 12, 15], ["Dumbbell Glute Bridge", 3, 15, 15], ["Dumbbell Reverse Lunge", 3, 10, 10], ["Donkey Kick", 2, 15, 15], ["Dumbbell Calf Raise", 3, 15, 15]],
  3: [["Shoulder Press", 3, 10, 12], ["One-Arm Dumbbell Row", 3, 12, 12], ["Bicep Curl", 2, 12, 12], ["Lateral Raise", 2, 12, 12], ["Overhead Triceps Extension", 2, 12, 12], ["Dead Bug", 3, 10, 10]],
  5: [["Dumbbell Sumo Squat", 3, 12, 15], ["Dumbbell Romanian Deadlift", 3, 12, 12], ["Bent-Over Row", 3, 12, 12], ["Side-Lying Leg Raise", 2, 15, 15], ["Dumbbell Glute Bridge", 3, 15, 15], ["Plank", 3, 20, 30]],
};

const W9_12 = {
  1: [["Goblet Squat", 3, 15, 15], ["Dumbbell Glute Bridge", 3, 15, 15], ["Dumbbell Reverse Lunge", 3, 12, 12], ["Donkey Kick", 3, 15, 15], ["Dumbbell Calf Raise", 3, 15, 15]],
  3: [["Shoulder Press", 3, 10, 12], ["One-Arm Dumbbell Row", 3, 12, 12], ["Bicep Curl", 3, 12, 12], ["Lateral Raise", 2, 12, 12], ["Overhead Triceps Extension", 3, 12, 12], ["Dead Bug", 3, 12, 12]],
  5: [["Dumbbell Sumo Squat", 3, 15, 15], ["Dumbbell Romanian Deadlift", 3, 15, 15], ["Bent-Over Row", 3, 12, 12], ["Side-Lying Leg Raise", 3, 15, 15], ["Dumbbell Glute Bridge", 3, 15, 15], ["Plank", 3, 30, 30]],
};

export function strengthDaysForWeek(week) {
  if (week === 1) return WEEK1;
  if (week === 2) return WEEK2;
  if (week === 3) return WEEK3;
  if (week === 4) return WEEK4;
  if (week <= 8) return W5_8;
  return W9_12;
}

/** Cardio session targets [min, max] minutes for Tuesday walking (2) and Saturday aerobic (6). */
export function walkingForWeek(week) {
  // Session TARGETS (minutes), not video lengths: Tuesday walking and Saturday aerobic, growing gradually.
  if (week <= 2) return { 2: [25, 30], 6: [20, 25] };
  if (week <= 8) return { 2: [25, 35], 6: [20, 30] };
  return { 2: [30, 35], 6: [25, 30] };
}

export const SCHEDULE = ["lower_body", "walking", "upper_body_core", "pilates", "full_body_core", "aerobic", "rest"];

/** Exercises performed per side / per direction. */
export const UNILATERAL = [
  "Reverse Lunge", "Donkey Kick", "Bird Dog", "Dead Bug", "Side-Lying Leg Raise", "Standing Knee Raise",
  "Dumbbell Reverse Lunge", "One-Arm Dumbbell Row",
  // single-dumbbell update
  "Single-Leg Glute Bridge", "Single-Leg Romanian Deadlift", "Single-Leg Calf Raise", "One-Arm Shoulder Press",
  "One-Arm Floor Press", "One-Arm Bicep Curl", "Side Plank", "Weighted Russian Twist",
  // Mat Pilates
  "Single-Leg Circles", "Shoulder Bridge", "Side Kick Series", "Plank Leg Lift", "Hip Flexor Stretch", "Mermaid Stretch",
];
export const PER_DIRECTION = ["Arm Circles"];

/** Timed holds (measured in seconds). */
export const TIMED = ["Plank", "Side Plank", "Pilates Breathing", "The Hundred", "Swimming", "Hip Flexor Stretch", "Mermaid Stretch", "Child's Pose"];

/**
 * Exercises of the original plan that no week uses any more. They stay in the library (past workouts
 * refer to them) but the program no longer prescribes them.
 */
export const RETIRED_FROM_PROGRAM = [
  "Bodyweight Squat", "Glute Bridge", "Calf Raise", "Wall Push Up", "Arm Circles", "Bird Dog", "Prone W Raise", "Standing Knee Raise",
];

/** Mat Pilates (Thursday): the five stages and the exercises that must appear. */
export const PILATES = {
  first: "Pilates Breathing",
  last: "Child's Pose",
  mustInclude: ["Pilates Breathing", "Dead Bug", "The Hundred", "Roll Up", "Single-Leg Circles", "Shoulder Bridge", "Side Kick Series", "Swimming", "Spine Stretch Forward", "Hip Flexor Stretch", "Child's Pose"],
  minExercises: 11,
  maxExercises: 14,
};
/** Every Pilates / mobility exercise added for Thursday (all bodyweight, never adaptively changed). */
export const PILATES_EXERCISES = [
  "Pilates Breathing", "The Hundred", "Roll Up", "Single-Leg Circles", "Single-Leg Stretch", "Double-Leg Stretch", "Criss Cross",
  "Shoulder Bridge", "Side Kick Series", "Swimming", "Plank Leg Lift", "Spine Stretch Forward", "Hip Flexor Stretch", "Mermaid Stretch", "Child's Pose",
];
