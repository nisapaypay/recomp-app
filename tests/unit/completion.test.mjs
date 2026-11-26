import assert from "node:assert/strict";
import { test } from "node:test";
import { addDays, isoDayOfWeek, startDateOptions, weekDates } from "../../src/lib/program/calendar.ts";
import { activityForDate, isDayCompleted, programCompletion, sessionKey } from "../../src/lib/program/completion.ts";
import { WEEKLY_SCHEDULE, isPilatesDay, isStrengthDay, isWorkoutDay, isCardioDay } from "../../src/lib/program/schedule.ts";

const START = "2026-11-09"; // Monday
const empty = () => ({ completedSessions: new Set(), walkDates: new Set(), aerobicDates: new Set() });

test("the weekly schedule: Mon lower · Tue walking · Wed upper · Thu Mat Pilates · Fri full · Sat aerobic · Sun rest", () => {
  assert.deepEqual(
    WEEKLY_SCHEDULE.map((d) => d.activity),
    ["lower_body", "walking", "upper_body_core", "pilates", "full_body_core", "aerobic", "rest"],
  );
  assert.equal(WEEKLY_SCHEDULE[3].activityLabel, "Mat Pilates & Mobility");
  assert.equal(WEEKLY_SCHEDULE[5].activityLabel, "Aerobic / Senam BL");
});

test("category helpers keep strength, Pilates and cardio apart", () => {
  assert.equal(isStrengthDay("pilates"), false); // Pilates is never a strength workout
  assert.equal(isWorkoutDay("pilates"), true); // but it IS run by the workout engine
  assert.equal(isPilatesDay("pilates"), true);
  for (const a of ["walking", "aerobic"]) {
    assert.equal(isCardioDay(a), true);
    assert.equal(isWorkoutDay(a), false); // cardio has no workout session
    assert.equal(isStrengthDay(a), false);
  }
  assert.equal(isWorkoutDay("lower_body"), true);
  assert.equal(isWorkoutDay("rest"), false);
});

test("plan totals: 36 strength + 12 Pilates + 12 walking + 12 aerobic = 72", () => {
  const c = programCompletion(START, "2026-11-01", empty());
  assert.deepEqual(
    [c.total.planned, c.strength.planned, c.pilates.planned, c.walking.planned, c.aerobic.planned, c.recovery.planned],
    [72, 36, 12, 12, 12, 0],
  );
  assert.equal(c.total.plannedToDate, 0); // before start
  assert.equal(c.total.completed, 0); // nothing logged → nothing completed
});

test("planned-to-date counts non-rest days up to today", () => {
  // Thursday of week 1: Mon, Tue, Wed, Thu reached.
  const c = programCompletion(START, "2026-11-12", empty());
  assert.equal(c.total.plannedToDate, 4);
  assert.equal(c.strength.plannedToDate, 2);
  assert.equal(c.walking.plannedToDate, 1);
  assert.equal(c.pilates.plannedToDate, 1);
  assert.equal(c.aerobic.plannedToDate, 0);
  // After the end: everything reached.
  assert.equal(programCompletion(START, "2027-03-01", empty()).total.plannedToDate, 72);
});

test("a Pilates session completes Thursday only and is never a strength workout", () => {
  const records = empty();
  records.completedSessions.add(sessionKey("2026-11-12", "pilates")); // Thursday
  const c = programCompletion(START, "2026-11-15", records);
  assert.equal(c.pilates.completed, 1);
  assert.equal(c.strength.completed, 0);
  assert.equal(c.total.completed, 1);
  // A "pilates" record on another weekday counts for nothing.
  const wrong = empty();
  wrong.completedSessions.add(sessionKey("2026-11-11", "pilates")); // Wednesday
  assert.equal(programCompletion(START, "2026-11-15", wrong).total.completed, 0);
});

test("Saturday aerobic is completed by an aerobic session OR a walk, never double counted, never strength", () => {
  const sat = "2026-11-14";
  const aerobic = { ...empty(), aerobicDates: new Set([sat]) };
  const walked = { ...empty(), walkDates: new Set([sat]) };
  const both = { ...empty(), aerobicDates: new Set([sat]), walkDates: new Set([sat]) };
  for (const r of [aerobic, walked, both]) {
    assert.equal(isDayCompleted(r, sat, "aerobic"), true);
    const c = programCompletion(START, "2026-11-15", r);
    assert.equal(c.aerobic.completed, 1);
    assert.equal(c.walking.completed, 0); // the Tuesday walk is not done
    assert.equal(c.strength.completed, 0);
    assert.equal(c.total.completed, 1);
  }
  // An aerobic session logged for Tuesday does not complete Tuesday's walk.
  assert.equal(isDayCompleted({ ...empty(), aerobicDates: new Set(["2026-11-10"]) }, "2026-11-10", "walking"), false);
});

test("records only count on their scheduled day and activity", () => {
  const records = empty();
  records.completedSessions.add(sessionKey("2026-11-09", "lower_body")); // Mon ✓
  records.completedSessions.add(sessionKey("2026-11-10", "lower_body")); // Tue: wrong activity ✗
  records.completedSessions.add(sessionKey("2026-11-11", "pilates")); // Wed: wrong activity ✗
  records.walkDates.add("2026-11-10"); // Tue walk ✓
  records.walkDates.add("2026-11-12"); // Thu walk: not a cardio day ✗
  records.walkDates.add("2026-11-08"); // before start ✗
  const c = programCompletion(START, "2026-11-15", records);
  assert.equal(c.strength.completed, 1);
  assert.equal(c.walking.completed, 1);
  assert.equal(c.pilates.completed, 0);
  assert.equal(c.aerobic.completed, 0);
  assert.equal(c.total.completed, 2);
});

test("any valid start date keeps the fixed weekday schedule", () => {
  // Every Monday a user could pick, from a range of "today" values.
  const starts = new Set();
  for (let i = 0; i < 21; i++) for (const s of startDateOptions(addDays("2026-11-05", i))) starts.add(s);
  assert.ok(starts.size > 9);
  for (const start of starts) {
    for (let week = 1; week <= 12; week++) {
      weekDates(start, week).forEach((date, i) => {
        // Position i in the week is always the same weekday and the same activity.
        assert.equal(isoDayOfWeek(date), i + 1);
        assert.equal(activityForDate(date), WEEKLY_SCHEDULE[i].activity);
      });
    }
    const c = programCompletion(start, start, empty());
    assert.equal(c.total.planned, 72);
  }
  // Monday is always Lower Body, Thursday Mat Pilates, Saturday Aerobic, Sunday Rest.
  assert.equal(activityForDate("2027-01-04"), "lower_body");
  assert.equal(activityForDate("2027-01-07"), "pilates");
  assert.equal(activityForDate("2027-01-09"), "aerobic");
  assert.equal(activityForDate("2027-01-10"), "rest");
});

test("a workout completed early counts as due, so completed never exceeds planned-to-date", async () => {
  const { programCompletion } = await import("../../src/lib/program/completion.ts");
  // Program 9 Nov; today Thu 12 Nov; Mon + Wed + Thu Pilates + Fri 13 (early) completed.
  const records = {
    completedSessions: new Set(["2026-11-09|lower_body", "2026-11-11|upper_body_core", "2026-11-12|pilates", "2026-11-13|full_body_core"]),
    walkDates: new Set(),
    aerobicDates: new Set(),
  };
  const c = programCompletion("2026-11-09", "2026-11-12", records);
  assert.equal(c.strength.completed, 3);
  assert.equal(c.strength.plannedToDate, 3);
  assert.equal(c.pilates.completed, 1);
});
