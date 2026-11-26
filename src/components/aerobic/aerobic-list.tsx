import Link from "next/link";
import { ChevronRight, HeartPulse } from "lucide-react";
import { Badge } from "@/components/ui/badge";
import { CATEGORY_LABEL, INTENSITY_INFO, formatMinutes } from "@/lib/aerobic/aerobic";
import { formatDate } from "@/lib/program/format";
import type { AerobicSession } from "@/server/aerobic/queries";

/** Aerobic / senam history rows (newest first, as given). */
export function AerobicList({ sessions }: { sessions: AerobicSession[] }) {
  return (
    <ul className="divide-y divide-line overflow-hidden rounded-card border border-line/70 bg-surface shadow-card">
      {sessions.map((s) => {
        const late = s.scheduledDate !== null && s.activityDate > s.scheduledDate;
        return (
          <li key={s.id}>
            <Link href={`/aerobic/${s.id}`} className="flex items-center gap-4 px-4 py-3.5 transition-colors hover:bg-surface-muted/60 sm:px-5">
              <span className="grid size-10 shrink-0 place-items-center rounded-full bg-accent-50 text-accent-600">
                <HeartPulse aria-hidden className="size-5" />
              </span>
              <div className="min-w-0 flex-1">
                <p className="flex flex-wrap items-center gap-x-2 gap-y-1 font-semibold text-ink">
                  {formatDate(s.activityDate, "medium")}
                  <Badge tone="accent">{CATEGORY_LABEL[s.category]}</Badge>
                  {s.scheduledDate ? null : <Badge>Extra</Badge>}
                  {s.lowImpact ? <Badge>Low impact</Badge> : null}
                </p>
                <p className="mt-0.5 text-sm tabular-nums text-ink-soft">
                  {formatMinutes(s.durationMinutes)} · {INTENSITY_INFO[s.intensity].label.toLowerCase()}
                  {s.rpe !== null ? ` · effort ${s.rpe}/10` : ""}
                  {s.videoTitle ? ` · ${s.videoTitle}` : ""}
                </p>
                {s.scheduledDate && late ? (
                  <p className="text-caption text-ink-muted">Scheduled {formatDate(s.scheduledDate, "medium")} · catch-up</p>
                ) : null}
              </div>
              <ChevronRight aria-hidden className="size-4.5 shrink-0 text-ink-faint" />
            </Link>
          </li>
        );
      })}
    </ul>
  );
}
