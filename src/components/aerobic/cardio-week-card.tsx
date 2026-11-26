import { Activity } from "lucide-react";
import { Card, CardHeader } from "@/components/ui/card";
import { ProgressBar } from "@/components/ui/progress-bar";
import { GUIDELINE, formatMinutes } from "@/lib/aerobic/aerobic";
import type { CardioWeekSummary } from "@/server/aerobic/summary";

/**
 * This week's cardio and strength against the general adult health targets
 * (150–300 min moderate activity, strength on 2+ days). Computed from real logs
 * and intensity only — the schedule itself is never assumed to meet the target.
 */
export function CardioWeekCard({ summary, compact = false }: { summary: CardioWeekSummary; compact?: boolean }) {
  const { cardio, planned, strength } = summary;
  const planBelow = planned !== null && planned.max < GUIDELINE.aerobicMinutes;
  return (
    <Card padding="lg">
      <CardHeader eyebrow={summary.week ? `Week ${summary.week} · this week` : "This week"} title="Cardio & strength" />
      <div className="space-y-4">
        <div>
          <p className="flex items-baseline justify-between gap-3 text-sm">
            <span className="font-medium text-ink">Moderate-equivalent minutes</span>
            <span className="tabular-nums text-ink-soft">
              {cardio.equivalentMinutes} of {GUIDELINE.aerobicMinutes}
            </span>
          </p>
          <ProgressBar label="Moderate-equivalent aerobic minutes this week" value={cardio.equivalentMinutes} max={GUIDELINE.aerobicMinutes} className="mt-2" />
          <p className="mt-1.5 text-caption text-ink-muted">
            Target for adults: 150–300 min a week. Moderate minutes count once, vigorous minutes count double, light and unrecorded minutes
            don&apos;t count.
          </p>
        </div>

        {cardio.totalMinutes === 0 ? (
          <p className="text-sm text-ink-muted">Nothing logged this week yet.</p>
        ) : (
          <dl className="grid grid-cols-2 gap-x-4 gap-y-1 text-sm sm:grid-cols-4">
            <Stat label="Logged" value={formatMinutes(cardio.totalMinutes)} />
            <Stat label="Walking" value={formatMinutes(cardio.walkingMinutes)} />
            <Stat label="Aerobic / senam" value={formatMinutes(cardio.aerobicMinutes)} />
            <Stat label="No intensity" value={formatMinutes(cardio.unrecordedMinutes)} />
          </dl>
        )}

        {compact ? null : (
          <>
            {planned ? (
              <p className="flex gap-2 rounded-control bg-accent-50 px-3 py-2.5 text-sm text-ink-soft">
                <Activity aria-hidden className="mt-0.5 size-4 shrink-0 text-accent-600" />
                <span>
                  The plan&apos;s Tuesday walk and Saturday cardio add up to {planned.min}–{planned.max} minutes
                  {planBelow ? ` — below ${GUIDELINE.aerobicMinutes}, so the plan alone doesn't reach the target` : ""}. Extra easy or brisk walks of 10–15 minutes
                  help, as long as you feel recovered. Build up gradually; don&apos;t force it when you&apos;re tired.
                </span>
              </p>
            ) : null}
            <p className="text-sm text-ink-soft">
              Strength training:{" "}
              <span className="font-semibold tabular-nums text-ink">
                {strength.days} of {strength.target} days
              </span>{" "}
              this week (Mat Pilates isn&apos;t counted as strength).
            </p>
          </>
        )}
      </div>
    </Card>
  );
}

function Stat({ label, value }: { label: string; value: string }) {
  return (
    <div>
      <dt className="text-caption text-ink-muted">{label}</dt>
      <dd className="font-semibold tabular-nums text-ink">{value}</dd>
    </div>
  );
}
