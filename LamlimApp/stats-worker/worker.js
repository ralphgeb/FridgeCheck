// Lamlim's stats service (a Cloudflare Worker with a D1 database). Deployed by .github/workflows/lamlim-stats-worker.yml.
//   POST /e       the game sends its events here in batches (no sign-in; anonymous random phone IDs only)
//   GET  /stats   the numbers for the dashboard at halopro.xyz/lamlim/stats (needs the ADMIN_KEY password)

const EVENTS = new Set(["first_open", "session_start", "session_end", "level_start", "level_win", "level_lose", "tray_full",
  "rescue", "booster", "ad_start", "ad_done", "purchase", "store_open", "language"]);

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "Authorization, Content-Type",
  "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
};
const json = (o, status = 200) => new Response(JSON.stringify(o), { status, headers: { "Content-Type": "application/json", ...cors } });
const str = (v, n) => (typeof v === "string" ? v.slice(0, n) : null);
const num = (v) => (typeof v === "number" && isFinite(v) ? v : null);

export default {
  async fetch(req, env) {
    const url = new URL(req.url);
    if (req.method === "OPTIONS") return new Response(null, { headers: cors });
    if (req.method === "POST" && url.pathname === "/e") return collect(req, env);
    if (req.method === "GET" && url.pathname === "/stats") return stats(req, env, url);
    if (url.pathname === "/") return json({ ok: true, service: "lamlim-stats" });
    return json({ error: "not found" }, 404);
  },
};

async function collect(req, env) {
  let body;
  try { body = await req.json(); } catch { return json({ error: "bad json" }, 400); }
  const list = Array.isArray(body?.events) ? body.events.slice(0, 500) : null;
  if (!list) return json({ error: "no events" }, 400);
  const now = Date.now();
  const day = new Date(now).toISOString().slice(0, 10);
  const country = req.cf?.country || null;        // Cloudflare's guess from the connection, a fallback for the phone's region
  const rows = [];
  for (const e of list) {
    const name = str(e?.n, 24), uid = str(e?.u, 40);
    if (!name || !uid || !EVENTS.has(name)) continue;
    rows.push(env.DB.prepare(
      "INSERT INTO events (day, at, ct, name, uid, sid, level, num, str, ver, build, lang, region, device, os, test) VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)"
    ).bind(day, now, num(e.t), name, uid, str(e.s, 40), num(e.lv), num(e.num), str(e.str, 60), str(e.v, 12), str(e.b, 12),
      str(e.l, 4), str(e.r, 4) || country, str(e.d, 24), str(e.o, 12), e.x ? 1 : 0));
  }
  if (rows.length) await env.DB.batch(rows);
  // keep two years at most (the privacy policy promises it); cheap thanks to the day index, and only now and then
  if (Math.random() < 0.01) await env.DB.prepare("DELETE FROM events WHERE day < date('now','-730 days')").run();
  return json({ ok: true, saved: rows.length });
}

