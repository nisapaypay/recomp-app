import assert from "node:assert/strict";
import { test } from "node:test";
import {
  VIDEO_DURATION_LABEL,
  WALKING_VIDEO_ID,
  WALKING_VIDEO_URL,
  oEmbedUrl,
  parseOEmbed,
  thumbnailUrl,
  watchUrl,
  youtubeId,
} from "../../src/lib/walking/guide.ts";

test("the walking guide is the requested YouTube video", () => {
  assert.equal(WALKING_VIDEO_URL, "https://www.youtube.com/watch?v=m3v3PN5bvZo");
  assert.equal(WALKING_VIDEO_ID, "m3v3PN5bvZo");
  assert.equal(watchUrl(WALKING_VIDEO_ID), WALKING_VIDEO_URL);
  assert.equal(thumbnailUrl(WALKING_VIDEO_ID), "https://i.ytimg.com/vi/m3v3PN5bvZo/hqdefault.jpg");
  assert.ok(oEmbedUrl(WALKING_VIDEO_ID).includes(encodeURIComponent(WALKING_VIDEO_URL)));
});

test("youtubeId understands the usual link shapes and rejects everything else", () => {
  const id = "m3v3PN5bvZo";
  for (const url of [
    `https://www.youtube.com/watch?v=${id}`,
    `https://youtube.com/watch?v=${id}&t=30s`,
    `https://m.youtube.com/watch?v=${id}`,
    `https://youtu.be/${id}`,
    `https://www.youtube.com/embed/${id}`,
    `https://www.youtube.com/shorts/${id}`,
  ]) assert.equal(youtubeId(url), id, url);
  for (const bad of ["", "not a url", "https://example.com/watch?v=m3v3PN5bvZo", "https://www.youtube.com/watch?v=short",
                     "https://www.youtube.com/watch", "javascript:alert(1)", "https://evil.com/youtu.be/m3v3PN5bvZo"]) {
    assert.equal(youtubeId(bad), null, bad);
  }
});

test("the video length is never guessed", () => {
  assert.equal(VIDEO_DURATION_LABEL, "Unknown");
  // Even a title that mentions minutes must not turn into a duration.
  assert.deepEqual(parseOEmbed({ title: "30-Minute Power Walking Workout", author_name: "Walk at Home" }),
    { title: "30-Minute Power Walking Workout", channel: "Walk at Home" });
});

test("oEmbed parsing tolerates missing or odd data", () => {
  assert.deepEqual(parseOEmbed(null), { title: null, channel: null });
  assert.deepEqual(parseOEmbed("x"), { title: null, channel: null });
  assert.deepEqual(parseOEmbed({ title: 42, author_name: "" }), { title: null, channel: null });
  assert.equal(parseOEmbed({ title: "x".repeat(500) }).title.length, 200);
});
