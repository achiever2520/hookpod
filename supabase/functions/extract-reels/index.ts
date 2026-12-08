/**
 * extract-reels — 인스타 릴스/게시물에서 대본(음성 인식)과 캡션을 뽑아 주는 Supabase Edge Function
 *
 * 훅팟 웹(`projects/hookpod-web/index.html`)의 `🎬 이 릴스 대본 추출` 버튼이 호출한다.
 *
 *   POST /functions/v1/extract-reels
 *   body: { "url": "https://www.instagram.com/reel/XXXX/" }
 *
 *   성공: { ok: true, url, shortcode, mode: "whisper" | "caption", transcript, caption, note }
 *   실패: { ok: false, error: "bad_url" | "fetch_blocked" | "no_media" | "too_large"
 *                            | "missing_openai_key" | "transcribe_failed" | "server_error",
 *           message, hint?, caption? }
 *
 * 필요한 환경변수(Secret): OPENAI_API_KEY  (없어도 캡션만 뽑아 ok:true 로 돌려준다)
 *
 * 배포:
 *   supabase functions deploy extract-reels --no-verify-jwt   # 웹에서 publishable key 로 부르므로 JWT 검증 끔
 *   supabase secrets set OPENAI_API_KEY=sk-...
 */

const CORS: Record<string, string> = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Access-Control-Max-Age": "86400",
};

const UA =
  "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 " +
  "(KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1";
const MAX_AUDIO_BYTES = 24 * 1024 * 1024; // Whisper 업로드 한도 25MB

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...CORS, "Content-Type": "application/json; charset=utf-8" },
  });
}

function decodeEntities(s: string) {
  return s
    .replace(/&quot;/g, '"')
    .replace(/&#0?39;|&apos;/g, "'")
    .replace(/&amp;/g, "&")
    .replace(/&lt;/g, "<")
    .replace(/&gt;/g, ">")
    .replace(/&#x([0-9a-f]+);/gi, (_, h) => String.fromCodePoint(parseInt(h, 16)))
    .replace(/&#(\d+);/g, (_, d) => String.fromCodePoint(parseInt(d, 10)));
}

/** 캡처 그룹에 담긴 JSON 이스케이프 문자열을 실제 문자열로 되돌린다 */
function unescapeJson(raw: string) {
  try {
    return JSON.parse('"' + raw + '"') as string;
  } catch {
    return raw.replace(/\\n/g, "\n").replace(/\\"/g, '"').replace(/\\\//g, "/").replace(/\\u([0-9a-f]{4})/gi, (_, h) => String.fromCharCode(parseInt(h, 16)));
  }
}

function firstMatch(html: string, patterns: RegExp[]) {
  for (const re of patterns) {
    const m = html.match(re);
    if (m && m[1]) return unescapeJson(m[1]);
  }
  return "";
}

function pickCaption(html: string) {
  const fromJson = firstMatch(html, [
    /"caption":"((?:[^"\\]|\\.)*)"/,
    /"edge_media_to_caption":\{"edges":\[\{"node":\{"text":"((?:[^"\\]|\\.)*)"/,
    /"accessibility_caption":"((?:[^"\\]|\\.)*)"/,
  ]);
  const fromMeta = firstMatch(html, [
    /<meta[^>]+property="og:description"[^>]+content="((?:[^"]|\n)*)"/i,
    /<meta[^>]+name="description"[^>]+content="((?:[^"]|\n)*)"/i,
  ]);
  const caption = (fromJson || decodeEntities(fromMeta || "")).trim();
  return caption.length > 4 && !/^instagram/i.test(caption) ? caption : "";
}

function pickVideoUrl(html: string) {
  return firstMatch(html, [
    /"video_url":"((?:[^"\\]|\\.)*)"/,
    /"contentUrl":"((?:[^"\\]|\\.)*\.mp4[^"]*)"/,
    /<meta[^>]+property="og:video"[^>]+content="([^"]+)"/i,
    /<meta[^>]+property="og:video:secure_url"[^>]+content="([^"]+)"/i,
  ]);
}

async function fetchText(url: string, referer?: string) {
  const res = await fetch(url, {
    headers: {
      "User-Agent": UA,
      "Accept": "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8",
      "Accept-Language": "ko-KR,ko;q=0.9,en;q=0.8",
      ...(referer ? { Referer: referer } : {}),
    },
    redirect: "follow",
  });
  const text = await res.text().catch(() => "");
  return { ok: res.ok, status: res.status, text };
}

