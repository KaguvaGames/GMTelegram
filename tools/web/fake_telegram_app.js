// A pretend Telegram app behind Telegram's real telegram-web-app.js (it looks for window.TelegramWebviewProxy).
// Logs every message as "[tg] name data" and answers like an app would. Options in the page's address: tg_status=paid|cancelled..., tg_no=<method,...>.
(function () {
  var q = new URLSearchParams(location.search), no = (q.get("tg_no") || "").split(",");
  var L = function (s) { console.log("[tg] " + s); };
  var send = function (t, d, ms) { setTimeout(function () { window.Telegram.WebView.receiveEvent(t, d); }, ms || 50); };
  var load = function (k) { try { return JSON.parse(sessionStorage.getItem(k) || "{}"); } catch (e) { return {}; } }, save = function (k, v) { sessionStorage.setItem(k, JSON.stringify(v)); };
  var timers = {};
  var sensor = function (n, d, f) { clearInterval(timers[n]); if (no.indexOf(n) >= 0) return send(n + "_failed", { error: "UNSUPPORTED" }); send(n + "_started"); var i = 0; timers[n] = setInterval(function () { send(n + "_changed", f(++i), 1); }, Math.max(20, d.refresh_rate || 1000)); };
  var H = {
    web_app_request_theme: function () { send("theme_changed", { theme_params: H.theme }); },
    web_app_request_viewport: function () { send("viewport_changed", { height: innerHeight, width: innerWidth, is_state_stable: true, is_expanded: true }); },
    web_app_request_safe_area: function () { send("safe_area_changed", { top: 44, bottom: 34, left: 0, right: 0 }); },
    web_app_request_content_safe_area: function () { send("content_safe_area_changed", { top: 46, bottom: 0, left: 0, right: 0 }); },
    web_app_request_fullscreen: function () { no.indexOf("fullscreen") >= 0 ? send("fullscreen_failed", { error: "UNSUPPORTED" }) : send("fullscreen_changed", { is_fullscreen: true }); },
    web_app_exit_fullscreen: function () { send("fullscreen_changed", { is_fullscreen: false }); },
    web_app_add_to_home_screen: function () { send("home_screen_added"); },
    web_app_check_home_screen: function () { send("home_screen_checked", { status: q.get("tg_home") || "missed" }); },
    web_app_open_invoice: function (d) { send("invoice_closed", { slug: d.slug, status: q.get("tg_status") || "paid" }, 150); },
    web_app_open_popup: function (d) { send("popup_closed", { button_id: q.get("tg_button") === "none" ? null : d.buttons[0].id }); },
    web_app_request_write_access: function () { send("write_access_requested", { status: q.get("tg_write") || "allowed" }); },
    web_app_send_prepared_message: function () { no.indexOf("share") >= 0 ? send("prepared_message_failed", { error: "USER_DECLINED" }) : send("prepared_message_sent"); },
    web_app_read_text_from_clipboard: function (d) { send("clipboard_text_received", { req_id: d.req_id, data: "from clipboard" }); },
    web_app_open_scan_qr_popup: function () { send("qr_text_received", { data: "QR-TEXT" }, 150); },
    web_app_start_accelerometer: function (d) { sensor("accelerometer", d, function (i) { return { x: 1.5, y: 2.5, z: 9 + i / 100 }; }); },
    web_app_stop_accelerometer: function () { clearInterval(timers.accelerometer); send("accelerometer_stopped"); },
    web_app_start_gyroscope: function (d) { sensor("gyroscope", d, function () { return { x: -1.5e-8, y: -0.2, z: 0.3 }; }); },
    web_app_stop_gyroscope: function () { clearInterval(timers.gyroscope); send("gyroscope_stopped"); },
    web_app_start_device_orientation: function (d) { sensor("device_orientation", d, function () { return { absolute: false, alpha: 0.5, beta: 0.6, gamma: 0.7 }; }); },
    web_app_stop_device_orientation: function () { clearInterval(timers.device_orientation); send("device_orientation_stopped"); },
    web_app_device_storage_save_key: function (d) { var s = load("__dev"); if (d.value === null) delete s[d.key]; else s[d.key] = d.value; save("__dev", s); send("device_storage_key_saved", { req_id: d.req_id }); },
    web_app_device_storage_get_key: function (d) { var v = load("__dev")[d.key]; send("device_storage_key_received", { req_id: d.req_id, value: v === undefined ? null : v }); },
    web_app_device_storage_clear: function (d) { save("__dev", {}); send("device_storage_cleared", { req_id: d.req_id }); },
    web_app_invoke_custom_method: function (d) {
      var s = load("__cloud"), p = d.params, r = null, e = null;
      if (no.indexOf("cloud") >= 0) e = "SERVER_ERROR";
      else if (d.method === "saveStorageValue") { if (String(p.value).length > 4096) e = "VALUE_TOO_LONG"; else { s[p.key] = p.value; save("__cloud", s); r = true; } }
      else if (d.method === "getStorageValues") { r = {}; p.keys.forEach(function (k) { r[k] = s[k] === undefined ? "" : s[k]; }); }
      else if (d.method === "deleteStorageValues") { p.keys.forEach(function (k) { delete s[k]; }); save("__cloud", s); r = true; }
      else if (d.method === "getStorageKeys") r = Object.keys(s);
      else e = "UNKNOWN_METHOD";
      send("custom_method_invoked", e ? { req_id: d.req_id, error: e } : { req_id: d.req_id, result: r }, 80);
    }
  };
  // the same three for the encrypted storage, and a remembered home screen
  ["save_key", "get_key", "clear"].forEach(function (n) { H["web_app_secure_storage_" + n] = function (d) {
    var s = load("__sec"); if (n === "save_key") { if (d.value === null) delete s[d.key]; else s[d.key] = d.value; save("__sec", s); send("secure_storage_key_saved", { req_id: d.req_id }); }
    else if (n === "get_key") send("secure_storage_key_received", { req_id: d.req_id, value: s[d.key] === undefined ? null : s[d.key] }); else { save("__sec", {}); send("secure_storage_cleared", { req_id: d.req_id }); } }; });
  H.theme = { bg_color: "#17212b", text_color: "#f5f5f5", button_color: "#5288c1", button_text_color: "#ffffff", hint_color: "#708499", secondary_bg_color: "#232e3c", link_color: "#6ab3f3" };
  window.TelegramWebviewProxy = { postEvent: function (t, d) { L(t + " " + d); var f = H[t]; if (/tgWebAppVersion=6/.test(location.hash) && /safe_area/.test(t)) return; if (f) f(JSON.parse(d || "null") || {}); } };
  window.__tg = { send: function (t, d) { console.log("[tg-host] " + t + " " + JSON.stringify(d === undefined ? null : d)); window.Telegram.WebView.receiveEvent(t, d); }, theme: H.theme };
})();
