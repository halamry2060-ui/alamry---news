/**
 * ALAMRY NEWS — Dynamic Open Graph share endpoint
 *
 * Deploy as a Cloudflare Worker, then share:
 * https://YOUR-WORKER.workers.dev/share/ARTICLE_ID
 *
 * Required Worker variables:
 *   SUPABASE_URL = https://qiqwfijxsjldfmtcyqpq.supabase.co
 *   SUPABASE_PUBLISHABLE_KEY = sb_publishable_...
 *
 * No service-role key is required or should ever be used here.
 */
const SITE_URL = "https://alamry---news.h-alamry2060.workers.dev/";

function esc(value = "") {
  return String(value).replace(/[&<>"']/g, ch => ({
    "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;"
  })[ch]);
}

function absoluteUrl(value, base) {
  try {
    const url = new URL(value, base);
    return url.protocol === "https:" ? url.href : "";
  } catch {
    return "";
  }
}

function imageMime(value) {
  try {
    const path = new URL(value).pathname.toLowerCase();
    if (path.endsWith(".png")) return "image/png";
    if (path.endsWith(".webp")) return "image/webp";
    if (path.endsWith(".gif")) return "image/gif";
    return "image/jpeg";
  } catch {
    return "image/jpeg";
  }
}

function page({ title, description, image, articleUrl, missing = false }) {
  const safeTitle = esc(title);
  const safeDescription = esc(description);
  const safeImage = esc(image);
  const safeUrl = esc(articleUrl);
  const redirect = missing ? "" :
    '<script>setTimeout(function(){location.replace(' + JSON.stringify(articleUrl) + ');},900);</script>';
  return `<!doctype html>
<html lang="ar" dir="rtl">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>${safeTitle}</title>
<meta name="description" content="${safeDescription}">
<link rel="canonical" href="${safeUrl}">
<meta property="og:type" content="article">
<meta property="og:site_name" content="العامري نيوز">
<meta property="og:locale" content="ar_AR">
<meta property="og:title" content="${safeTitle}">
<meta property="og:description" content="${safeDescription}">
<meta property="og:url" content="${safeUrl}">
<meta property="og:image" content="${safeImage}">
<meta property="og:image:secure_url" content="${safeImage}">
<meta property="og:image:type" content="${imageMime(image)}">
<meta property="og:image:alt" content="${safeTitle}">
<meta name="twitter:card" content="summary_large_image">
<meta name="twitter:title" content="${safeTitle}">
<meta name="twitter:description" content="${safeDescription}">
<meta name="twitter:image" content="${safeImage}">
<meta http-equiv="cache-control" content="no-cache">
<style>body{font-family:Arial,sans-serif;background:#f4f7f4;color:#124116;text-align:center;padding:12vh 20px}a{color:#1b5e20;font-weight:bold}</style>
</head>
<body>
<h1>${safeTitle}</h1><p>${safeDescription}</p>
<p><a href="${safeUrl}">افتح المقال على العامري نيوز</a></p>
${redirect}
</body></html>`;
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    const match = url.pathname.match(/^\/share\/([^/]+)\/?$/);
    if (!match) return new Response("ALAMRY NEWS share endpoint is running.", {
      headers: { "content-type": "text/plain; charset=utf-8" }
    });

    if (!env.SUPABASE_URL || !env.SUPABASE_PUBLISHABLE_KEY) {
      return new Response("Worker configuration is incomplete.", { status: 500 });
    }

    const id = decodeURIComponent(match[1]);
    const api = new URL("/rest/v1/articles", env.SUPABASE_URL);
    api.searchParams.set("select", "id,title,excerpt,image_url,status");
    api.searchParams.set("id", "eq." + id);
    api.searchParams.set("status", "eq.published");
    api.searchParams.set("limit", "1");

    try {
      const result = await fetch(api.toString(), {
        headers: {
          apikey: env.SUPABASE_PUBLISHABLE_KEY,
          Authorization: "Bearer " + env.SUPABASE_PUBLISHABLE_KEY,
          Accept: "application/json"
        },
        cf: { cacheTtl: 0, cacheEverything: false }
      });
      if (!result.ok) throw new Error("Supabase returned " + result.status);
      const rows = await result.json();
      const article = Array.isArray(rows) ? rows[0] : null;
      if (!article) {
        return new Response(page({
          title: "المقال غير متاح | العامري نيوز",
          description: "قد يكون المقال غير منشور أو لم يعد متاحًا.",
          image: "",
          articleUrl: SITE_URL,
          missing: true
        }), { status: 404, headers: { "content-type": "text/html; charset=utf-8", "cache-control": "no-store" } });
      }

      const articleUrl = SITE_URL + "?article=" + encodeURIComponent(article.id);
      const image = absoluteUrl(article.image_url, env.SUPABASE_URL);
      const description = String(article.excerpt || "اقرأ التفاصيل والتغطية الزراعية عبر منصة العامري نيوز.").slice(0, 300);
      return new Response(page({
        title: article.title || "العامري نيوز",
        description,
        image,
        articleUrl
      }), {
        headers: {
          "content-type": "text/html; charset=utf-8",
          "cache-control": "public, max-age=60, s-maxage=60",
          "x-content-type-options": "nosniff"
        }
      });
    } catch (error) {
      return new Response("تعذر إنشاء معاينة المقال. " + esc(error.message), {
        status: 502,
        headers: { "content-type": "text/plain; charset=utf-8", "cache-control": "no-store" }
      });
    }
  }
};
