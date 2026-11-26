/**
 * The YouTube video used as the follow-along guide on Tuesday and Saturday
 * walking days. Pure helpers (unit-tested); the title is fetched on the
 * server (src/server/walking/video.ts). The video's LENGTH is deliberately not
 * assumed: YouTube's public oEmbed data doesn't include it, so the app shows
 * "Unknown" instead of guessing.
 */
export const WALKING_VIDEO_URL = "https://www.youtube.com/watch?v=m3v3PN5bvZo";

const ID = /^[A-Za-z0-9_-]{11}$/;

/** Video id from a youtube.com / youtu.be URL, or null when it isn't one. */
export function youtubeId(url: string): string | null {
  let u: URL;
  try {
    u = new URL(url);
  } catch {
    return null;
  }
  const host = u.hostname.replace(/^www\.|^m\./, "");
  let id: string | null = null;
  if (host === "youtu.be") id = u.pathname.slice(1).split("/")[0] || null;
  else if (host === "youtube.com") {
    if (u.pathname === "/watch") id = u.searchParams.get("v");
    else {
      const m = /^\/(?:embed|shorts)\/([^/]+)/.exec(u.pathname);
      id = m ? m[1] : null;
    }
  }
  return id && ID.test(id) ? id : null;
}

export const WALKING_VIDEO_ID = youtubeId(WALKING_VIDEO_URL) as string;

export const watchUrl = (id: string) => `https://www.youtube.com/watch?v=${id}`;
export const thumbnailUrl = (id: string) => `https://i.ytimg.com/vi/${id}/hqdefault.jpg`;
export const oEmbedUrl = (id: string) =>
  `https://www.youtube.com/oembed?format=json&url=${encodeURIComponent(watchUrl(id))}`;

export type VideoInfo = { title: string | null; channel: string | null };

const text = (v: unknown, max: number): string | null =>
  typeof v === "string" && v.trim() ? v.trim().slice(0, max) : null;

/** Reads title / channel out of an oEmbed response; anything unexpected becomes null. */
export function parseOEmbed(data: unknown): VideoInfo {
  const o = data && typeof data === "object" ? (data as Record<string, unknown>) : {};
  return { title: text(o.title, 200), channel: text(o.author_name, 100) };
}

/** Length is not part of YouTube's public metadata → never guessed. */
export const VIDEO_DURATION_LABEL = "Unknown";