/** 릴스 페이지 + embed/captioned 페이지를 차례로 훑어 캡션과 영상 주소를 찾는다 */
async function scrape(code: string) {
  const targets = [
    `https://www.instagram.com/reel/${code}/embed/captioned/`,
    `https://www.instagram.com/p/${code}/embed/captioned/`,
    `https://www.instagram.com/reel/${code}/`,
    `https://www.instagram.com/p/${code}/`,
  ];
  let blocked = false;
  let caption = "";
  let videoUrl = "";
  for (const url of targets) {
    try {
      const r = await fetchText(url, "https://www.instagram.com/");
      if (!r.ok && (r.status === 401 || r.status === 403 || r.status === 429)) blocked = true;
      if (!r.text) continue;
      if (!caption) caption = pickCaption(r.text);
      if (!videoUrl) videoUrl = pickVideoUrl(r.text);
      if (caption && videoUrl) break;
    } catch {
      blocked = true;
    }
  }
  return { caption, videoUrl, blocked };
}

async function transcribe(videoUrl: string, apiKey: string) {
  const res = await fetch(videoUrl, {
    headers: { "User-Agent": UA, Referer: "https://www.instagram.com/", Accept: "*/*" },
    redirect: "follow",
  });
  if (!res.ok) return { error: "no_media" as const, message: `영상 다운로드 실패(${res.status})` };

  const len = Number(res.headers.get("content-length") || 0);
  if (len && len > MAX_AUDIO_BYTES) {
    return { error: "too_large" as const, message: "영상이 24MB를 넘어 음성 인식을 건너뜁니다." };
  }
  const buf = new Uint8Array(await res.arrayBuffer());
  if (!buf.byteLength) return { error: "no_media" as const, message: "빈 영상 응답" };
  if (buf.byteLength > MAX_AUDIO_BYTES) {
    return { error: "too_large" as const, message: "영상이 24MB를 넘어 음성 인식을 건너뜁니다." };
  }

  const form = new FormData();
  form.append("file", new Blob([buf], { type: "video/mp4" }), "reel.mp4");
  form.append("model", "whisper-1");
  form.append("language", "ko");
  form.append("response_format", "json");

  const r = await fetch("https://api.openai.com/v1/audio/transcriptions", {
    method: "POST",
    headers: { Authorization: `Bearer ${apiKey}` },
    body: form,
  });
  const data = await r.json().catch(() => ({}));
  if (!r.ok) {
    return { error: "transcribe_failed" as const, message: (data as any)?.error?.message || `Whisper ${r.status}` };
  }
  return { text: String((data as any)?.text || "").trim() };
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: CORS });
  if (req.method !== "POST") return json({ ok: false, error: "method_not_allowed", message: "POST만 받아요." }, 405);

  let url = "";
  try {
    const body = await req.json();
    url = String(body?.url || "").trim();
  } catch {
    return json({ ok: false, error: "bad_url", message: "body에 { url } 을 담아 보내주세요." }, 400);
  }

  const m = url.match(/instagram\.com\/(?:reel|reels|p|tv)\/([A-Za-z0-9_-]{5,})/i);
  if (!m) {
    return json({ ok: false, error: "bad_url", message: "인스타 릴스/게시물 주소가 아니에요." }, 400);
  }
  const code = m[1];

  try {
    const { caption, videoUrl, blocked } = await scrape(code);
    const apiKey = Deno.env.get("OPENAI_API_KEY") || "";

    if (!apiKey) {
      return json({
        ok: !!caption,
        error: caption ? undefined : "missing_openai_key",
        mode: caption ? "caption" : undefined,
        shortcode: code,
        url,
        caption,
        transcript: "",
        note: caption
          ? "캡션은 가져왔어요. OPENAI_API_KEY를 넣으면 음성 인식 대본까지 뽑힙니다."
          : "OPENAI_API_KEY가 없어서 음성 인식은 건너뜁니다. 캡션도 못 찾았어요.",
        hint: "supabase secrets set OPENAI_API_KEY=sk-... 후 다시 불러 주세요.",
      });
    }

    if (!videoUrl) {
      return json({
        ok: !!caption,
        error: caption ? undefined : (blocked ? "fetch_blocked" : "no_media"),
        mode: caption ? "caption" : undefined,
        shortcode: code,
        url,
        caption,
        transcript: "",
        note: caption ? "캡션만 찾았어요. 영상 주소가 막혀 음성 인식은 못 했습니다." : "영상 주소를 찾지 못했어요.",
        hint: blocked ? "인스타가 서버 접속을 막았어요. 시간을 두고 다시 시도해 주세요." : undefined,
      });
    }

    const t = await transcribe(videoUrl, apiKey);
    if ("error" in t) {
      return json({
        ok: !!caption,
        error: caption ? undefined : t.error,
        mode: caption ? "caption" : undefined,
        shortcode: code,
        url,
        caption,
        transcript: "",
        note: caption ? "캡션은 가져왔어요. " + t.message : t.message,
      });
    }

    return json({
      ok: true,
      mode: "whisper",
      shortcode: code,
      url,
      caption,
      transcript: t.text,
      note: "음성 인식으로 대본을 뽑았어요. 그대로 베끼지 말고 구조만 가져오세요.",
    });
  } catch (e) {
    return json({
      ok: false,
      error: "server_error",
      shortcode: code,
      url,
      message: String((e as Error)?.message || e),
    }, 500);
  }
});
