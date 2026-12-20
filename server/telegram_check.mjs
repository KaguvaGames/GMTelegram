// Checks the signed start data of a Telegram Mini App (telegram_get_init_data). Node 18 or newer, no packages.
// The rules: https://core.telegram.org/bots/webapps#validating-data-received-via-the-mini-app
import crypto from "node:crypto";

/** Returns { ok: true, user, start_param, auth_date, query_id } or { ok: false, reason }. */
export function checkInitData(initData, botToken, maxAgeSeconds = 86400, now = Date.now()) {
  if (typeof initData !== "string" || initData.length === 0 || initData.length > 8192) return { ok: false, reason: "no data" };
  const p = new URLSearchParams(initData), seen = new Set(), lines = [];
  let hash = "";
  for (const [k, v] of p) {
    if (seen.has(k)) return { ok: false, reason: "a field twice" };
    seen.add(k);
    if (k === "hash") hash = v; else lines.push(`${k}=${v}`);
  }
  const secret = crypto.createHmac("sha256", "WebAppData").update(botToken).digest();
  const want = crypto.createHmac("sha256", secret).update(lines.sort().join("\n")).digest();
  const got = /^[0-9a-f]{64}$/i.test(hash) ? Buffer.from(hash, "hex") : Buffer.alloc(32);
  if (!crypto.timingSafeEqual(want, got)) return { ok: false, reason: "wrong signature" };
  const authDate = Number(p.get("auth_date"));
  const age = now / 1000 - authDate;
  if (!(authDate > 0) || age > maxAgeSeconds || age < -300) return { ok: false, reason: "too old" };
  let user = null;
  try { user = JSON.parse(p.get("user") || "null"); } catch { return { ok: false, reason: "broken user" }; }
  return { ok: true, user, start_param: p.get("start_param") || "", auth_date: authDate, query_id: p.get("query_id") || "" };
}
