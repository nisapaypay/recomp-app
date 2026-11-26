import { ExternalLink, Footprints, Play } from "lucide-react";
import { buttonClasses } from "@/components/ui/button";
import { Card } from "@/components/ui/card";
import { VIDEO_DURATION_LABEL, WALKING_VIDEO_ID, WALKING_VIDEO_URL, thumbnailUrl } from "@/lib/walking/guide";
import { cn } from "@/lib/utils/cn";
import { getWalkingVideoInfo } from "@/server/walking/video";

/**
 * Follow-along video for Tuesday / Saturday walks: thumbnail + title from
 * YouTube, a button that opens it in YouTube, and a clear "duration unknown"
 * (the length isn't available from YouTube's public metadata).
 */
export async function WalkingGuide({ className }: { className?: string }) {
  const info = await getWalkingVideoInfo();
  const title = info.title ?? "Walking workout on YouTube";
  return (
    <Card padding="none" className={cn("overflow-hidden", className)} aria-label="Walking video guide">
      <a
        href={WALKING_VIDEO_URL}
        target="_blank"
        rel="noopener noreferrer"
        className="group relative block aspect-video bg-surface-muted"
        aria-label={`Play on YouTube: ${title}`}
      >
        {/* Remote thumbnail (i.ytimg.com); the next/image optimizer isn't needed for one fixed image. */}
        {/* eslint-disable-next-line @next/next/no-img-element */}
        <img
          src={thumbnailUrl(WALKING_VIDEO_ID)}
          alt=""
          loading="lazy"
          decoding="async"
          referrerPolicy="no-referrer"
          className="size-full object-cover"
        />
        <span className="absolute inset-0 grid place-items-center bg-ink/10 transition-colors group-hover:bg-ink/20">
          <span className="grid size-14 place-items-center rounded-full bg-white/95 text-accent-700 shadow-raised">
            <Play aria-hidden className="size-6 translate-x-0.5 fill-current" />
          </span>
        </span>
      </a>
      <div className="space-y-3 p-5">
        <div>
          <p className="flex items-center gap-2 text-overline uppercase text-accent-600">
            <Footprints aria-hidden className="size-4" />
            Follow along · Tuesday &amp; Saturday
          </p>
          <h3 className="mt-1 text-heading">{title}</h3>
          <p className="mt-1 text-sm text-ink-muted">
            {info.channel ? `${info.channel} · ` : ""}Video length: {VIDEO_DURATION_LABEL}
          </p>
        </div>
        <a
          href={WALKING_VIDEO_URL}
          target="_blank"
          rel="noopener noreferrer"
          className={buttonClasses({ variant: "primary", size: "md" })}
        >
          <Play aria-hidden className="size-4.5" />
          Open video on YouTube
          <ExternalLink aria-hidden className="size-4" />
        </a>
        <p className="text-caption text-ink-muted">
          Opens in YouTube. Afterwards log your walk here so it counts for the day.
        </p>
      </div>
    </Card>
  );
}
