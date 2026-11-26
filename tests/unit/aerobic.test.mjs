import assert from "node:assert/strict";
import { test } from "node:test";
import {
  GUIDELINE,
  cardioWeek,
  defaultSaturday,
  moderateEquivalent,
  openSaturdays,
  parseMinutes,
  plannedCardioMinutes,
  strengthWeek,
  validateAerobic,
  validateVideo,
} from "../../src/lib/aerobic/aerobic.ts";
import { scheduledWalks, validateWalk, weeklyWalkingCompletion } from "../../src/lib/walking/walking.ts";

const START = "2026-11-09"; // Monday
const targets = [
  { week: 1, dayOfWeek: 2, minMinutes: 25, maxMinutes: 30 },
  { week: 1, dayOfWeek: 6, minMinutes: 20, maxMinutes: 25 },
  { week: 2, dayOfWeek: 2, minMinutes: 25, maxMinutes: 30 },
  { week: 2, dayOfWeek: 6, minMinutes: 20, maxMinutes: 25 },
];
const days = scheduledWalks(START, targets);
const saturdays = days.filter((d) => d.alternative);
const form = (over = {}) => ({
  activityDate: "2026-11-14", scheduledDate: "2026-11-14", category: "senam_bl", minutes: "25", intensity: "moderate",
  rpe: "", lowImpact: false, videoTitle: "", videoUrl: "", notes: "", ...over,
});
const ctx = (over = {}) => ({ today: "2026-11-21", saturdays, loggedDates: new Set(), ...over });

test("Saturday is the cardio day: walking days keep Tuesday, Saturday is marked as the walking ALTERNATIVE", () => {
  assert.deepEqual(days.map((d) => [d.date, d.label, d.alternative]), [
    ["2026-11-10", "Tuesday Walking", false],
    ["2026-11-14", "Saturday Cardio", true],
    ["2026-11-17", "Tuesday Walking", false],
    ["2026-11-21", "Saturday Cardio", true],
  ]);
});

test("a Saturday walk never adds to the walking completion (it belongs to the cardio day)", () => {
  const week1 = days.filter((d) => d.week === 1);
  const logs = [
    { activityDate: "2026-11-14", scheduledDate: "2026-11-14", durationMinutes: 30, distanceKm: 2, steps: null, intensity: "moderate" },
  ];
  assert.deepEqual(weeklyWalkingCompletion(week1, logs), { planned: 1, completed: 0, targetMet: 0 });
  logs.push({ activityDate: "2026-11-10", scheduledDate: "2026-11-10", durationMinutes: 27, distanceKm: 2, steps: null, intensity: null });
  assert.deepEqual(weeklyWalkingCompletion(week1, logs), { planned: 1, completed: 1, targetMet: 1 });
});

test("walks accept an optional talk-test intensity", () => {
  const base = { activityDate: "2026-11-10", hours: "0", minutes: "30", distance: "2.5", steps: "", notes: "", scheduledDate: "2026-11-10" };
  const c = { today: "2026-11-21", walks: days, loggedDates: new Set() };
  assert.equal(validateWalk({ ...base, intensity: "vigorous" }, c).value.intensity, "vigorous");
  assert.equal(validateWalk({ ...base }, c).value.intensity, null);
  assert.equal(validateWalk({ ...base, intensity: "" }, c).value.intensity, null);
  assert.ok(validateWalk({ ...base, intensity: "brisk" }, c).errors.intensity);
  // A walk can be logged for Saturday (alternative).
  assert.equal(validateWalk({ ...base, activityDate: "2026-11-14", scheduledDate: "2026-11-14" }, c).ok, true);
});

test("aerobic log: valid sessions pass, with video, RPE and low-impact", () => {
  const r = validateAerobic(form({ rpe: "6", lowImpact: true, videoUrl: "https://youtu.be/m3v3PN5bvZo", videoTitle: " My video " }), ctx());
  assert.equal(r.ok, true);
  assert.deepEqual(
    [r.value.scheduledDate, r.value.category, r.value.durationMinutes, r.value.intensity, r.value.rpe, r.value.lowImpact, r.value.videoTitle],
    ["2026-11-14", "senam_bl", 25, "moderate", 6, true, "My video"],
  );
  // An extra session needs no Saturday.
  assert.equal(validateAerobic(form({ scheduledDate: "" }), ctx()).value.scheduledDate, null);
});

test("aerobic log: every rule is enforced", () => {
  const bad = (over, key) => assert.ok(validateAerobic(form(over), ctx()).errors?.[key], `${key} for ${JSON.stringify(over)}`);
  bad({ activityDate: "2026-11-22" }, "activityDate"); // future
  bad({ activityDate: "nope" }, "activityDate");
  bad({ minutes: "" }, "minutes");
  bad({ minutes: "0" }, "minutes");
  bad({ minutes: "2.5" }, "minutes");
  bad({ minutes: "301" }, "minutes");
  bad({ category: "yoga" }, "category");
  bad({ intensity: "" }, "intensity");
  bad({ intensity: "extreme" }, "intensity");
  bad({ rpe: "11" }, "rpe");
  bad({ rpe: "abc" }, "rpe");
  bad({ videoUrl: "https://example.com/watch?v=m3v3PN5bvZo" }, "videoUrl");
  bad({ videoUrl: "javascript:alert(1)" }, "videoUrl");
  bad({ notes: "x".repeat(501) }, "notes");
  bad({ scheduledDate: "2026-11-10" }, "scheduledDate"); // a Tuesday is not the aerobic day
  bad({ scheduledDate: "2026-11-28", activityDate: "2026-11-20" }, "scheduledDate"); // a week that hasn't started
  // Already logged Saturday, unless it is the one being edited.
  assert.ok(validateAerobic(form(), ctx({ loggedDates: new Set(["2026-11-14"]) })).errors.scheduledDate);
  assert.equal(validateAerobic(form(), ctx({ loggedDates: new Set(["2026-11-14"]), editingScheduledDate: "2026-11-14" })).ok, true);
});

