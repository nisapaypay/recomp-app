"use client";

import { useActionState, useMemo, useState } from "react";
import { Alert } from "@/components/ui/alert";
import { Button } from "@/components/ui/button";
import { inputClasses } from "@/components/ui/field";
import {
  AEROBIC_CATEGORIES,
  CATEGORY_LABEL,
  INTENSITIES,
  INTENSITY_INFO,
  defaultSaturday,
  openSaturdays,
  validateAerobic,
  type AerobicCategory,
  type AerobicErrors,
  type Intensity,
} from "@/lib/aerobic/aerobic";
import type { IsoDate } from "@/lib/program/calendar";
import { formatDate } from "@/lib/program/format";
import { cn } from "@/lib/utils/cn";
import type { ScheduledWalk } from "@/lib/walking/walking";
import { formatTarget } from "@/lib/walking/walking";
import { saveAerobic, type AerobicFormState } from "@/server/actions/aerobic";
import type { SavedVideo } from "@/server/aerobic/queries";

export type AerobicFormInitial = {
  id: string;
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

/**
 * Log or edit an aerobic / senam session: category, minutes, the talk-test
 * intensity (+ optional effort 1–10), low-impact flag, the video used and notes.
 * Mobile-first like the walk form. The server re-validates with the same rules.
 */
export function AerobicForm({
  today,
  saturdays,
  loggedDates,
  videos,
  initial,
  preselect,
}: {
  today: IsoDate;
  saturdays: ScheduledWalk[];
  loggedDates: IsoDate[];
  videos: SavedVideo[];
  initial?: AerobicFormInitial;
  preselect?: IsoDate | null;
}) {
  const [state, action, pending] = useActionState<AerobicFormState, FormData>(saveAerobic, {});
  const logged = useMemo(() => new Set(loggedDates), [loggedDates]);
  const editing = initial?.scheduledDate ?? null;

  const [activityDate, setActivityDate] = useState<string>(initial?.activityDate ?? today);
  const [category, setCategory] = useState<string>(initial?.category ?? "senam_bl");
  const [minutes, setMinutes] = useState(initial ? String(initial.durationMinutes) : "");
  const [intensity, setIntensity] = useState<string>(initial?.intensity ?? "");
  const [rpe, setRpe] = useState(initial?.rpe != null ? String(initial.rpe) : "");
  const [lowImpact, setLowImpact] = useState(initial?.lowImpact ?? false);
  const [notes, setNotes] = useState(initial?.notes ?? "");
  // The video is chosen from the owner's saved list (or kept as it was when editing).
  const initialVideo = initial?.videoUrl ? (videos.find((v) => v.url === initial.videoUrl)?.id ?? "kept") : "";
  const [videoChoice, setVideoChoice] = useState<string>(initialVideo);
  const [clientErrors, setClientErrors] = useState<AerobicErrors>({});

  const validDate = /^\d{4}-\d{2}-\d{2}$/.test(activityDate) && activityDate <= today ? (activityDate as IsoDate) : today;
  const open = useMemo(() => openSaturdays(saturdays, logged, validDate, editing), [saturdays, logged, validDate, editing]);
  const initialChoice =
    initial !== undefined
      ? (initial.scheduledDate ?? "")
      : preselect && open.some((d) => d.date === preselect)
        ? preselect
        : (defaultSaturday(open, validDate) ?? "");
  const [scheduledDate, setScheduledDate] = useState<string>(initialChoice);
  const choice = scheduledDate === "" || open.some((d) => d.date === scheduledDate) ? scheduledDate : "";
  const chosen = saturdays.find((d) => d.date === choice) ?? null;

  const picked = videos.find((v) => v.id === videoChoice) ?? null;
  const videoUrl = picked ? picked.url : videoChoice === "kept" ? (initial?.videoUrl ?? "") : "";
  const videoTitle = picked ? picked.title : videoChoice === "kept" ? (initial?.videoTitle ?? "") : "";

  const errors: AerobicErrors = { ...state.errors, ...clientErrors };

  function onSubmit(e: React.FormEvent<HTMLFormElement>) {
    const result = validateAerobic(
      { activityDate, scheduledDate: choice, category, minutes, intensity, rpe, lowImpact, videoTitle, videoUrl, notes },
      { today, saturdays, loggedDates: logged, editingScheduledDate: editing },
    );
    if (!result.ok) {
      e.preventDefault();
      setClientErrors(result.errors);
    } else setClientErrors({});
  }

  const options = [...open].sort((a, b) => b.date.localeCompare(a.date));
  const sameCategory = videos.filter((v) => v.category === category);

  return (
    <form action={action} onSubmit={onSubmit} className="space-y-5" noValidate>
      {initial ? <input type="hidden" name="id" value={initial.id} /> : null}
      <input type="hidden" name="scheduledDate" value={choice} />
      <input type="hidden" name="videoUrl" value={videoUrl} />
      <input type="hidden" name="videoTitle" value={videoTitle} />

      <Shell id="aerobicDate" label="Date" error={errors.activityDate}>
        <input
          id="aerobicDate"
          name="activityDate"
          type="date"
          max={today}
          value={activityDate}
          onChange={(e) => setActivityDate(e.target.value)}
          aria-invalid={errors.activityDate ? true : undefined}
          className={inputClasses}
          required
        />
      </Shell>

      <Shell id="aerobicDay" label="Which cardio day is this?" error={errors.scheduledDate}>
        <select
          id="aerobicDay"
          value={choice}
          onChange={(e) => setScheduledDate(e.target.value)}
          aria-invalid={errors.scheduledDate ? true : undefined}
          className={cn(inputClasses, "appearance-none")}
        >
          {options.map((d) => (
            <option key={d.date} value={d.date}>
              Saturday {formatDate(d.date, "medium")} · Week {d.week} · target {formatTarget(d.targetMin, d.targetMax)}
              {d.date < validDate && d.date !== editing ? " (catch-up)" : ""}
            </option>
          ))}
          <option value="">Extra session (outside the schedule)</option>
        </select>
        <p className="text-caption text-ink-muted">
          {chosen
            ? `Counts for Saturday ${formatDate(chosen.date, "long")}. The schedule doesn't shift.`
            : saturdays.length === 0
              ? "Start your program to link sessions to your Saturdays."
              : "Recorded in your history and weekly minutes, but it doesn't complete a program Saturday."}
        </p>
      </Shell>

      <fieldset className="space-y-1.5">
        <legend className="text-sm font-medium text-ink-soft">What did you do?</legend>
        <div className="grid grid-cols-2 gap-3">
          {AEROBIC_CATEGORIES.map((c) => (
            <label key={c} className={choiceClasses(category === c)}>
              <input type="radio" name="category" value={c} checked={category === c} onChange={() => setCategory(c)} className="sr-only" />
              <span className="font-semibold">{CATEGORY_LABEL[c]}</span>
            </label>
          ))}
        </div>
        {errors.category ? <ErrorText>{errors.category}</ErrorText> : null}
      </fieldset>

      <Shell id="aerobicMinutes" label="Minutes" error={errors.minutes}>
        <div className="relative">
          <input
            id="aerobicMinutes"
            name="minutes"
            inputMode="numeric"
            pattern="[0-9]*"
            placeholder="25"
            value={minutes}
            onChange={(e) => setMinutes(e.target.value)}
            aria-invalid={errors.minutes ? true : undefined}
            className={cn(inputClasses, "pr-14 tabular-nums")}
          />
          <span className="pointer-events-none absolute inset-y-0 right-4 flex items-center text-sm text-ink-muted">min</span>
        </div>
      </Shell>

      <fieldset className="space-y-1.5">
        <legend className="text-sm font-medium text-ink-soft">How hard did it feel? (talk test)</legend>
        <div className="grid gap-2">
          {INTENSITIES.map((i) => (
            <label key={i} className={choiceClasses(intensity === i, "block text-left")}>
              <input type="radio" name="intensity" value={i} checked={intensity === i} onChange={() => setIntensity(i)} className="sr-only" />
              <span className="block font-semibold">{INTENSITY_INFO[i].label}</span>
              <span className="block text-sm font-normal opacity-80">{INTENSITY_INFO[i].talk}</span>
            </label>
          ))}
        </div>
        {errors.intensity ? <ErrorText>{errors.intensity}</ErrorText> : null}
      </fieldset>

      <div className="grid grid-cols-2 gap-3">
        <Shell id="aerobicRpe" label="Effort 1–10 (optional)" error={errors.rpe}>
          <select id="aerobicRpe" name="rpe" value={rpe} onChange={(e) => setRpe(e.target.value)} className={cn(inputClasses, "appearance-none")}>
            <option value="">—</option>
            {Array.from({ length: 10 }, (_, i) => i + 1).map((n) => (
              <option key={n} value={n}>
                {n}
              </option>
            ))}
          </select>
        </Shell>
        <label className="flex min-h-12 items-center gap-3 self-end rounded-control border border-line-strong bg-surface px-4 text-sm font-medium text-ink-soft">
          <input type="checkbox" name="lowImpact" checked={lowImpact} onChange={(e) => setLowImpact(e.target.checked)} className="size-5 accent-accent-600" />
          Low-impact version
        </label>
      </div>

      <Shell id="aerobicVideo" label="Video used (optional)" error={errors.videoUrl}>
        <select
          id="aerobicVideo"
          value={videoChoice}
          onChange={(e) => setVideoChoice(e.target.value)}
          className={cn(inputClasses, "appearance-none")}
        >
          <option value="">No video / not listed</option>
          {initial?.videoUrl && !videos.some((v) => v.url === initial.videoUrl) ? (
            <option value="kept">{initial.videoTitle ?? "Video from this log"}</option>
          ) : null}
          {sameCategory.map((v) => (
            <option key={v.id} value={v.id}>
              {v.title}
            </option>
          ))}
          {videos.filter((v) => v.category !== category).map((v) => (
            <option key={v.id} value={v.id}>
              {v.title} ({CATEGORY_LABEL[v.category]})
            </option>
          ))}
        </select>
        {videos.length === 0 ? <p className="text-caption text-ink-muted">Save a video above to pick it here.</p> : null}
      </Shell>

      <Shell id="aerobicNotes" label="Notes (optional)" error={errors.notes}>
        <textarea
          id="aerobicNotes"
          name="notes"
          rows={2}
          maxLength={500}
          value={notes}
          onChange={(e) => setNotes(e.target.value)}
          className="block w-full rounded-control border border-line-strong bg-surface px-4 py-3 text-base focus:border-accent-500 focus:outline-none"
        />
      </Shell>

      {state.error ? <Alert tone="danger">{state.error}</Alert> : null}

      <Button type="submit" size="xl" className="w-full" disabled={pending}>
        {pending ? "Saving…" : initial ? "Save changes" : "Save session"}
      </Button>
    </form>
  );
}

function choiceClasses(active: boolean, extra = "") {
  return cn(
    "flex min-h-12 cursor-pointer items-center justify-center rounded-control border px-4 py-3 text-base transition-colors focus-within:ring-3 focus-within:ring-accent-100",
    active ? "border-accent-600 bg-accent-50 text-accent-800" : "border-line-strong bg-surface text-ink-soft hover:bg-surface-muted",
    extra,
  );
}

function Shell({ id, label, error, children }: { id: string; label: string; error?: string; children: React.ReactNode }) {
  return (
    <div className="space-y-1.5">
      <label htmlFor={id} className="block text-sm font-medium text-ink-soft">
        {label}
      </label>
      {children}
      {error ? <ErrorText>{error}</ErrorText> : null}
    </div>
  );
}

function ErrorText({ children }: { children: React.ReactNode }) {
  return (
    <p role="alert" className="text-caption font-medium text-danger">
      {children}
    </p>
  );
}
