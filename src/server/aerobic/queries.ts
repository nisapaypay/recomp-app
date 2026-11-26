import "server-only";

import { cache } from "react";
import type { Intensity, AerobicCategory } from "@/lib/aerobic/aerobic";
import type { IsoDate } from "@/lib/program/calendar";
import { youtubeId } from "@/lib/walking/guide";
import { createSupabaseServerClient } from "@/lib/supabase/server";
import { requireUser } from "@/server/auth";
import { getToday } from "@/server/program/queries";
import { getWalkingContext } from "@/server/walking/queries";
import type { ScheduledWalk } from "@/lib/walking/walking";

/** Aerobic / Senam BL data access. RLS limits rows to the signed-in user; queries also filter by user_id. */

export type AerobicSession = {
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
  createdAt: string;
  updatedAt: string;
};

export type SavedVideo = {
  id: string;
  category: AerobicCategory;
  title: string;
  channel: string | null;
  url: string;
  videoId: string;
};

type Row = Record<string, unknown>;
const COLUMNS =
  "id,activity_date,scheduled_date,category,duration_minutes,intensity,rpe,low_impact,video_title,video_url,notes,created_at,updated_at";

function map(r: Row): AerobicSession {
  return {
    id: r.id as string,
    activityDate: r.activity_date as IsoDate,
    scheduledDate: (r.scheduled_date as IsoDate | null) ?? null,
    category: r.category as AerobicCategory,
    durationMinutes: Number(r.duration_minutes),
    intensity: r.intensity as Intensity,
    rpe: (r.rpe as number | null) ?? null,
    lowImpact: Boolean(r.low_impact),
    videoTitle: (r.video_title as string | null) ?? null,
    videoUrl: (r.video_url as string | null) ?? null,
    notes: (r.notes as string | null) ?? null,
    createdAt: r.created_at as string,
    updatedAt: r.updated_at as string,
  };
}

/** The user's aerobic sessions, newest first. */
export const getAerobicSessions = cache(async (from?: IsoDate): Promise<AerobicSession[]> => {
  const user = await requireUser();
  const supabase = await createSupabaseServerClient();
  let query = supabase
    .from("aerobic_sessions")
    .select(COLUMNS)
    .eq("user_id", user.id)
    .order("activity_date", { ascending: false })
    .order("created_at", { ascending: false })
    .limit(500);
  if (from) query = query.gte("activity_date", from);
  const { data, error } = await query;
  if (error) throw new Error(`Could not load aerobic sessions: ${error.message}`);
  return (data as Row[]).map(map);
});

export const getAerobicSession = cache(async (id: string): Promise<AerobicSession | null> => {
  if (!/^[0-9a-f-]{36}$/i.test(id)) return null;
  const user = await requireUser();
  const supabase = await createSupabaseServerClient();
  const { data, error } = await supabase.from("aerobic_sessions").select(COLUMNS).eq("id", id).eq("user_id", user.id).maybeSingle();
  if (error) throw new Error(`Could not load the session: ${error.message}`);
  return data ? map(data as Row) : null;
});

/** The owner's saved senam / aerobic videos (nothing is pre-filled). */
export const getSavedVideos = cache(async (): Promise<SavedVideo[]> => {
  const user = await requireUser();
  const supabase = await createSupabaseServerClient();
  const { data, error } = await supabase
    .from("cardio_videos")
    .select("id,category,title,channel,url")
    .eq("user_id", user.id)
    .order("created_at", { ascending: false });
  if (error) throw new Error(`Could not load saved videos: ${error.message}`);
  return (data as Row[])
    .map((r) => ({
      id: r.id as string,
      category: r.category as AerobicCategory,
      title: r.title as string,
      channel: (r.channel as string | null) ?? null,
      url: r.url as string,
      videoId: youtubeId(r.url as string) ?? "",
    }))
    .filter((v) => v.videoId !== "");
});

export type AerobicContext = {
  today: IsoDate;
  /** The program's Saturdays (cardio days) with their targets. */
  saturdays: ScheduledWalk[];
  /** Saturdays that already have an aerobic session. */
  loggedDates: IsoDate[];
  programActive: boolean;
};

export const getAerobicContext = cache(async (): Promise<AerobicContext> => {
  const [today, walking, user] = await Promise.all([getToday(), getWalkingContext(), requireUser()]);
  const supabase = await createSupabaseServerClient();
  const { data, error } = await supabase
    .from("aerobic_sessions")
    .select("scheduled_date")
    .eq("user_id", user.id)
    .not("scheduled_date", "is", null);
  if (error) throw new Error(`Could not load logged sessions: ${error.message}`);
  return {
    today,
    saturdays: walking.walks.filter((w) => w.alternative),
    loggedDates: (data as Row[]).map((r) => r.scheduled_date as IsoDate),
    programActive: walking.programActive,
  };
});
