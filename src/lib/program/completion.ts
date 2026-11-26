/**
 * Program completion from real records (pure; unit-tested).
 *
 * Plan per week: 3 strength (Mon/Wed/Fri) + 1 Mat Pilates (Thu) + 1 walking (Tue)
 * + 1 aerobic (Sat) = 6 planned activities, Sunday is rest → 72 over 12 weeks.
 *
 * A day counts as completed only when a record of the MATCHING activity exists
 * for that date: a completed Pilates session completes Thursday's Pilates and
 * nothing else — it is never counted as a strength workout, and cardio never
 * is either. Saturday's aerobic day is completed by an aerobic session OR by a
 * walk logged for that Saturday (walking is an allowed alternative).
 */
import { PROGRAM_DAYS, addDays, diffDays, isoDayOfWeek, type IsoDate } from "./calendar.ts";
import { RECOVERY_CONFIGURED, WEEKLY_SCHEDULE, isStrengthDay, type ActivityType } from "./schedule.ts";

/** The fixed activity for a calendar date — depends only on the weekday. */
export function activityForDate(date: IsoDate): ActivityType {
  return WEEKLY_SCHEDULE[isoDayOfWeek(date) - 1].activity;
}

export type ActivityRecords = {
  /** "YYYY-MM-DD|activity" of completed workout sessions (strength or Mat Pilates). */
  completedSessions: Set<string>;
  /** Scheduled cardio days (Tue walking; Sat as the walking alternative) that have a logged walk counting for them. */
  walkDates: Set<IsoDate>;
  /** Scheduled Saturdays that have a logged aerobic / senam session. */
  aerobicDates: Set<IsoDate>;
};

export function sessionKey(date: IsoDate, activity: ActivityType): string {
  return `${date}|${activity}`;
}

export function isDayCompleted(records: ActivityRecords, date: IsoDate, activity: ActivityType): boolean {
  if (activity === "rest") return false;
  if (activity === "walking") return records.walkDates.has(date);
  if (activity === "aerobic") return records.aerobicDates.has(date) || records.walkDates.has(date);
  return records.completedSessions.has(sessionKey(date, activity));
}

export type CompletionCount = {
  completed: number;
  planned: number;
  /** Planned days up to and including today. */
  plannedToDate: number;
};

export type ProgramCompletion = {
  /** Strength + Mat Pilates + walking + aerobic. */
  total: CompletionCount;
  /** Legacy: the old recovery day is no longer scheduled; kept so older callers still compile. */
  recoveryConfigured: boolean;
  strength: CompletionCount;
  pilates: CompletionCount;
  walking: CompletionCount;
  aerobic: CompletionCount;
  recovery: CompletionCount;
};

type Category = "strength" | "pilates" | "walking" | "aerobic" | "recovery";

function categoryOf(activity: ActivityType): Category | null {
  if (activity === "rest") return null;
  if (isStrengthDay(activity)) return "strength";
  if (activity === "pilates") return "pilates";
  if (activity === "walking") return "walking";
  if (activity === "aerobic") return "aerobic";
  return "recovery";
}

export function programCompletion(
  startDate: IsoDate,
  today: IsoDate,
  records: ActivityRecords,
): ProgramCompletion {
  const zero = (): CompletionCount => ({ completed: 0, planned: 0, plannedToDate: 0 });
  const result: ProgramCompletion = {
    total: zero(),
    recoveryConfigured: RECOVERY_CONFIGURED,
    strength: zero(),
    pilates: zero(),
    walking: zero(),
    aerobic: zero(),
    recovery: zero(),
  };

  for (let offset = 0; offset < PROGRAM_DAYS; offset++) {
    const date = addDays(startDate, offset);
    const activity = activityForDate(date);
    const category = categoryOf(activity);
    if (!category) continue;

    const reached = diffDays(date, today) <= 0;
    const done = isDayCompleted(records, date, activity);
    const buckets = category === "recovery" && !RECOVERY_CONFIGURED ? [result.recovery] : [result.total, result[category]];
    for (const bucket of buckets) {
      bucket.planned += 1;
      // A workout done early (before its date) is "due" too, so completed ≤ planned to date.
      if (reached || done) bucket.plannedToDate += 1;
      if (done) bucket.completed += 1;
    }
  }
  return result;
}
