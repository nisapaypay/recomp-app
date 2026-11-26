import { cacheLife } from "next/cache";
import { WALKING_VIDEO_ID, oEmbedUrl, parseOEmbed, type VideoInfo } from "@/lib/walking/guide";

/**
 * Title and channel of a YouTube video from YouTube's public oEmbed endpoint (no
 * API key, no user data sent). Never throws: cards work without the metadata.
 * The video's LENGTH is not part of this data and is never guessed.
 */
export async function fetchVideoInfo(id: string): Promise<VideoInfo | null> {
  try {
    const res = await fetch(oEmbedUrl(id), { signal: AbortSignal.timeout(4000) });
    if (!res.ok) return null;
    return parseOEmbed(await res.json());
  } catch {
    return null;
  }
}

/** Cached for hours; a failed lookup is only cached for a few seconds. */
export async function getVideoInfo(id: string): Promise<VideoInfo> {
  "use cache";
  cacheLife("hours");
  const info = await fetchVideoInfo(id);
  if (info) return info;
  cacheLife("seconds");
  return { title: null, channel: null };
}

export const getWalkingVideoInfo = () => getVideoInfo(WALKING_VIDEO_ID);
