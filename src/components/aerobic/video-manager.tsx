"use client";

import { ExternalLink, Plus, Trash2 } from "lucide-react";
import { useActionState, useRef, useState, useTransition } from "react";
import { Alert } from "@/components/ui/alert";
import { Button, buttonClasses } from "@/components/ui/button";
import { inputClasses } from "@/components/ui/field";
import { AEROBIC_CATEGORIES, CATEGORY_LABEL } from "@/lib/aerobic/aerobic";
import { cn } from "@/lib/utils/cn";
import { addCardioVideo, removeCardioVideo, type VideoFormState } from "@/server/actions/aerobic";
import type { SavedVideo } from "@/server/aerobic/queries";

/**
 * The owner's own senam / aerobic videos. Nothing is pre-filled: paste the YouTube
 * link of the BodyFit by Bagus (or any) video you like. The button opens it in YouTube.
 */
export function VideoManager({ videos }: { videos: SavedVideo[] }) {
  const [state, action, pending] = useActionState<VideoFormState, FormData>(async (prev, formData) => {
    const result = await addCardioVideo(prev, formData);
    if (result.saved) formRef.current?.reset();
    return result;
  }, {});
  const formRef = useRef<HTMLFormElement>(null);
  const [removing, startTransition] = useTransition();
  const [error, setError] = useState<string | null>(null);

  return (
    <div className="space-y-4">
      {videos.length === 0 ? (
        <p className="text-sm text-ink-muted">
          No videos saved yet. Paste the YouTube link of the senam BL or aerobic video you want to follow (for example from the BodyFit by Bagus
          channel) — nothing is added for you.
        </p>
      ) : (
        <ul className="divide-y divide-line overflow-hidden rounded-card border border-line/70 bg-surface">
          {videos.map((v) => (
            <li key={v.id} className="flex items-center gap-3 px-4 py-3">
              <div className="min-w-0 flex-1">
                <p className="truncate font-medium text-ink">{v.title}</p>
                <p className="truncate text-caption text-ink-muted">
                  {CATEGORY_LABEL[v.category]}
                  {v.channel ? ` · ${v.channel}` : ""} · length unknown
                </p>
              </div>
              <a
                href={v.url}
                target="_blank"
                rel="noopener noreferrer"
                className={buttonClasses({ variant: "secondary", size: "md" })}
                aria-label={`Open ${v.title} on YouTube`}
              >
                <ExternalLink aria-hidden className="size-4" />
                Open
              </a>
              <Button
                variant="ghost"
                aria-label={`Remove ${v.title}`}
                disabled={removing}
                onClick={() =>
                  startTransition(async () => {
                    const r = await removeCardioVideo(v.id);
                    setError(r.ok ? null : (r.error ?? "Could not remove the video."));
                  })
                }
              >
                <Trash2 aria-hidden className="size-4.5" />
              </Button>
            </li>
          ))}
        </ul>
      )}
      {error ? <Alert tone="danger">{error}</Alert> : null}

      <form ref={formRef} action={action} className="space-y-3 rounded-card border border-line/70 bg-surface-muted/50 p-4" noValidate>
        <p className="text-sm font-medium text-ink-soft">Save a video</p>
        <div className="grid gap-3 sm:grid-cols-[10rem_1fr]">
          <select name="category" defaultValue="senam_bl" aria-label="Category" className={cn(inputClasses, "appearance-none")}>
            {AEROBIC_CATEGORIES.map((c) => (
              <option key={c} value={c}>
                {CATEGORY_LABEL[c]}
              </option>
            ))}
          </select>
          <input name="url" type="url" inputMode="url" placeholder="https://www.youtube.com/watch?v=…" aria-label="YouTube link" className={inputClasses} required />
        </div>
        <input name="title" maxLength={150} placeholder="Title (optional — taken from YouTube when empty)" aria-label="Title" className={inputClasses} />
        {state.error ? <Alert tone="danger">{state.error}</Alert> : null}
        {state.saved ? <Alert tone="success">Video saved.</Alert> : null}
        <Button type="submit" disabled={pending}>
          <Plus aria-hidden className="size-4.5" />
          {pending ? "Saving…" : "Save video"}
        </Button>
      </form>
    </div>
  );
}
