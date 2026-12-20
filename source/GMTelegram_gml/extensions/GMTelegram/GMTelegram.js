/*
 * GMTelegram 1.0.0 - Telegram Mini Apps for GameMaker HTML5 games.
 * The functions in scripts/GMTelegram_API (telegram_*) are for games; the ones at the end here (__telegram_*) are not.
 *
 * - Telegram's own script (telegram-web-app.js) comes from a <script> tag that the extension puts first in index.html.
 * - Answers and events wait in a queue and reach the game at the start of the next frame.
 * - When the player minimizes the Mini App, the runner's frame loop and audio stop until it is back.
 */
var GMTelegram_state = (function () {
  "use strict";
  var VERSION = "1.0.0", WAIT = 15000;
  var S = {
    inited: false, mock: false, app: null, lastError: "", eventCb: null, queue: [], errors: 0,
    autoPause: true, frozen: false, open: {}, qr: null,
    held: null, tickCb: null, hooked: false, media: [], resumeAsked: false, waking: 0, thawing: 0, thaws: 0, frames: 0
  };

  function bad(error, message, extra) { S.lastError = error + ": " + message; return Object.assign({ success: false, error: error, message: message }, extra || {}); }
  function good(extra) { return Object.assign({ success: true, error: "", message: "" }, extra || {}); }

  // ---- answers: every callback runs once --------------------------------------------------------------------------
  function post(cb, r) { if (cb) S.queue.push([cb, r]); }
  function event(r) { if (S.eventCb) S.queue.push([S.eventCb, r]); }
  function flush() {
    var q = S.queue; S.queue = [];
    for (var i = 0; i < q.length; i++) {
      try { q[i][0](undefined, undefined, JSON.stringify(q[i][1])); }
      catch (e) { S.errors++; console.error("GMTelegram: a callback failed: " + (e && e.stack || e)); }
    }
  }
  // One request. since: the Bot API version it needs. kind: only one request of a kind at a time ("" = any number).
  // run(finish) starts it; finish(result) answers it, the first answer counts. ms = 0: no time limit (the player decides).
  function ask(cb, since, kind, ms, extra, run) {
    var over = false, timer = 0;
    function end(r) { if (over) return; over = true; clearTimeout(timer); if (kind) S.open[kind] = false; post(cb, r); }
    if (!S.app) { over = true; post(cb, bad("NOT_AVAILABLE", S.inited ? "the game isn't running in Telegram" : "call telegram_init first", extra)); return 0; }
    if (!S.app.isVersionAtLeast(since)) { over = true; post(cb, bad("NOT_SUPPORTED", "needs Telegram with Bot API " + since + ", this one has " + S.app.version, extra)); return 0; }
    if (kind && S.open[kind]) { over = true; post(cb, bad("BUSY", "another request of this kind is open", extra)); return 0; }
    if (kind) S.open[kind] = true;
    if (ms) timer = setTimeout(function () { end(bad("TIMEOUT", "no answer after " + ms / 1000 + " s", extra)); }, ms);
    try { run(end); } catch (e) { end(bad(/Invalid$/.test(e.message) ? "INVALID_PARAMS" : "FAILED", String(e.message || e), extra)); return 0; }
    return 1;
  }
  function tell(since, run) {          // a request without an answer
    if (!S.app) { S.lastError = "NOT_AVAILABLE"; return 0; }
    if (!S.app.isVersionAtLeast(since)) { S.lastError = "NOT_SUPPORTED: needs Bot API " + since; return 0; }
    try { run(S.app); } catch (e) { S.lastError = String(e.message || e); return 0; }
    return 1;
  }

  // ---- the frame loop ---------------------------------------------------------------------------------------------
  // The runner keeps requestAnimationFrame under a short name that changes with every build. Every window property that
  // holds it gets this function, so the loop can be held.
  function hook() {
    if (S.hooked) return;
    S.hooked = true;
    var native = window.requestAnimationFrame, keys = [], prev = null;
    for (var k in window) {
      if (k === "requestAnimationFrame") continue;
      var v; try { v = window[k]; } catch (e) { continue; }
      if (typeof v === "function" && (v === native || v.gm_loop)) { keys.push(k); prev = v; }
    }
    function tick(t) {
      S.frames++;
      guard();
      flush();
      if (S.frozen) { S.held = S.tickCb; return; }
      var cb = S.tickCb; if (cb) cb(t);
    }
    if (!prev) {
      console.warn("GMTelegram: the frame loop was not found; stop the game yourself on the \"deactivated\" event");
      (function own() { flush(); native.call(window, own); })();
      return;
    }
    function loop(cb) { S.tickCb = cb; return prev.call(window, tick); }
    loop.gm_loop = true;
    keys.forEach(function (k) { window[k] = loop; });
    S.go = function () { if (S.held) { var cb = S.held; S.held = null; loop(cb); } };
    var play = HTMLMediaElement.prototype.play;
    HTMLMediaElement.prototype.play = function () { if (S.media.indexOf(this) < 0) S.media.push(this); return play.apply(this, arguments); };
  }
  function context() { try { return typeof g_WebAudioContext !== "undefined" ? g_WebAudioContext : null; } catch (e) { return null; } }
  // Waking up takes a moment, and the state says "suspended" until then: S.waking counts the calls that aren't done yet.
  function wake(c) {
    S.waking++;
    var p = c.gm_resume.call(c), done = function () { S.waking--; };
    if (p && p.then) p.then(done, done); else done();
    return p;
  }
  function guard() {                   // the runner also wakes its audio at the first touch: not during a pause
    var c = context();
    if (c && !c.gm_resume) {
      c.gm_resume = c.resume;
      c.resume = function () { if (S.frozen) { S.resumeAsked = true; return Promise.resolve(); } return wake(c); };
    }
    return c;
  }
  // The runner drops sounds that start before its audio is awake, so the game waits for it: some milliseconds, 300 at most.
  function thaw() {
    if (!S.frozen) return;
    var n = S.thawing = ++S.thaws;
    function go() { if (S.thawing !== n) return; S.thawing = 0; S.frozen = false; if (S.go) S.go(); }
    silence(false);
    var c = context();
    if (!S.waking || !c || c.state === "closed") return go();
    c.gm_resume.call(c).then(go, go);
    setTimeout(go, 300);
  }
  function silence(on) {
    var c = guard();
    if (on) {
      if (S.frozen && !S.thawing) return;            // already silent
      S.thawing = 0;
      S.resumeAsked = !!c && (c.state === "running" || S.waking > 0);
      if (c) c.suspend();
      S.media = S.media.filter(function (m) { if (m.paused) return false; m.pause(); return true; });
    } else {
      if (c && S.resumeAsked) wake(c);
      var m = S.media; S.media = [];
      m.forEach(function (x) { try { var p = x.play(); if (p && p.catch) p.catch(function () { }); } catch (e) { } });
    }
  }
  function onSleep() { event({ type: "deactivated" }); flush(); if (S.autoPause) { silence(true); S.frozen = true; } }
  function onWake() { event({ type: "activated" }); thaw(); }

  // ---- pretend mode -----------------------------------------------------------------------------------------------
  // Plays the Telegram app behind Telegram's real script (which looks for window.TelegramWebviewProxy).
  function makeMock() {
    var fail = {}, A = { invoice: "paid", popup: "", write: "allowed", home: "missed", qr: "pretend QR text" }, timers = {}, dark = true;
    var M = {}, ui = {};
    function send(t, d, ms) { setTimeout(function () { window.Telegram.WebView.receiveEvent(t, d); }, ms || 50); }
    function load(k) { try { return JSON.parse(localStorage.getItem("telegram_mock_" + k) || "{}"); } catch (e) { return {}; } }
    function keep(k, v) { localStorage.setItem("telegram_mock_" + k, JSON.stringify(v)); }
    function note(s) { console.log("[telegram mock] " + s); if (ui.line) ui.line.textContent = s; }
    function sensor(n, d, f) {
      clearInterval(timers[n]);
      if (fail.motion) return send(n + "_failed", { error: "UNSUPPORTED" });
      var i = 0; send(n + "_started");
      timers[n] = setInterval(function () { i++; send(n + "_changed", f(Math.sin(i / 20)), 1); }, Math.max(20, d.refresh_rate || 1000));
    }
    function stop(n) { clearInterval(timers[n]); send(n + "_stopped"); }
    function bottom(which) { return function (d) { ui[which] && show(ui[which], d.is_visible, d.text, d); }; }
    function show(b, on, text, d) { b.style.display = on ? "" : "none"; if (text) b.textContent = text; if (d && d.color) { b.style.background = d.color; b.style.color = d.text_color; } }
    function store(where) {
      return {
        save: function (d) { if (fail.storage) return send(where + "_storage_failed", { req_id: d.req_id, error: "UNKNOWN_ERROR" }); var s = load(where); if (d.value === null) delete s[d.key]; else s[d.key] = d.value; keep(where, s); send(where + "_storage_key_saved", { req_id: d.req_id }); },
        get: function (d) { if (fail.storage) return send(where + "_storage_failed", { req_id: d.req_id, error: "UNKNOWN_ERROR" }); var v = load(where)[d.key]; send(where + "_storage_key_received", { req_id: d.req_id, value: v === undefined ? null : v }); }
      };
    }
    var dev = store("device"), sec = store("secure");
    function theme() {
      return dark ? { bg_color: "#17212b", text_color: "#f5f5f5", button_color: "#5288c1", button_text_color: "#ffffff", hint_color: "#708499", link_color: "#6ab3f3", secondary_bg_color: "#232e3c" }
        : { bg_color: "#ffffff", text_color: "#222222", button_color: "#40a7e3", button_text_color: "#ffffff", hint_color: "#999999", link_color: "#2481cc", secondary_bg_color: "#f1f1f1" };
    }
    var H = {
      web_app_request_theme: function () { send("theme_changed", { theme_params: theme() }); },
      web_app_request_viewport: function () { send("viewport_changed", { height: innerHeight, width: innerWidth, is_state_stable: true, is_expanded: true }); },
      web_app_request_safe_area: function () { send("safe_area_changed", { top: 20, bottom: 10, left: 0, right: 0 }); },
      web_app_request_content_safe_area: function () { send("content_safe_area_changed", { top: 30, bottom: 0, left: 0, right: 0 }); },
      web_app_request_fullscreen: function () { fail.fullscreen ? send("fullscreen_failed", { error: "UNSUPPORTED" }) : send("fullscreen_changed", { is_fullscreen: true }); },
      web_app_exit_fullscreen: function () { send("fullscreen_changed", { is_fullscreen: false }); },
      web_app_setup_back_button: bottom("back"), web_app_setup_main_button: bottom("main"), web_app_setup_secondary_button: bottom("second"), web_app_setup_settings_button: bottom("settings"),
      web_app_add_to_home_screen: function () { A.home = "added"; send("home_screen_added"); },
      web_app_check_home_screen: function () { send("home_screen_checked", { status: A.home }); },
      web_app_open_invoice: function (d) { send("invoice_closed", { slug: d.slug, status: A.invoice }, 300); },
      web_app_open_popup: function (d) { send("popup_closed", A.popup === null ? {} : { button_id: A.popup || d.buttons[0].id }, 150); },
      web_app_open_scan_qr_popup: function () { A.qr === null ? send("scan_qr_popup_closed", {}, 150) : send("qr_text_received", { data: A.qr }, 150); },
      web_app_request_write_access: function () { send("write_access_requested", { status: A.write }); },
      web_app_send_prepared_message: function () { fail.share ? send("prepared_message_failed", { error: "USER_DECLINED" }) : send("prepared_message_sent"); },
      web_app_start_accelerometer: function (d) { sensor("accelerometer", d, function (w) { return { x: w * 3, y: 1.5, z: -9.6 }; }); },
      web_app_start_gyroscope: function (d) { sensor("gyroscope", d, function (w) { return { x: w, y: 0.2, z: 0.3 }; }); },
      web_app_start_device_orientation: function (d) { sensor("device_orientation", d, function (w) { return { absolute: false, alpha: w, beta: 0.6, gamma: 0.7 }; }); },
      web_app_stop_accelerometer: function () { stop("accelerometer"); }, web_app_stop_gyroscope: function () { stop("gyroscope"); }, web_app_stop_device_orientation: function () { stop("device_orientation"); },
      web_app_device_storage_save_key: dev.save, web_app_device_storage_get_key: dev.get,
      web_app_secure_storage_save_key: sec.save, web_app_secure_storage_get_key: sec.get,
      web_app_invoke_custom_method: function (d) {
        var s = load("cloud"), p = d.params, r = true, e = "";
        if (fail.storage) e = "pretend failure";
        else if (d.method === "saveStorageValue") { s[p.key] = p.value; keep("cloud", s); }
        else if (d.method === "getStorageValues") { r = {}; p.keys.forEach(function (k) { r[k] = s[k] === undefined ? "" : s[k]; }); }
        else if (d.method === "deleteStorageValues") { p.keys.forEach(function (k) { delete s[k]; }); keep("cloud", s); }
        else if (d.method === "getStorageKeys") r = Object.keys(s);
        else e = "UNKNOWN_METHOD";
        send("custom_method_invoked", e ? { req_id: d.req_id, error: e } : { req_id: d.req_id, result: r }, 80);
      }
    };
    M.host = function (cmd, v) {
      var awake = { back: "back_button_pressed", main: "main_button_pressed", second: "secondary_button_pressed", settings: "settings_button_pressed" };
      if (awake[cmd]) send(awake[cmd]);
      else if (cmd === "deactivate") { send("visibility_changed", { is_visible: false }, 1); if (v > 0) send("visibility_changed", { is_visible: true }, v); }
      else if (cmd === "activate") send("visibility_changed", { is_visible: true }, 1);
      else if (cmd === "theme") { dark = !dark; H.web_app_request_theme(); }
      else if (cmd in A) A[cmd] = v === "none" ? null : String(v);
      else if (cmd === "fail") fail[v] = true;
      else if (cmd === "work") delete fail[v];
      else if (cmd === "clear") ["cloud", "device", "secure"].forEach(function (k) { localStorage.removeItem("telegram_mock_" + k); });
      else return false;
      return true;
    };
    if (!/telegram_mock_panel=0/.test(location.search)) {
      var d = document.createElement("div");
      d.style.cssText = "position:fixed;left:0;right:0;bottom:0;z-index:9999;display:flex;flex-wrap:wrap;gap:6px;align-items:center;padding:4px 6px;background:rgba(0,0,0,.75);color:#fff;font:12px sans-serif";
      var add = function (name, text, f, on) {
        var b = ui[name] = document.createElement("button"); b.textContent = text; b.style.cssText = "font:12px sans-serif;padding:4px 8px" + (on ? "" : ";display:none");
        ["pointerdown", "mousedown", "touchstart"].forEach(function (n) { b.addEventListener(n, function (ev) { ev.stopPropagation(); }); });
        b.onclick = f; d.appendChild(b);
      };
      add("back", "\u2190 Back", function () { M.host("back"); }); add("settings", "Settings", function () { M.host("settings"); });
      add("second", "", function () { M.host("second"); }); add("main", "", function () { M.host("main"); });
      add("theme", "Theme", function () { M.host("theme"); }, true); add("away", "Minimize 2 s", function () { M.host("deactivate", 2000); }, true);
      ui.line = document.createElement("span"); ui.line.style.cssText = "overflow:hidden;white-space:nowrap;text-overflow:ellipsis;flex:1"; d.appendChild(ui.line);
      document.body.appendChild(d);
    }
    window.TelegramWebviewProxy = { postEvent: function (t, d) { note(t.replace("web_app_", "").replace(/_/g, " ") + " " + (d === '""' ? "" : d)); if (H[t]) H[t](JSON.parse(d || "null") || {}); } };
    ["web_app_request_theme", "web_app_request_viewport", "web_app_request_safe_area", "web_app_request_content_safe_area"].forEach(function (t) { H[t](); });
    return M;
  }

  // ---- calls from GML ---------------------------------------------------------------------------------------------
  var A = {};
  A.init = function (cb) {
    S.eventCb = cb || null;
    if (S.inited) return S.app ? 1 : 0;
    S.inited = true;
    hook();
    var W = window.Telegram && window.Telegram.WebApp;
    if (W && /[?&]telegram_mock=1/.test(location.search)) { S.mock = true; S.mockObj = makeMock(); }
    if (!W || (W.platform === "unknown" && !W.initData)) { S.lastError = W ? "NOT_AVAILABLE: the page wasn't opened by Telegram" : "NOT_AVAILABLE: Telegram's script isn't in the page"; return 0; }
    S.app = W;
    function on(name, f) { W.onEvent(name, f); }
    on("deactivated", onSleep); on("activated", onWake);
    on("themeChanged", function () { event({ type: "theme" }); });
    on("viewportChanged", function (e) { event({ type: "viewport", stable: !!(e && e.isStateStable) }); });
    on("safeAreaChanged", function () { event({ type: "safe_area" }); });
    on("contentSafeAreaChanged", function () { event({ type: "safe_area" }); });
    on("fullscreenChanged", function () { event({ type: "fullscreen", enabled: !!W.isFullscreen }); });
    on("homeScreenAdded", function () { event({ type: "home_screen_added" }); });
    on("backButtonClicked", function () { event({ type: "back_button" }); });
    on("settingsButtonClicked", function () { event({ type: "settings_button" }); });
    on("mainButtonClicked", function () { event({ type: "main_button" }); });
    on("secondaryButtonClicked", function () { event({ type: "secondary_button" }); });
    on("scanQrPopupClosed", function () { if (S.qr) S.qr(bad("CANCELLED", "the player closed the scanner", { text: "" })); });
    return 1;
  };
  A.info = function (what) {
    var W = S.app;
    if (what === "state") return JSON.stringify({ available: !!W, mock: S.mock, version: W ? W.version : "", platform: W ? W.platform : "", active: W ? W.isActive !== false : true, fullscreen: !!(W && W.isFullscreen),
      expanded: !!(W && W.isExpanded), last_error: S.lastError, callback_errors: S.errors });
    if (what === "init_data") return W ? String(W.initData || "") : "";
    if (what === "player") {
      var d = W && W.initDataUnsafe || {}, u = d.user || {};
      return JSON.stringify({ user_id: u.id === undefined ? "" : String(u.id), first_name: u.first_name || "", last_name: u.last_name || "", username: u.username || "", language_code: u.language_code || "",
        is_premium: !!u.is_premium, photo_url: u.photo_url || "", start_param: d.start_param || "", chat_type: d.chat_type || "" });
    }
    if (what === "theme") return JSON.stringify(Object.assign({ scheme: W ? W.colorScheme : "dark" }, W ? W.themeParams : {}));
    if (what === "area") {             // how much of the canvas Telegram's and the phone's own parts cover, 0 to 1
      var s = W && W.safeAreaInset || {}, c = W && W.contentSafeAreaInset || {}, r = document.getElementById("canvas").getBoundingClientRect(), n = function (v) { return Number(v) || 0; };
      var cut = function (v, size) { return size > 0 ? Math.max(0, Math.min(1, v / size)) : 0; };
      return JSON.stringify({ top: cut(n(s.top) + n(c.top) - r.top, r.height), bottom: cut(n(s.bottom) + n(c.bottom) - (innerHeight - r.bottom), r.height),
        left: cut(n(s.left) + n(c.left) - r.left, r.width), right: cut(n(s.right) + n(c.right) - (innerWidth - r.right), r.width) });
    }
    return "";
  };
  A.at_least = function (v) { return S.app && S.app.isVersionAtLeast(String(v)) ? 1 : 0; };
  A.auto_pause = function (on) { S.autoPause = !!on; return 1; };
  A.ready = function () { return tell("6.0", function (W) { W.ready(); }); };
  A.expand = function () { return tell("6.0", function (W) { W.expand(); }); };
  A.close = function () { return tell("6.0", function (W) { W.close(); }); };
  A.colors = function (what, color) {
    if (what === "header") return tell("6.1", function (W) { W.setHeaderColor(color); });
    if (what === "background") return tell("6.1", function (W) { W.setBackgroundColor(color); });
    return tell("7.10", function (W) { W.setBottomBarColor(color); });
  };
  A.toggle = function (what, on) {
    if (what === "closing") return tell("6.2", function (W) { on ? W.enableClosingConfirmation() : W.disableClosingConfirmation(); });
    if (what === "swipes") return tell("7.7", function (W) { on ? W.enableVerticalSwipes() : W.disableVerticalSwipes(); });
    if (what === "orientation") return tell("8.0", function (W) { on ? W.lockOrientation() : W.unlockOrientation(); });
    if (what === "back") return tell("6.1", function (W) { on ? W.BackButton.show() : W.BackButton.hide(); });
    if (what === "settings") return tell("7.0", function (W) { on ? W.SettingsButton.show() : W.SettingsButton.hide(); });
    return 0;
  };
  A.fullscreen = function (on, cb) {
    return ask(cb, "8.0", "fullscreen", WAIT, null, function (end) {
      var W = S.app;
      if (!!W.isFullscreen === !!on) return end(good());
      function changed() { leave(); end(good()); }
      function failed(e) { leave(); end(bad("FAILED", String(e && e.error || "UNSUPPORTED"))); }
      function leave() { W.offEvent("fullscreenChanged", changed); W.offEvent("fullscreenFailed", failed); }
      W.onEvent("fullscreenChanged", changed); W.onEvent("fullscreenFailed", failed);
      on ? W.requestFullscreen() : W.exitFullscreen();
    });
  };
  A.button = function (which, json) {
    return tell(which === "second" ? "7.10" : "6.0", function (W) {
      var p = JSON.parse(json), b = which === "second" ? W.SecondaryButton : W.MainButton, o = {};
      ["text", "color", "text_color", "has_shine_effect", "position", "is_active", "is_visible"].forEach(function (k) { if (p[k] !== undefined) o[k] = p[k]; });
      b.setParams(o);
      if (p.is_loading === true) b.showProgress(p.is_active !== false); else if (p.is_loading === false) b.hideProgress();
    });
  };
  A.haptic = function (kind, style) {
    return tell("6.1", function (W) { var h = W.HapticFeedback; kind === "impact" ? h.impactOccurred(style) : kind === "notification" ? h.notificationOccurred(style) : h.selectionChanged(); });
  };
  A.storage = function (op, where, key, value, cb) {
    var since = where === "cloud" ? "6.9" : "9.0", extra = op === "get" ? { value: "", found: false } : op === "many" || op === "keys" ? { keys: [], values: [] } : null;
    return ask(cb, since, "", WAIT, extra, function (end) {
      var W = S.app, store = where === "cloud" ? W.CloudStorage : where === "secure" ? W.SecureStorage : W.DeviceStorage;
      function done(f) { return function (err, v) { end(err ? bad(/INVALID|TOO_LONG/.test(err) ? "INVALID_PARAMS" : "FAILED", String(err.message || err), extra) : good(f ? f(v) : null)); }; }
      var names = op === "keys" ? [] : op === "many" ? JSON.parse(key) : [key];
      if (where === "cloud" && !names.every(function (k) { return /^[A-Za-z0-9_-]{1,128}$/.test(k); })) return end(bad("INVALID_PARAMS", "a key has 1 to 128 of A-Z a-z 0-9 _ -", extra));
      if (!names.every(String)) return end(bad("INVALID_PARAMS", "no key", extra));
      if (op === "set") {
        if (String(value).length > 4096 && where === "cloud") return end(bad("INVALID_PARAMS", "a value has at most 4096 characters"));
        store.setItem(key, String(value), done());
      } else if (op === "remove") store.removeItem(key, done());
      else if (op === "get") {
        store.getItem(key, done(function (v) { var has = v !== null && v !== undefined && !(where === "cloud" && v === ""); return { value: has ? String(v) : "", found: has }; }));
      }
      else if (op === "many") { var ks = names; if (!ks.length) return end(good({ keys: [], values: [] })); store.getItems(ks, done(function (v) { return { keys: ks, values: ks.map(function (k) { return String(v && v[k] || ""); }) }; })); }
      else store.getKeys(done(function (v) { return { keys: v || [], values: [] }; }));
    });
  };
  A.popup = function (json, cb) {
    return ask(cb, "6.2", "popup", 0, { button: "" }, function (end) { S.app.showPopup(JSON.parse(json), function (id) { end(good({ button: id === null || id === undefined ? "" : String(id) })); }); });
  };
  A.scan = function (words, cb) {
    return ask(cb, "6.4", "qr", 0, { text: "" }, function (end) {
      S.qr = function (r) { S.qr = null; end(r); };
      S.app.showScanQrPopup(words ? { text: words } : {}, function (t) { if (S.qr) S.qr(good({ text: String(t) })); return true; });
    });
  };
  A.invoice = function (url, cb) {
    return ask(cb, "6.1", "invoice", 0, { status: "failed" }, function (end) {
      S.app.openInvoice(url, function (status) { end(status === "paid" || status === "pending" ? good({ status: status }) : bad(status === "cancelled" ? "CANCELLED" : "FAILED", "the invoice was " + status, { status: String(status) })); });
    });
  };
  A.share = function (id, cb) {
    return ask(cb, "8.0", "share", 0, null, function (end) { S.app.shareMessage(id, function (sent) { end(sent ? good() : bad("CANCELLED", "the message wasn't sent")); }); });
  };
  A.story = function (url, json) { return tell("7.8", function (W) { W.shareToStory(url, JSON.parse(json)); }); };
  A.link = function (kind, url, extra) {
    if (kind === "telegram") return tell("6.1", function (W) { W.openTelegramLink(url); });
    if (kind === "web") return tell("6.1", function (W) { W.openLink(url, { try_instant_view: !!extra }); });
    if (kind === "inline") return tell("6.7", function (W) { W.switchInlineQuery(url, JSON.parse(extra)); });
    return tell("6.0", function (W) { W.sendData(url); });
  };
  A.home = function (add, cb) {
    if (add) return tell("8.0", function (W) { W.addToHomeScreen(); });
    return ask(cb, "8.0", "", WAIT, { status: "unknown" }, function (end) { S.app.checkHomeScreenStatus(function (s) { end(good({ status: String(s) })); }); });
  };
  A.write_access = function (cb) {
    return ask(cb, "6.9", "write", 0, { granted: false }, function (end) { S.app.requestWriteAccess(function (ok) { end(good({ granted: !!ok })); }); });
  };
  function sensorOf(kind) { return kind === "gyroscope" ? S.app.Gyroscope : kind === "orientation" ? S.app.DeviceOrientation : S.app.Accelerometer; }
  A.motion_start = function (kind, ms, cb) {
    return ask(cb, "8.0", "", WAIT, null, function (end) {
      var o = { refresh_rate: Math.max(20, Math.min(1000, Number(ms) || 100)) };
      sensorOf(kind).start(o, function (ok) { end(ok ? good() : bad("FAILED", "this device has no such sensor, or it is off")); });
    });
  };
  A.motion_stop = function (kind) { return tell("8.0", function () { var s = sensorOf(kind); if (s.isStarted) s.stop(); }); };
  A.motion = function (kind) {
    if (!S.app || !S.app.isVersionAtLeast("8.0")) return "";
    var s = sensorOf(kind); if (!s.isStarted) return "";
    return (kind === "orientation" ? [s.alpha, s.beta, s.gamma] : [s.x, s.y, s.z]).map(function (v) { return (Number(v) || 0).toFixed(6); }).join(",");
  };
  A.call = function (name, json, wants, cb) {   // the parts of Telegram's script without a function here
    return ask(cb, "6.0", "", 0, { result: "" }, function (end) {
      var path = String(name).split("."), o = S.app;
      for (var i = 0; i < path.length - 1; i++) o = o && o[path[i]];
      var f = o && o[path[path.length - 1]];
      if (typeof f !== "function") return end(bad("NOT_SUPPORTED", "Telegram's script has no " + name, { result: "" }));
      var args = JSON.parse(json);
      if (!wants) { var r = f.apply(o, args); return end(good({ result: r === undefined || r === o ? "" : JSON.stringify(r) })); }
      args.push(function () { end(good({ result: JSON.stringify(Array.prototype.slice.call(arguments)) })); });
      f.apply(o, args);
    });
  };
  A.mock = function (cmd, v) { return S.mockObj && S.mockObj.host(cmd, v) ? 1 : 0; };
  return A;
})();

