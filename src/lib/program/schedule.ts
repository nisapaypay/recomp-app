/**
 * The fixed RECOMP weekly schedule and the 12-week phase map.
 *
 * The schedule never shifts: a missed Monday is "missed", and Tuesday is
 * still Walking.
 *
 *   Mon Lower Body · Tue Walking · Wed Upper Body + Core ·
 *   Thu Intermediate Mat Pilates + Mobility · Fri Full Body + Core ·
 *   Sat Aerobic / Senam BL (walking is an allowed alternative) · Sun Rest
 *
 * Strength and Mat Pilates are run by the workout engine (workout sessions);
 * walking and aerobic are logged cardio. They are separate categories in every
 * count: a Pilates session is never a strength workout, and cardio is never
 * counted as one.
 */

export type DayOfWeek = 1 | 2 | 3 | 4 | 5 | 6 | 7; // ISO: 1 = Monday … 7 = Sunday

export type ActivityType =
  | "lower_body"
  | "walking"
  | "upper_body_core"
  | "recovery" // legacy: replaced by Mat Pilates on Thursday; kept so old data still parses
  | "full_body_core"
  | "pilates"
  | "aerobic"
  | "rest";

export type ScheduleDay = {
  day: DayOfWeek;
  shortLabel: string;
  label: string;
  activity: ActivityType;
  activityLabel: string;
};

export const WEEKLY_SCHEDULE: readonly ScheduleDay[] = [
  { day: 1, shortLabel: "Mon", label: "Monday", activity: "lower_body", activityLabel: "Lower Body" },
  { day: 2, shortLabel: "Tue", label: "Tuesday", activity: "walking", activityLabel: "Walking" },
  { day: 3, shortLabel: "Wed", label: "Wednesday", activity: "upper_body_core", activityLabel: "Upper Body & Core" },
  { day: 4, shortLabel: "Thu", label: "Thursday", activity: "pilates", activityLabel: "Mat Pilates & Mobility" },
  { day: 5, shortLabel: "Fri", label: "Friday", activity: "full_body_core", activityLabel: "Full Body & Core" },
  { day: 6, shortLabel: "Sat", label: "Saturday", activity: "aerobic", activityLabel: "Aerobic / Senam BL" },
  { day: 7, shortLabel: "Sun", label: "Sunday", activity: "rest", activityLabel: "Rest" },
] as const;

export type TrainingPhase = {
  id: "adaptation" | "volume" | "difficulty" | "beginner_strength" | "progressive_overload" | "strengthening";
  name: string;
  firstWeek: number;
  lastWeek: number;
  /** What this phase asks of you (shown on the program and workout screens). */
  guidance: string;
};

/**
 * Weeks 1–3 use ONE 3 kg dumbbell + bodyweight and progress week by week.
 * Week 4 onwards is still the earlier plan; its equipment is decided after week 3.
 */
export const TRAINING_PHASES: readonly TrainingPhase[] = [
  {
    id: "adaptation",
    name: "Adaptation & Technique",
    firstWeek: 1,
    lastWeek: 1,
    guidance:
      "Technique first. Use the prescribed sets and reps and stop each set with 2–3 good reps still in reserve. Rest 60–90 seconds between sets. Pilates: learn the breathing and the flow.",
  },
  {
    id: "volume",
    name: "Increase Volume",
    firstWeek: 2,
    lastWeek: 2,
    guidance:
      "Add reps OR one set when your technique and recovery allow it — never both on the same exercise. If something still feels too easy, answer \"Too easy\" after the workout. Pilates: smoother control and a little more time.",
  },
  {
    id: "difficulty",
    name: "Increase Difficulty",
    firstWeek: 3,
    lastWeek: 3,
    guidance:
      "Keep the volume and make it harder: a slower 4-second lowering on lunge and Romanian deadlift, 2-second pauses where the muscle works hardest, longer holds. Do not push if your form slips. At the end of this week decide whether 3 kg is still challenging enough.",
  },
  {
    id: "beginner_strength",
    name: "Beginner Strength",
    firstWeek: 4,
    lastWeek: 4,
    guidance: "Equipment is reviewed after week 3. This week still follows the earlier plan.",
  },
  {
    id: "progressive_overload",
    name: "Progressive Overload",
    firstWeek: 5,
    lastWeek: 8,
    guidance: "More sets and a little more volume. Equipment is reviewed after week 3.",
  },
  {
    id: "strengthening",
    name: "Strengthening",
    firstWeek: 9,
    lastWeek: 12,
    guidance: "Build on what you have gained. Equipment is reviewed after week 3.",
  },
] as const;

export const PROGRAM_WEEKS = 12;

/** Official body-measurement weeks. */
export const MEASUREMENT_WEEKS = [1, 4, 8, 12] as const;

/**
 * late   = past, not done, still in the same program week (catch-up available)
 * missed = past, not done, an earlier program week (catch-up still possible for strength)
 */
export type ScheduleStatus = "upcoming" | "today" | "completed" | "late" | "missed" | "rest" | "not_configured";

/**
 * Thursday recovery can't be logged until its routine is approved by the
 * owner (Phase 9). Until then recovery days are "Not configured": never
 * counted as planned, completed, late or missed. Flip to true when the
 * recovery routine ships.
 */
export const RECOVERY_CONFIGURED = false;

/** Activities that count toward completion (planned / done). */
export function countsTowardCompletion(activity: ActivityType): boolean {
  if (activity === "rest") return false;
  if (activity === "recovery") return RECOVERY_CONFIGURED;
  return true;
}

/** Mat Pilates is run by the workout engine, but it is NOT a strength workout. */
export function isPilatesDay(activity: ActivityType): boolean {
  return activity === "pilates";
}

/** A day with a startable workout session: strength or Mat Pilates. */
export function isWorkoutDay(activity: ActivityType): boolean {
  return isStrengthDay(activity) || isPilatesDay(activity);
}

/** Cardio days: Tuesday walking and Saturday aerobic (walking may stand in for it). */
export function isCardioDay(activity: ActivityType): boolean {
  return activity === "walking" || activity === "aerobic";
}

/** Short rest between Pilates exercises; the flow should feel continuous (strength uses 60 s). */
export const PILATES_TRANSITION_SECONDS = 15;

export function isStrengthDay(activity: ActivityType): boolean {
  return (
    activity === "lower_body" ||
    activity === "upper_body_core" ||
    activity === "full_body_core"
  );
}
