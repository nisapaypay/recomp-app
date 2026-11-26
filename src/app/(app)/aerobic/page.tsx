import type { Metadata } from "next";
import Link from "next/link";
import { Suspense } from "react";
import { HeartPulse } from "lucide-react";
import { AerobicForm } from "@/components/aerobic/aerobic-form";
import { AerobicList } from "@/components/aerobic/aerobic-list";
import { CardioWeekCard } from "@/components/aerobic/cardio-week-card";
import { VideoManager } from "@/components/aerobic/video-manager";
import { PageContainer, PageHeader, PageSection } from "@/components/layout/page";
import { Alert } from "@/components/ui/alert";
import { Card, CardHeader } from "@/components/ui/card";
import { EmptyState } from "@/components/ui/empty-state";
import { Skeleton } from "@/components/ui/skeleton";
import { isIsoDate, type IsoDate } from "@/lib/program/calendar";
import { getAerobicContext, getAerobicSessions, getSavedVideos } from "@/server/aerobic/queries";
import { getCardioWeekSummary } from "@/server/aerobic/summary";

export const metadata: Metadata = { title: "Aerobic / Senam BL" };

export default function AerobicPage({ searchParams }: PageProps<"/aerobic">) {
  return (
    <PageContainer>
      <PageHeader
        eyebrow="Saturday cardio"
        title="Aerobic / Senam BL"
        description="Log senam BL or aerobic sessions with how hard they felt. Walking is an allowed alternative on Saturdays. Cardio doesn't have to be hard: use the talk test."
      />
      <Suspense fallback={<Skeleton className="h-96 rounded-card" />}>
        <AerobicContent searchParams={searchParams} />
      </Suspense>
    </PageContainer>
  );
}

async function AerobicContent({ searchParams }: { searchParams: PageProps<"/aerobic">["searchParams"] }) {
  const params = await searchParams;
  const saved = typeof params.saved === "string" ? params.saved : null;
  const preselect = typeof params.day === "string" && isIsoDate(params.day) ? (params.day as IsoDate) : null;
  const [ctx, sessions, videos, summary] = await Promise.all([getAerobicContext(), getAerobicSessions(), getSavedVideos(), getCardioWeekSummary()]);

  return (
    <div className="grid gap-6 lg:grid-cols-[minmax(0,1fr)_minmax(0,1.15fr)] lg:gap-8">
      <Card padding="lg" className="self-start">
        <div id="log" className="scroll-mt-24">
          <CardHeader eyebrow="New entry" title="Log a session" />
          {saved ? (
            <Alert tone="success" className="mb-4">
              Session saved. <Link href={`/aerobic/${saved}`} className="font-semibold underline underline-offset-2">View it</Link>
            </Alert>
          ) : null}
          <AerobicForm
            key={`${sessions.length}-${preselect ?? ""}`}
            today={ctx.today}
            saturdays={ctx.saturdays}
            loggedDates={ctx.loggedDates}
            videos={videos}
            preselect={preselect}
          />
        </div>
      </Card>

      <div className="space-y-6">
        <CardioWeekCard summary={summary} />
        <Card padding="lg" id="videos" className="scroll-mt-24">
          <CardHeader eyebrow="Your videos" title="Senam BL & aerobic videos" />
          <VideoManager videos={videos} />
        </Card>
      </div>

      <PageSection title="History" className="mt-2 lg:col-span-2">
        {sessions.length === 0 ? (
          <EmptyState icon={HeartPulse} title="No sessions logged yet" description="Log your first senam or aerobic session with the form." />
        ) : (
          <AerobicList sessions={sessions} />
        )}
      </PageSection>
    </div>
  );
}
