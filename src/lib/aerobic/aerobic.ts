/**
 * Aerobic / Senam BL logging and weekly cardio maths (pure; unit-tested; shared
 * by the form and the server).
 *
 * - Saturday is the cardio day: an aerobic / senam session counts for ONE
 *   scheduled Saturday (`scheduledDate`) or is an extra session (`null`). The
 *   schedule never shifts, a session can be logged from the Monday of its program
 *   week (catch-up allowed), never for a future date. A WALK logged for that
 *   Saturday completes it too (walking is an allowed alternative).
 * - Intensity is the TALK TEST (light / moderate / vigorous); RPE 1–10 is optional.
 * - General adult health targets (WHO / CDC): 150–300 min of moderate aerobic
 *   activity per week, or the equivalent (1 vigorous minute counts as 2 moderate
 *   minutes), plus strength training on at least 2 days. They are computed from
 *   the REAL logged minutes and intensity — never assumed from the schedule.
 *   Minutes without a recorded intensity are shown, but not counted as moderate.
 *
 * Imports use .ts extensions so the module runs under plain Node in tests.
 */
import { addDays, diffDays, isIsoDate, mondayOf, type IsoDate } from "../program/calendar.ts";
import { canCountFor, type ScheduledWalk } from "../walking/walking.ts";
import { youtubeId } from "../walking/guide.ts";

export const AEROBIC_CATEGORIES = ["senam_bl", "aerobic"] as const;
export type AerobicCategory = (typeof AEROBIC_CATEGORIES)[number];
export const CATEGORY_LABEL: Record<AerobicCategory, string> = { senam_bl: "Senam BL", aerobic: "Aerobic" };

export const INTENSITIES = ["light", "moderate", "vigorous"] as const;
export type Intensity = (typeof INTENSITIES)[number];
export const INTENSITY_INFO: Record<Intensity, { label: string; talk: string }> = {
  light: { label: "Light", talk: "You can talk or even sing easily." },
  moderate: { label: "Moderate", talk: "You can talk, but your breathing is faster." },
  vigorous: { label: "Vigorous", talk: "You can say only a few words before taking a breath." },
};

export const GUIDELINE = { aerobicMinutes: 150, aerobicMaxMinutes: 300, strengthDays: 2 } as const;
export const MAX_MINUTES = 300;
export const MAX_NOTES = 500;
export const MAX_TITLE = 150;
export const MAX_SAVED_VIDEOS = 30;

type Parsed<T> = { ok: true; value: T } | { ok: false; error: string };

// ---------------------------------------------------------------------------
// Log validation
// ---------------------------------------------------------------------------

export type AerobicInput = {
  activityDate: string;
  /** ISO date of the scheduled Saturday, or "" for an extra session. */
  scheduledDate: string;
  category: string;
  minutes: string;
  intensity: string;
  rpe: string;
  lowImpact: boolean;
  videoTitle: string;
  videoUrl: string;
  notes: string;
};

export type AerobicValue = {
  activityDate: IsoDate;
  scheduledDate: IsoDate | null;
  category: AerobicCategory;
  durationMinutes: number;
  intensity: Intensity;
  rpe: number | null;
  lowImpact: boolean;
  videoTitle: string | null;
  videoUrl: string | null;
  notes: string | null;
};

export type AerobicErrors = Partial<
  Record<"activityDate" | "scheduledDate" | "category" | "minutes" | "intensity" | "rpe" | "videoUrl" | "notes", string>
>;

export function parseMinutes(input: string): Parsed<number> {
  const raw = input.trim();
  if (raw === "") return { ok: false, error: "Enter how many minutes you did." };
  if (!/^\d+$/.test(raw)) return { ok: false, error: "Use a whole number of minutes." };
  const n = Number(raw);
  if (n <= 0) return { ok: false, error: "Minutes must be more than 0." };
  if (n > MAX_MINUTES) return { ok: false, error: "That's more than 5 hours — please check the minutes." };
  return { ok: true, value: n };
}

