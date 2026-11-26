"use server";

import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";
import {
  validateAerobic,
  validateVideo,
  type AerobicErrors,
} from "@/lib/aerobic/aerobic";
import { todayIn, type IsoDate } from "@/lib/program/calendar";
import { scheduledWalks } from "@/lib/walking/walking";
import { createSupabaseServerClient } from "@/lib/supabase/server";
import { requireUser } from "@/server/auth";
import { fetchVideoInfo } from "@/server/walking/video";

/**
 * Aerobic / Senam BL mutations. The server re-validates everything with the same
 * rules as the form (src/lib/aerobic/aerobic.ts); the database adds RLS, the
 * unique scheduled-Saturday index and a validation trigger (migration 16).
 */

const UUID = /^[0-9a-f-]{36}$/i;

export type AerobicFormState = { errors?: AerobicErrors; error?: string };
export type VideoFormState = { error?: string; saved?: boolean };

const DB_ERRORS: Record<string, string> = {
  session_in_future: "The date can't be in the future.",
  not_a_program_aerobic_day: "That isn't one of your program Saturdays.",
};

function revalidateAerobic() {
  revalidatePath("/aerobic", "layout");
  revalidatePath("/dashboard");
  revalidatePath("/workout", "layout");
}

/** Create (no id) or edit (id) an aerobic / senam session. */
export async function saveAerobic(_prev: AerobicFormState, formData: FormData): Promise<AerobicFormState> {
  const user = await requireUser();
  const supabase = await createSupabaseServerClient();
  const id = String(formData.get("id") ?? "");
  if (id && !UUID.test(id)) return { error: "Invalid session." };

  const [program, targets, logged, existing] = await Promise.all([
    supabase
      .from("user_programs")
      .select("start_date")
      .eq("user_id", user.id)
      .in("status", ["active", "completed"])
      .order("created_at", { ascending: false })
      .limit(1)
      .maybeSingle(),
    supabase
      .from("program_days")
      .select("week_number,day_of_week,walking_target_min_minutes,walking_target_max_minutes")
      .eq("activity_type", "aerobic"),
    supabase.from("aerobic_sessions").select("id,scheduled_date").eq("user_id", user.id).not("scheduled_date", "is", null),
    id
      ? supabase.from("aerobic_sessions").select("id,scheduled_date").eq("id", id).eq("user_id", user.id).maybeSingle()
      : Promise.resolve({ data: null, error: null }),
  ]);
  if (program.error || targets.error || logged.error || existing.error) return { error: "Could not load your program. Try again." };
  if (id && !existing.data) return { error: "This session no longer exists." };

  const saturdays = program.data
    ? scheduledWalks(
        program.data.start_date as IsoDate,
        (targets.data ?? []).map((t) => ({
          week: t.week_number as number,
          dayOfWeek: t.day_of_week as number,
          minMinutes: (t.walking_target_min_minutes as number | null) ?? 0,
          maxMinutes: (t.walking_target_max_minutes as number | null) ?? 0,
        })),
      )
    : [];
  const editingScheduledDate = (existing.data?.scheduled_date as IsoDate | null | undefined) ?? null;
  const loggedDates = new Set((logged.data ?? []).filter((r) => r.id !== id).map((r) => r.scheduled_date as IsoDate));

  const result = validateAerobic(
    {
      activityDate: String(formData.get("activityDate") ?? ""),
      scheduledDate: String(formData.get("scheduledDate") ?? ""),
      category: String(formData.get("category") ?? ""),
      minutes: String(formData.get("minutes") ?? ""),
      intensity: String(formData.get("intensity") ?? ""),
      rpe: String(formData.get("rpe") ?? ""),
      lowImpact: formData.get("lowImpact") === "on",
      videoTitle: String(formData.get("videoTitle") ?? ""),
      videoUrl: String(formData.get("videoUrl") ?? ""),
      notes: String(formData.get("notes") ?? ""),
    },
    { today: todayIn(), saturdays, loggedDates, editingScheduledDate },
  );
  if (!result.ok) return { errors: result.errors };

  const v = result.value;
  const row = {
    activity_date: v.activityDate,
    scheduled_date: v.scheduledDate,
    category: v.category,
    duration_minutes: v.durationMinutes,
    intensity: v.intensity,
    rpe: v.rpe,
    low_impact: v.lowImpact,
    video_title: v.videoTitle,
    video_url: v.videoUrl,
    notes: v.notes,
  };
  const { data: saved, error } = id
    ? await supabase.from("aerobic_sessions").update(row).eq("id", id).eq("user_id", user.id).select("id").maybeSingle()
    : await supabase.from("aerobic_sessions").insert({ ...row, user_id: user.id }).select("id").single();
  if (error) {
    if (error.code === "23505") {
      return { errors: { scheduledDate: "That Saturday already has a session. Log this one as an extra session instead." } };
    }
    const known = Object.keys(DB_ERRORS).find((k) => error.message.includes(k));
    return { error: known ? DB_ERRORS[known] : "Could not save the session. Try again." };
  }
  if (!saved) return { error: "This session no longer exists." };
  revalidateAerobic();
  redirect(id ? `/aerobic/${id}?saved=1` : `/aerobic?saved=${saved.id as string}`);
}

/** Delete one of the user's aerobic sessions (confirmed in the UI). */
export async function deleteAerobic(id: string): Promise<{ ok: boolean; error?: string }> {
  if (!UUID.test(id)) return { ok: false, error: "Invalid session." };
  const user = await requireUser();
  const supabase = await createSupabaseServerClient();
  const { error, count } = await supabase.from("aerobic_sessions").delete({ count: "exact" }).eq("id", id).eq("user_id", user.id);
  if (error) return { ok: false, error: "Could not delete the session. Try again." };
  if (count === 0) return { ok: false, error: "This session no longer exists." };
  revalidateAerobic();
  return { ok: true };
}

/** Save one of the owner's own YouTube videos. Title / channel come from YouTube when it answers. */
export async function addCardioVideo(_prev: VideoFormState, formData: FormData): Promise<VideoFormState> {
  const user = await requireUser();
  const supabase = await createSupabaseServerClient();
  const { data: existing, error: loadError } = await supabase.from("cardio_videos").select("url").eq("user_id", user.id);
  if (loadError) return { error: "Could not load your videos. Try again." };

  const result = validateVideo(
    { category: String(formData.get("category") ?? ""), title: String(formData.get("title") ?? ""), url: String(formData.get("url") ?? "") },
    (existing ?? []).map((r) => r.url as string),
  );
  if (!result.ok) return { error: result.error };

  const info = await fetchVideoInfo(result.value.id);
  const title = result.value.title || info?.title || "Saved video";
  const { error } = await supabase.from("cardio_videos").insert({
    user_id: user.id,
    category: result.value.category,
    title: title.slice(0, 150),
    channel: info?.channel ?? null,
    url: result.value.url,
  });
  if (error) return { error: error.code === "23505" ? "This video is already saved." : "Could not save the video. Try again." };
  revalidatePath("/aerobic", "layout");
  revalidatePath("/workout", "layout");
  return { saved: true };
}

export async function removeCardioVideo(id: string): Promise<{ ok: boolean; error?: string }> {
  if (!UUID.test(id)) return { ok: false, error: "Invalid video." };
  const user = await requireUser();
  const supabase = await createSupabaseServerClient();
  const { error } = await supabase.from("cardio_videos").delete().eq("id", id).eq("user_id", user.id);
  if (error) return { ok: false, error: "Could not remove the video. Try again." };
  revalidatePath("/aerobic", "layout");
  revalidatePath("/workout", "layout");
  return { ok: true };
}
