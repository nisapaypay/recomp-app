/**
 * When may a scheduled workout be started? (pure; mirrored by the database
 * function `start_workout_session`, which is the real enforcement.)
 *
 * "Workout" = strength or Mat Pilates (both run by the workout engine).
 * - Today's workout: yes.
 * - A past workout that isn't completed: yes, as a catch-up. It is
 *   recorded for its ORIGINAL scheduled date; the calendar never shifts.
 * - The NEXT workout may be started early (e.g. Friday's on Thursday after
 *   Thursday's Pilates). It is recorded for its scheduled date. Only the next
 *   one: a workout further ahead stays "not yet" while an earlier workout
 *   (today or later) is still open, so adaptive progression keeps its order.
 * - Walking, aerobic and rest days are not started here (they are logged).
 * - Only one active workout session at a time.
 */
import { addDays, diffDays, todayIn, PROGRAM_TIMEZONE, type IsoDate } from "./calendar.ts";
import { isWorkoutDay, type ActivityType } from "./schedule.ts";
import { activityForDate } from "./completion.ts";

export type StartAvailability =
  | { kind: "available"; catchUp: false }
  | { kind: "available"; catchUp: true; daysLate: number }
  | { kind: "available"; catchUp: false; early: true; daysEarly: number }
  | { kind: "not_yet"; availableOn: IsoDate }
  | { kind: "completed" }
  | { kind: "active_elsewhere" }
  | { kind: "not_a_workout" }
  | { kind: "outside_program" };

export function workoutStartAvailability(args: {
  date: IsoDate;
  today: IsoDate;
  activity: ActivityType;
  completed: boolean;
  /** The user already has an active session for a DIFFERENT scheduled day / activity. */
  activeElsewhere: boolean;
  programStart: IsoDate;
  programEnd: IsoDate;
  /** An uncompleted workout (strength or Pilates) is scheduled from today up to (not incl.) `date`. */
  openStrengthBefore?: boolean;
}): StartAvailability {
  if (!isWorkoutDay(args.activity)) return { kind: "not_a_workout" };
  if (diffDays(args.date, args.programStart) < 0 || diffDays(args.date, args.programEnd) > 0) {
    return { kind: "outside_program" };
  }
  if (args.completed) return { kind: "completed" };
  const delta = diffDays(args.date, args.today);
  if (delta > 0 && args.openStrengthBefore !== false) return { kind: "not_yet", availableOn: args.date };
  if (args.activeElsewhere) return { kind: "active_elsewhere" };
  if (delta > 0) return { kind: "available", catchUp: false, early: true, daysEarly: delta };
  return delta === 0 ? { kind: "available", catchUp: false } : { kind: "available", catchUp: true, daysLate: -delta };
}

/**
 * True when a workout (strength or Mat Pilates) scheduled on [today, date) isn't
 * completed yet (mirrors the database check in start_workout_session, migrations 14 + 16).
 */
export function openStrengthBefore(date: IsoDate, today: IsoDate, isCompleted: (d: IsoDate, a: ActivityType) => boolean): boolean {
  for (let d = today; diffDays(d, date) < 0; d = addDays(d, 1)) {
    const activity = activityForDate(d);
    if (isWorkoutDay(activity) && !isCompleted(d, activity)) return true;
  }
  return false;
}

/** Calendar date (program timezone) on which a timestamp falls. */
export function performedDate(performedAt: string, timeZone: string = PROGRAM_TIMEZONE): IsoDate {
  return todayIn(timeZone, new Date(performedAt));
}

/** True when the workout was performed on a later day than scheduled. */
export function isCatchUp(scheduledDate: IsoDate, performedAt: string | null): boolean {
  return performedAt !== null && diffDays(performedDate(performedAt), scheduledDate) > 0;
}