export function validateAerobic(
  input: AerobicInput,
  ctx: { today: IsoDate; saturdays: ScheduledWalk[]; loggedDates: ReadonlySet<IsoDate>; editingScheduledDate?: IsoDate | null },
): { ok: true; value: AerobicValue } | { ok: false; errors: AerobicErrors } {
  const errors: AerobicErrors = {};

  let date: IsoDate | null = null;
  if (!isIsoDate(input.activityDate)) errors.activityDate = "Choose a valid date.";
  else if (diffDays(input.activityDate, ctx.today) > 0) errors.activityDate = "The date can't be in the future.";
  else date = input.activityDate;

  const minutes = parseMinutes(input.minutes);
  if (!minutes.ok) errors.minutes = minutes.error;

  if (!(AEROBIC_CATEGORIES as readonly string[]).includes(input.category)) errors.category = "Choose Senam BL or Aerobic.";
  if (!(INTENSITIES as readonly string[]).includes(input.intensity)) errors.intensity = "Choose how hard it felt (talk test).";

  let rpe: number | null = null;
  if (input.rpe.trim() !== "") {
    const n = Number(input.rpe);
    if (!Number.isInteger(n) || n < 1 || n > 10) errors.rpe = "Effort (RPE) is a whole number from 1 to 10.";
    else rpe = n;
  }

  let videoUrl: string | null = null;
  let videoTitle: string | null = null;
  if (input.videoUrl.trim() !== "") {
    if (youtubeId(input.videoUrl.trim()) === null) errors.videoUrl = "Only YouTube links are supported.";
    else {
      videoUrl = input.videoUrl.trim().slice(0, 300);
      videoTitle = input.videoTitle.trim().slice(0, MAX_TITLE) || null;
    }
  }

  const notes = input.notes.trim();
  if (notes.length > MAX_NOTES) errors.notes = "Notes are too long (max 500 characters).";

  let scheduledDate: IsoDate | null = null;
  if (input.scheduledDate !== "") {
    const day = ctx.saturdays.find((d) => d.alternative && d.date === input.scheduledDate);
    if (!day) errors.scheduledDate = "That isn't one of your program Saturdays.";
    else if (ctx.loggedDates.has(day.date) && day.date !== (ctx.editingScheduledDate ?? null)) {
      errors.scheduledDate = `Saturday ${day.date} already has a session. Log this one as an extra session instead.`;
    } else if (date !== null && !canCountFor(day, date)) {
      errors.scheduledDate = "A session can't count for a program week that hadn't started yet.";
    } else scheduledDate = day.date;
  }

  if (Object.keys(errors).length > 0 || date === null || !minutes.ok) return { ok: false, errors };
  return {
    ok: true,
    value: {
      activityDate: date,
      scheduledDate,
      category: input.category as AerobicCategory,
      durationMinutes: minutes.value,
      intensity: input.intensity as Intensity,
      rpe,
      lowImpact: input.lowImpact,
      videoTitle,
      videoUrl,
      notes: notes === "" ? null : notes,
    },
  };
}

/** Scheduled Saturdays a session done on `activityDate` may count for (week started, not logged yet). */
export function openSaturdays(
  saturdays: ScheduledWalk[],
  loggedDates: ReadonlySet<IsoDate>,
  activityDate: IsoDate,
  editingScheduledDate: IsoDate | null = null,
): ScheduledWalk[] {
  return saturdays.filter(
    (d) => d.alternative && canCountFor(d, activityDate) && (!loggedDates.has(d.date) || d.date === editingScheduledDate),
  );
}

/** Default for the form: this week's Saturday when it is open and not in the future, else extra. */
export function defaultSaturday(open: ScheduledWalk[], activityDate: IsoDate): IsoDate | null {
  const thisWeek = open.filter((d) => mondayOf(d.date) === mondayOf(activityDate) && diffDays(activityDate, d.date) >= 0);
  return thisWeek.length > 0 ? thisWeek[thisWeek.length - 1].date : null;
}

// ---------------------------------------------------------------------------
// Saved videos (the owner's own links; nothing is invented)
// ---------------------------------------------------------------------------

export type VideoInput = { category: string; title: string; url: string };

