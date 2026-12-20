// A small server for a game that uses GMTelegram: says who plays, and sells things for Telegram Stars.
// Node 18 or newer, no packages. An example: one process, orders in a JSON file. Read README.md first.
//   BOT_TOKEN=... WEBHOOK_SECRET=... ALLOW_ORIGIN=https://your-game.example node server.mjs
import http from "node:http";
import fs from "node:fs";
import crypto from "node:crypto";
import { pathToFileURL } from "node:url";
import { checkInitData } from "./telegram_check.mjs";

const ITEMS = { coins50: { title: "50 coins", description: "50 coins for your game", stars: 10, coins: 50 } };   // what you sell

export function makeServer({ token, webhookSecret, origin = "", api = "https://api.telegram.org", file = "orders.json", log = console.log }) {
  if (!token || !webhookSecret) throw new Error("BOT_TOKEN and WEBHOOK_SECRET are needed");
  // orders: id -> { user_id, item, stars, paid, charge_id }; players: user_id -> { coins }
  let db = { orders: {}, players: {} };
  try { db = JSON.parse(fs.readFileSync(file, "utf8")); } catch { }
  const save = () => { fs.writeFileSync(file + ".new", JSON.stringify(db)); fs.renameSync(file + ".new", file); };
  const bot = async (method, params) => {
    const r = await (await fetch(`${api}/bot${token}/${method}`, { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify(params) })).json();
    if (!r.ok) throw new Error(`${method}: ${r.description}`);
    return r.result;
  };
  const read = (req) => new Promise((ok, no) => {
    let s = "", n = 0;
    req.on("data", (c) => { n += c.length; if (n > 100000) { no(new Error("too long")); req.destroy(); } else s += c; });
    req.on("end", () => { try { ok(JSON.parse(s)); } catch { no(new Error("not JSON")); } });
    req.on("error", no);
  });

  // Telegram tells the bot what happened. Only this counts as paid, never the game's word.
  async function update(u) {
    const q = u.pre_checkout_query, pay = u.message && u.message.successful_payment;
    if (q) {                                     // must be answered within 10 seconds
      const o = db.orders[q.invoice_payload];
      const ok = !!o && !o.paid && q.currency === "XTR" && q.total_amount === o.stars;
      await bot("answerPreCheckoutQuery", ok ? { pre_checkout_query_id: q.id, ok } : { pre_checkout_query_id: q.id, ok, error_message: "This order isn't open any more." });
    } else if (pay) {
      const o = db.orders[pay.invoice_payload];
      if (!o || o.paid || pay.currency !== "XTR" || pay.total_amount !== o.stars) return;   // Telegram may send an update twice
      o.paid = true; o.charge_id = pay.telegram_payment_charge_id;                           // needed for refundStarPayment
      const p = db.players[o.user_id] || (db.players[o.user_id] = { coins: 0 });
      p.coins += ITEMS[o.item].coins;
      save();
    }
  }

  return http.createServer(async (req, res) => {
    const send = (code, body) => { res.writeHead(code, { "Content-Type": "application/json", ...(origin ? { "Access-Control-Allow-Origin": origin, "Access-Control-Allow-Headers": "content-type", Vary: "Origin" } : {}) }); res.end(JSON.stringify(body)); };
    try {
      if (req.method === "OPTIONS") return send(200, {});
      if (req.method !== "POST") return send(404, { error: "not found" });
      if (req.url === "/webhook") {
        const got = Buffer.from(String(req.headers["x-telegram-bot-api-secret-token"] || "")), want = Buffer.from(webhookSecret);
        if (got.length !== want.length || !crypto.timingSafeEqual(got, want)) return send(403, { error: "forbidden" });
        await update(await read(req));
        return send(200, {});
      }
      // the game's requests: { init_data, ... }. The player's id comes from the checked data, never from another field.
      const b = await read(req), who = checkInitData(b.init_data, token);
      if (!who.ok || !who.user || !who.user.id) return send(401, { error: who.ok ? "no player" : who.reason });
      const id = String(who.user.id);
      if (req.url === "/me") return send(200, { user_id: id, first_name: who.user.first_name || "", coins: (db.players[id] || { coins: 0 }).coins });
      if (req.url === "/buy") {
        const item = Object.hasOwn(ITEMS, b.item) ? ITEMS[b.item] : null;
        if (!item) return send(400, { error: "no such item" });
        const order = crypto.randomUUID();
        const url = await bot("createInvoiceLink", { title: item.title, description: item.description, payload: order, provider_token: "", currency: "XTR", prices: [{ label: item.title, amount: item.stars }] });
        db.orders[order] = { user_id: id, item: b.item, stars: item.stars, paid: false, charge_id: "" };
        save();
        return send(200, { order, invoice_url: url });
      }
      if (req.url === "/order") {
        const o = Object.hasOwn(db.orders, b.order) ? db.orders[b.order] : null;
        return o && o.user_id === id ? send(200, { paid: o.paid, coins: (db.players[id] || { coins: 0 }).coins }) : send(404, { error: "no such order" });
      }
      send(404, { error: "not found" });
    } catch (e) {
      log(String(e.message).replaceAll(token, "<token>"));
      if (!res.headersSent) send(500, { error: "failed" });
    }
  });
}

if (import.meta.url === pathToFileURL(process.argv[1] || "").href) {
  const port = Number(process.env.PORT || 8080);
  makeServer({ token: process.env.BOT_TOKEN, webhookSecret: process.env.WEBHOOK_SECRET, origin: process.env.ALLOW_ORIGIN || "" }).listen(port, () => console.log("listening on " + port));
}