test("catch-up: last Saturday's session logged this week counts for last Saturday", () => {
  const open = openSaturdays(saturdays, new Set(), "2026-11-18");
  assert.deepEqual(open.map((d) => d.date), ["2026-11-14", "2026-11-21"].filter((d) => d <= "2026-11-24"));
  assert.equal(defaultSaturday(open, "2026-11-21"), "2026-11-21");
  assert.equal(defaultSaturday(open, "2026-11-18"), null);
  assert.equal(validateAerobic(form({ activityDate: "2026-11-17", scheduledDate: "2026-11-14" }), ctx()).ok, true);
});

test("saved videos: only YouTube links, normalised, no duplicates, capped", () => {
  const ok = validateVideo({ category: "aerobic", title: " Aerobic 25 ", url: "https://youtu.be/m3v3PN5bvZo?si=abc" }, []);
  assert.deepEqual(ok.value, { category: "aerobic", title: "Aerobic 25", url: "https://www.youtube.com/watch?v=m3v3PN5bvZo", id: "m3v3PN5bvZo" });
  assert.equal(validateVideo({ category: "aerobic", title: "", url: "https://vimeo.com/123" }, []).ok, false);
  assert.equal(validateVideo({ category: "zumba", title: "", url: "https://youtu.be/m3v3PN5bvZo" }, []).ok, false);
  assert.equal(validateVideo({ category: "aerobic", title: "", url: "https://youtu.be/m3v3PN5bvZo" }, [ok.value.url]).ok, false);
  const many = Array.from({ length: 30 }, (_, i) => `https://www.youtube.com/watch?v=${String(i).padStart(11, "a")}`);
  assert.equal(validateVideo({ category: "aerobic", title: "", url: "https://youtu.be/m3v3PN5bvZo" }, many).ok, false);
});

test("minutes parsing", () => {
  assert.deepEqual(parseMinutes(" 25 "), { ok: true, value: 25 });
  assert.equal(parseMinutes("-5").ok, false);
});

test("moderate-equivalent minutes: moderate x1, vigorous x2, light and unrecorded count as 0", () => {
  assert.equal(moderateEquivalent(30, "moderate"), 30);
  assert.equal(moderateEquivalent(30, "vigorous"), 60);
  assert.equal(moderateEquivalent(30, "light"), 0);
  assert.equal(moderateEquivalent(30, null), 0);
});

test("weekly cardio is computed from real minutes and intensity — the plan alone does not count", () => {
  const week = "2026-11-09";
  const entries = [
    { activityDate: "2026-11-10", minutes: 30, intensity: "moderate", source: "walking" },
    { activityDate: "2026-11-14", minutes: 25, intensity: "vigorous", source: "aerobic" },
    { activityDate: "2026-11-12", minutes: 15, intensity: "light", source: "walking" },
    { activityDate: "2026-11-13", minutes: 10, intensity: null, source: "walking" },
    { activityDate: "2026-11-16", minutes: 99, intensity: "moderate", source: "walking" }, // next week
  ];
  const w = cardioWeek(entries, week);
  assert.equal(w.totalMinutes, 80);
  assert.equal(w.walkingMinutes, 55);
  assert.equal(w.aerobicMinutes, 25);
  assert.equal(w.equivalentMinutes, 30 + 25 * 2);
  assert.equal(w.unrecordedMinutes, 10);
  assert.equal(w.progressPct, Math.round((80 / 150) * 100));
  assert.equal(w.meetsMinimum, false);
  // Nothing logged → nothing counted.
  const none = cardioWeek([], week);
  assert.deepEqual([none.totalMinutes, none.equivalentMinutes, none.progressPct, none.meetsMinimum], [0, 0, 0, false]);
  // 150 equivalent minutes meets the minimum; the bar is capped at 100%.
  const lots = cardioWeek([{ activityDate: "2026-11-10", minutes: 200, intensity: "moderate", source: "walking" }], week);
  assert.equal(lots.meetsMinimum, true);
  assert.equal(lots.progressPct, 100);
});

test("the planned sessions alone (Tue walk + Sat aerobic) are below 150 minutes — it is never assumed to be enough", () => {
  const plan = plannedCardioMinutes([
    { activity: "walking", targetMin: 25, targetMax: 35 },
    { activity: "pilates" },
    { activity: "aerobic", targetMin: 20, targetMax: 30 },
  ]);
  assert.deepEqual(plan, { min: 45, max: 65 });
  assert.ok(plan.max < GUIDELINE.aerobicMinutes);
});

test("strength days: Mat Pilates does not count as strength training", () => {
  assert.deepEqual(strengthWeek(1), { days: 1, target: 2, meetsMinimum: false });
  assert.equal(strengthWeek(2).meetsMinimum, true);
});