async function stats(req, env, url) {
  const key = (req.headers.get("Authorization") || "").replace(/^Bearer\s+/i, "") || url.searchParams.get("key") || "";
  if (!env.ADMIN_KEY || key !== env.ADMIN_KEY) return json({ error: "wrong password" }, 401);
  const days = Math.max(1, Math.min(365, parseInt(url.searchParams.get("days") || "90", 10)));
  const test = url.searchParams.get("test") === "1" ? 1 : 0;   // 1: TestFlight copies too
  const from = new Date(Date.now() - (days - 1) * 86400000).toISOString().slice(0, 10);
  const W = `day >= ?1 AND test <= ?2`;
  const q = (sql, ...a) => env.DB.prepare(sql).bind(from, test, ...a).all().then((r) => r.results);

  const [daily, levels, countries, langs, versions, boosters, ads, purchases, retention, totals] = await Promise.all([
    q(`SELECT day,
         COUNT(DISTINCT uid) AS active,
         COUNT(DISTINCT CASE WHEN name='first_open' THEN uid END) AS new_users,
         SUM(name='session_start') AS sessions,
         ROUND(COALESCE(SUM(CASE WHEN name='session_end' THEN MIN(num, 14400) END), 0) / 60.0, 1) AS minutes,
         SUM(name='level_start') AS starts, SUM(name='level_win') AS wins, SUM(name='level_lose') AS losses,
         SUM(name='ad_done' AND num=1) AS ads,
         SUM(name='purchase') AS purchases, ROUND(COALESCE(SUM(CASE WHEN name='purchase' THEN num END), 0), 2) AS revenue
       FROM events WHERE ${W} GROUP BY day ORDER BY day`),
    q(`SELECT level,
         SUM(name='level_start') AS starts, SUM(name='level_win') AS wins, SUM(name='level_lose') AS losses,
         SUM(name='tray_full') AS tray_full, SUM(name='booster') AS boosters, SUM(name='rescue') AS rescues,
         COUNT(DISTINCT CASE WHEN name='level_start' THEN uid END) AS players,
         COUNT(DISTINCT CASE WHEN name='level_win' THEN uid END) AS finishers,
         ROUND(AVG(CASE WHEN name='level_win' THEN num END)) AS win_seconds
       FROM events WHERE ${W} AND level IS NOT NULL GROUP BY level ORDER BY level`),
    q(`SELECT COALESCE(region,'?') AS k, COUNT(DISTINCT uid) AS n FROM events WHERE ${W} GROUP BY k ORDER BY n DESC LIMIT 30`),
    q(`SELECT COALESCE(lang,'?') AS k, COUNT(DISTINCT uid) AS n FROM events WHERE ${W} GROUP BY k ORDER BY n DESC`),
    q(`SELECT COALESCE(build,'?') AS k, COUNT(DISTINCT uid) AS n FROM events WHERE ${W} GROUP BY k ORDER BY n DESC LIMIT 12`),
    q(`SELECT COALESCE(str,'?') AS k, COUNT(*) AS n, SUM(num > 0) AS paid FROM events WHERE ${W} AND name='booster' GROUP BY k ORDER BY n DESC`),
    q(`SELECT COALESCE(str,'?') AS k, SUM(name='ad_start') AS started, SUM(name='ad_done' AND num=1) AS watched
       FROM events WHERE ${W} AND name IN ('ad_start','ad_done') GROUP BY k ORDER BY watched DESC`),
    q(`SELECT COALESCE(str,'?') AS k, COUNT(*) AS n, ROUND(SUM(num), 2) AS revenue FROM events WHERE ${W} AND name='purchase' GROUP BY k ORDER BY n DESC`),
    // of the phones that first opened the game on a day, how many came back 1 and 7 days later
    q(`WITH f AS (SELECT uid, MIN(day) AS d0 FROM events WHERE test <= ?2 GROUP BY uid HAVING MIN(day) >= ?1),
            a AS (SELECT DISTINCT uid, day FROM events WHERE ${W})
       SELECT f.d0 AS day, COUNT(*) AS cohort,
         SUM(EXISTS (SELECT 1 FROM a WHERE a.uid=f.uid AND a.day=date(f.d0,'+1 day'))) AS d1,
         SUM(EXISTS (SELECT 1 FROM a WHERE a.uid=f.uid AND a.day=date(f.d0,'+7 day'))) AS d7
       FROM f GROUP BY f.d0 ORDER BY f.d0`),
    q(`SELECT COUNT(DISTINCT uid) AS users, SUM(name='session_start') AS sessions,
         ROUND(COALESCE(SUM(CASE WHEN name='session_end' THEN MIN(num, 14400) END), 0) / 60.0, 1) AS minutes,
         SUM(name='level_win') AS wins, MAX(CASE WHEN name='level_win' THEN level END) AS furthest,
         ROUND(COALESCE(SUM(CASE WHEN name='purchase' THEN num END), 0), 2) AS revenue, SUM(name='ad_done' AND num=1) AS ads
       FROM events WHERE ${W}`),
  ]);
  return json({ from, days, test: !!test, totals: totals[0] || {}, daily, levels, countries, langs, versions, boosters, ads, purchases, retention });
}