export function validateVideo(input: VideoInput, existingUrls: readonly string[]): Parsed<{ category: AerobicCategory; title: string; url: string; id: string }> {
  if (!(AEROBIC_CATEGORIES as readonly string[]).includes(input.category)) return { ok: false, error: "Choose Senam BL or Aerobic." };
  const id = youtubeId(input.url.trim());
  if (id === null) return { ok: false, error: "Paste a YouTube video link (youtube.com/watch?v=… or youtu.be/…)." };
  const title = input.title.trim();
  if (title.length > MAX_TITLE) return { ok: false, error: "The title is too long (max 150 characters)." };
  const url = `https://www.youtube.com/watch?v=${id}`; // normalised, no tracking parameters
  if (existingUrls.includes(url)) return { ok: false, error: "This video is already saved." };
  if (existingUrls.length >= MAX_SAVED_VIDEOS) return { ok: false, error: "You can save up to 30 videos. Remove one first." };
  return { ok: true, value: { category: input.category as AerobicCategory, title, url, id } };
}

// ---------------------------------------------------------------------------
// Weekly cardio vs the general health targets (real minutes only)
// ---------------------------------------------------------------------------

export type CardioEntry = {
  activityDate: IsoDate;
  minutes: number;
  /** Talk-test level; null = not recorded (not counted as moderate). */
  intensity: Intensity | null;
  source: "walking" | "aerobic";
};

/** Moderate-equivalent minutes: moderate ×1, vigorous ×2, light and unrecorded ×0. */
export function moderateEquivalent(minutes: number, intensity: Intensity | null): number {
  return intensity === "moderate" ? minutes : intensity === "vigorous" ? minutes * 2 : 0;
}

export type CardioWeek = {
  totalMinutes: number;
  walkingMinutes: number;
  aerobicMinutes: number;
  lightMinutes: number;
  moderateMinutes: number;
  vigorousMinutes: number;
  /** Logged without an intensity: shown, but not counted towards the 150 minutes. */
  unrecordedMinutes: number;
  /** moderate + 2 × vigorous */
  equivalentMinutes: number;
  /** 0–100, capped; share of the 150-minute minimum. */
  progressPct: number;
  meetsMinimum: boolean;
};

export function cardioWeek(entries: readonly CardioEntry[], weekStart: IsoDate): CardioWeek {
  const weekEnd = addDays(weekStart, 6);
  const inWeek = entries.filter((e) => e.activityDate >= weekStart && e.activityDate <= weekEnd);
  const sum = (pred: (e: CardioEntry) => boolean) => inWeek.filter(pred).reduce((n, e) => n + e.minutes, 0);
  const equivalent = inWeek.reduce((n, e) => n + moderateEquivalent(e.minutes, e.intensity), 0);
  return {
    totalMinutes: sum(() => true),
    walkingMinutes: sum((e) => e.source === "walking"),
    aerobicMinutes: sum((e) => e.source === "aerobic"),
    lightMinutes: sum((e) => e.intensity === "light"),
    moderateMinutes: sum((e) => e.intensity === "moderate"),
    vigorousMinutes: sum((e) => e.intensity === "vigorous"),
    unrecordedMinutes: sum((e) => e.intensity === null),
    equivalentMinutes: equivalent,
    progressPct: Math.min(100, Math.round((equivalent / GUIDELINE.aerobicMinutes) * 100)),
    meetsMinimum: equivalent >= GUIDELINE.aerobicMinutes,
  };
}

/** Session minutes the week's PLAN asks for (Tuesday + Saturday targets). Not what was done. */
export function plannedCardioMinutes(days: readonly { activity: string; targetMin?: number; targetMax?: number }[]): { min: number; max: number } {
  return days
    .filter((d) => d.activity === "walking" || d.activity === "aerobic")
    .reduce((acc, d) => ({ min: acc.min + (d.targetMin ?? 0), max: acc.max + (d.targetMax ?? 0) }), { min: 0, max: 0 });
}

export type StrengthWeek = { days: number; target: number; meetsMinimum: boolean };

/** Strength training days actually completed in the week (Mat Pilates is not strength training). */
export function strengthWeek(completedStrengthDays: number): StrengthWeek {
  return { days: completedStrengthDays, target: GUIDELINE.strengthDays, meetsMinimum: completedStrengthDays >= GUIDELINE.strengthDays };
}

export function formatMinutes(minutes: number): string {
  if (minutes < 60) return `${minutes} min`;
  const h = Math.floor(minutes / 60);
  const m = minutes % 60;
  return m === 0 ? `${h} h` : `${h} h ${m} min`;
}
