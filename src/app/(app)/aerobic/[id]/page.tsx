import type { Metadata } from "next";
import Link from "next/link";
import { notFound } from "next/navigation";
import { Suspense } from "react";
import { ChevronLeft, ExternalLink } from "lucide-react";
import { AerobicForm } from "@/components/aerobic/aerobic-form";
import { DeleteAerobicButton } from "@/components/aerobic/delete-aerobic-button";
import { PageContainer, PageSection } from "@/components/layout/page";
import { Alert } from "@/components/ui/alert";
import { Badge } from "@/components/ui/badge";
import { buttonClasses } from "@/components/ui/button";
import { Card } from "@/components/ui/card";
import { Skeleton } from "@/components/ui/skeleton";
import { CATEGORY_LABEL, INTENSITY_INFO, formatMinutes } from "@/lib/aerobic/aerobic";
import { formatDate, formatDateTime } from "@/lib/program/format";
import { formatTarget } from "@/lib/walking/walking";
import { getAerobicContext, getAerobicSession, getSavedVideos } from "@/server/aerobic/queries";

export const metadata: Metadata = { title: "Aerobic session" };

export default function AerobicSessionPage({ params, searchParams }: PageProps<"/aerobic/[id]">) {
  return (
    <PageContainer className="max-w-4xl">
      <Link
        href="/aerobic"
        className="mb-4 inline-flex h-11 items-center gap-1 rounded-control pr-2 text-sm font-medium text-ink-soft hover:text-ink"
      >
        <ChevronLeft aria-hidden className="size-4.5" />
        Aerobic / Senam BL
      </Link>
      <Suspense fallback={<Skeleton className="h-96 rounded-card" />}>
        <Content params={params} searchParams={searchParams} />
      </Suspense>
    </PageContainer>
  );
}

async function Content({
  params,
  searchParams,
}: {
  params: PageProps<"/aerobic/[id]">["params"];
  searchParams: PageProps<"/aerobic/[id]">["searchParams"];
}) {
  const [{ id }, query] = await Promise.all([params, searchParams]);
  const session = await getAerobicSession(id);
  if (!session) notFound();
  const [ctx, videos] = await Promise.all([getAerobicContext(), getSavedVideos()]);
  const plan = session.scheduledDate ? (ctx.saturdays.find((d) => d.date === session.scheduledDate) ?? null) : null;

  return (
    <div className="space-y-6">
      <header>
        <p className="text-overline uppercase text-accent-600">
          {plan ? `Saturday cardio · Week ${plan.week}` : session.scheduledDate ? "Program Saturday" : "Extra session"}
        </p>
        <h1 className="mt-1 text-title md:text-display">{formatDate(session.activityDate, "full")}</h1>
        <p className="mt-1 text-[0.9375rem] text-ink-muted">
          {session.scheduledDate
            ? `Scheduled ${formatDate(session.scheduledDate, "full")}${session.activityDate > session.scheduledDate ? " · logged as a catch-up" : ""}`
            : "Outside the schedule — it adds to your weekly minutes but doesn't complete a Saturday."}
        </p>
      </header>

      {query.saved ? <Alert tone="success">Changes saved.</Alert> : null}

      <dl className="grid grid-cols-2 gap-3 md:grid-cols-4">
        <Metric label="Type" value={CATEGORY_LABEL[session.category]} />
        <Metric label="Duration" value={formatMinutes(session.durationMinutes)} />
        <Metric label="Intensity" value={INTENSITY_INFO[session.intensity].label} />
        <Metric label="Effort" value={session.rpe !== null ? `${session.rpe} / 10` : "—"} />
        {plan ? (
          <div className="col-span-2 rounded-card border border-line/70 bg-surface p-4 shadow-card md:col-span-4">
            <dt className="text-caption text-ink-muted">Session target</dt>
            <dd className="mt-0.5 flex flex-wrap items-center gap-2 text-heading">
              {formatTarget(plan.targetMin, plan.targetMax)}
              {session.durationMinutes >= plan.targetMin ? (
                <Badge tone="success">Target reached</Badge>
              ) : (
                <Badge tone="warning">{plan.targetMin - session.durationMinutes} min short</Badge>
              )}
              {session.lowImpact ? <Badge>Low impact</Badge> : null}
            </dd>
          </div>
        ) : null}
      </dl>
      <p className="text-sm text-ink-muted">{INTENSITY_INFO[session.intensity].talk}</p>
      {session.videoUrl ? (
        <a href={session.videoUrl} target="_blank" rel="noopener noreferrer" className={buttonClasses({ variant: "secondary", size: "md" })}>
          <ExternalLink aria-hidden className="size-4" />
          {session.videoTitle ?? "Open the video"}
        </a>
      ) : null}
      {session.notes ? <p className="text-[0.9375rem] text-ink-soft">“{session.notes}”</p> : null}
      <p className="text-caption text-ink-muted">
        Logged {formatDateTime(session.createdAt)}
        {session.updatedAt !== session.createdAt ? ` · edited ${formatDateTime(session.updatedAt)}` : ""}
      </p>

      <PageSection title="Edit">
        <Card padding="lg">
          <AerobicForm
            today={ctx.today}
            saturdays={ctx.saturdays}
            loggedDates={ctx.loggedDates}
            videos={videos}
            initial={{
              id: session.id,
              activityDate: session.activityDate,
              scheduledDate: session.scheduledDate,
              category: session.category,
              durationMinutes: session.durationMinutes,
              intensity: session.intensity,
              rpe: session.rpe,
              lowImpact: session.lowImpact,
              videoTitle: session.videoTitle,
              videoUrl: session.videoUrl,
              notes: session.notes,
            }}
          />
        </Card>
      </PageSection>

      <DeleteAerobicButton id={session.id} scheduledLabel={plan ? `Saturday ${formatDate(plan.date, "long")}` : null} />
    </div>
  );
}

function Metric({ label, value }: { label: string; value: string }) {
  return (
    <div className="rounded-card border border-line/70 bg-surface p-4 shadow-card">
      <dt className="text-caption text-ink-muted">{label}</dt>
      <dd className="mt-0.5 text-heading tabular-nums">{value}</dd>
    </div>
  );
}