function __telegram_init(cb) { return GMTelegram_state.init(cb); }
function __telegram_info(what) { return GMTelegram_state.info(what); }
function __telegram_at_least(version) { return GMTelegram_state.at_least(version); }
function __telegram_auto_pause(on) { return GMTelegram_state.auto_pause(on); }
function __telegram_ready() { return GMTelegram_state.ready(); }
function __telegram_expand() { return GMTelegram_state.expand(); }
function __telegram_close() { return GMTelegram_state.close(); }
function __telegram_colors(what, color) { return GMTelegram_state.colors(what, color); }
function __telegram_toggle(what, on) { return GMTelegram_state.toggle(what, on); }
function __telegram_fullscreen(on, cb) { return GMTelegram_state.fullscreen(on, cb); }
function __telegram_button(which, json) { return GMTelegram_state.button(which, json); }
function __telegram_haptic(kind, style) { return GMTelegram_state.haptic(kind, style); }
function __telegram_storage(op, where, key, value, cb) { return GMTelegram_state.storage(op, where, key, value, cb); }
function __telegram_popup(json, cb) { return GMTelegram_state.popup(json, cb); }
function __telegram_scan(words, cb) { return GMTelegram_state.scan(words, cb); }
function __telegram_invoice(url, cb) { return GMTelegram_state.invoice(url, cb); }
function __telegram_share(id, cb) { return GMTelegram_state.share(id, cb); }
function __telegram_story(url, json) { return GMTelegram_state.story(url, json); }
function __telegram_link(kind, url, extra) { return GMTelegram_state.link(kind, url, extra); }
function __telegram_home(add, cb) { return GMTelegram_state.home(add, cb); }
function __telegram_write_access(cb) { return GMTelegram_state.write_access(cb); }
function __telegram_motion_start(kind, ms, cb) { return GMTelegram_state.motion_start(kind, ms, cb); }
function __telegram_motion_stop(kind) { return GMTelegram_state.motion_stop(kind); }
function __telegram_motion(kind) { return GMTelegram_state.motion(kind); }
function __telegram_call(name, json, wants, cb) { return GMTelegram_state.call(name, json, wants, cb); }
function __telegram_mock(cmd, value) { return GMTelegram_state.mock(cmd, value); }
