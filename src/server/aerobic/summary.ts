import "server-only";

import { cache } from "react";
import {
  cardioWeek,
  plannedCardioMinutes,
  strengthWeek,
  type CardioEntry,
  type CardioWeek,
  type StrengthWeek,
} from "@/lib/aerobic/aerobic";
import { mondayOf, type IsoDate } from "@/lib/program/calendar";
import { isStrengthDay } from "@/lib/program/schedule";
import { getCurrentProgram, getToday } from "@/server/program/queries";
import { getProgramOverview, getWeekView } from "@/server/program/view";
import { getWalks } from "@/server/walking/queries";
import { getAerobicSessions } from "./queries";

export type CardioWeekSummary = {
  weekStart: IsoDate;
  /** Program week number, or null outside the program. */
  week: number | null;
  cardio: CardioWeek;
  /** Session minutes the plan asks for this week (Tue + Sat targets); null outside the program. */
  planned: { min: number; max: number } | null;
  strength: StrengthWeek;
};

/**
 * This week's cardio and strength against the general health targets. Real
 * records only: minutes come from logged walks and aerobic sessions with their
 * intensity; strength counts COMPLETED strength sessions (Mat Pilates is not).
 */
export const getCardioWeekSummary = cache(async (): Promise<CardioWeekSummary> => {
  const today = await getToday();
  const weekStart = mondayOf(today);
  const [walks, aerobic, program] = await Promise.all([getWalks(weekStart), getAerobicSessions(weekStart), getCurrentProgram()]);

  const entries: CardioEntry[] = [
    ...walks.map((w) => ({ activityDate: w.activityDate, minutes: w.durationMinutes, intensity: w.intensity, source: "walking" as const })),
    ...aerobic.map((a) => ({ activityDate: a.activityDate, minutes: a.durationMinutes, intensity: a.intensity, source: "aerobic" as const })),
  ];

  let week: number | null = null;
  let planned: CardioWeekSummary["planned"] = null;
  let strengthDone = 0;
  if (program && program.status === "active") {
    const overview = await getProgramOverview(program);
    if (overview.timing.state === "in_progress") {
      week = overview.timing.week;
      const days = await getWeekView(overview, week);
      planned = plannedCardioMinutes(
        days.map((d) => ({ activity: d.activity, targetMin: d.walkingTargetMinutes?.min, targetMax: d.walkingTargetMinutes?.max })),
      );
      strengthDone = days.filter((d) => isStrengthDay(d.activity) && d.status === "completed").length;
    }
  }
  return { weekStart, week, cardio: cardioWeek(entries, weekStart), planned, strength: strengthWeek(strengthDone) };
});
