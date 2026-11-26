import assert from "node:assert/strict";
import { test } from "node:test";
import { isCatchUp, openStrengthBefore, performedDate, workoutStartAvailability } from "../../src/lib/program/start-rules.ts";

const base = { programStart: "2026-11-09", programEnd: "2027-01-31", completed: false, activeElsewhere: false };

test("today's strength workout can be started", () => {
  assert.deepEqual(
    workoutStartAvailability({ ...base, date: "2026-11-11", today: "2026-11-11", activity: "upper_body_core" }),
    { kind: "available", catchUp: false },
  );
});

test("a past strength workout that isn't completed is a catch-up (Monday's on Tuesday)", () => {
  assert.deepEqual(
    workoutStartAvailability({ ...base, date: "2026-11-09", today: "2026-11-10", activity: "lower_body" }),
    { kind: "available", catchUp: true, daysLate: 1 },
  );
  // Older weeks too, while the program runs.
  assert.equal(workoutStartAvailability({ ...base, date: "2026-11-13", today: "2026-11-25", activity: "full_body_core" }).kind, "available");
});

test("the NEXT workout can be started early; one further ahead waits while an earlier one is open", () => {
  // Thursday 12 (Pilates already done): Friday 13 is the next workout → early start.
  assert.deepEqual(
    workoutStartAvailability({ ...base, date: "2026-11-13", today: "2026-11-12", activity: "full_body_core", openStrengthBefore: false }),
    { kind: "available", catchUp: false, early: true, daysEarly: 1 },
  );
  // Tuesday 10: Wednesday 11 is still open → Friday 13 not yet.
  assert.deepEqual(
    workoutStartAvailability({ ...base, date: "2026-11-13", today: "2026-11-10", activity: "full_body_core", openStrengthBefore: true }),
    { kind: "not_yet", availableOn: "2026-11-13" },
  );
  // Another active session still blocks.
  assert.equal(
    workoutStartAvailability({ ...base, activeElsewhere: true, date: "2026-11-13", today: "2026-11-12", activity: "full_body_core", openStrengthBefore: false }).kind,
    "active_elsewhere",
  );
});

test("openStrengthBefore finds open workouts (strength AND Mat Pilates) from today up to the date", () => {
  const none = () => false;
  assert.equal(openStrengthBefore("2026-11-13", "2026-11-13", none), false); // nothing between today and itself
  assert.equal(openStrengthBefore("2026-11-13", "2026-11-12", none), true); // Thursday's Pilates today is open
  assert.equal(openStrengthBefore("2026-11-13", "2026-11-12", (d, a) => d === "2026-11-12" && a === "pilates"), false); // Pilates done
  assert.equal(openStrengthBefore("2026-11-13", "2026-11-10", none), true); // Wed 11 open
  assert.equal(openStrengthBefore("2026-11-13", "2026-11-10", (d) => d === "2026-11-11"), true); // Wed done, Thu Pilates still open
  assert.equal(openStrengthBefore("2026-11-13", "2026-11-10", (d) => d === "2026-11-11" || d === "2026-11-12"), false);
  assert.equal(openStrengthBefore("2026-11-13", "2026-11-11", none), true); // today's (Wed) workout open
  // Cardio days never block a workout: Friday → Monday has only Sat aerobic and Sun rest between.
  assert.equal(openStrengthBefore("2026-11-16", "2026-11-14", none), false);
});

test("a Mat Pilates session is started like any workout (today, catch-up, early)", () => {
  assert.deepEqual(
    workoutStartAvailability({ ...base, date: "2026-11-12", today: "2026-11-12", activity: "pilates" }),
    { kind: "available", catchUp: false },
  );
  assert.equal(workoutStartAvailability({ ...base, date: "2026-11-12", today: "2026-11-14", activity: "pilates" }).kind, "available");
  assert.deepEqual(
    workoutStartAvailability({ ...base, date: "2026-11-12", today: "2026-11-11", activity: "pilates", openStrengthBefore: false }),
    { kind: "available", catchUp: false, early: true, daysEarly: 1 },
  );
});

test("completed workouts can't be started again; other active session blocks", () => {
  assert.equal(workoutStartAvailability({ ...base, completed: true, date: "2026-11-09", today: "2026-11-10", activity: "lower_body" }).kind, "completed");
  assert.equal(workoutStartAvailability({ ...base, activeElsewhere: true, date: "2026-11-09", today: "2026-11-10", activity: "lower_body" }).kind, "active_elsewhere");
});

test("walking, aerobic, rest and out-of-program days are not started here", () => {
  for (const activity of ["walking", "aerobic", "recovery", "rest"]) {
    assert.equal(workoutStartAvailability({ ...base, date: "2026-11-10", today: "2026-11-10", activity }).kind, "not_a_workout");
  }
  assert.equal(workoutStartAvailability({ ...base, date: "2026-11-02", today: "2026-11-10", activity: "lower_body" }).kind, "outside_program");
});

test("catch-up detection uses the Jakarta calendar date of performed_at", () => {
  // 2026-11-09 18:00 UTC = 10 Nov 01:00 in Jakarta → performed the day after Monday.
  assert.equal(performedDate("2026-11-09T18:00:00Z"), "2026-11-10");
  assert.equal(isCatchUp("2026-11-09", "2026-11-09T18:00:00Z"), true);
  assert.equal(isCatchUp("2026-11-09", "2026-11-09T10:00:00Z"), false); // same Jakarta day
  assert.equal(isCatchUp("2026-11-09", null), false); // not performed → never counted
});
