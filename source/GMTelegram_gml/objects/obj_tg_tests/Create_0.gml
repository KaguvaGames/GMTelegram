// ?autotest=1, with ?telegram_mock=1 (pretend mode), a pretend app from tools/web, an old Telegram (6.0), or nothing.
frames = 0;
events = [];
last = {};
tune = ui_make_tune();
voice = -1;
at_sleep = undefined;
woke = undefined;
emoji = "Ana 😀 漢字 \" \\ ñ";

inside = telegram_init(function(_event) {
    array_push(events, _event.type);
    last = _event;
    if (_event.type == "deactivated") at_sleep = { time: get_timer(), frames: frames, position: voice < 0 ? 0 : audio_sound_get_track_position(voice) };
    if (_event.type == "activated" && at_sleep != undefined) woke = { gap: (get_timer() - at_sleep.time) / 1000, frames: frames - at_sleep.frames, position: voice < 0 ? 0 : audio_sound_get_track_position(voice) - at_sleep.position };
});
mock = telegram_is_mock();
old = inside && !telegram_version_at_least("6.1");
player = telegram_get_player();
show_debug_message("TEST inside " + string(inside) + " mock " + string(mock) + " version " + telegram_get_version() + " platform " + telegram_get_platform());
heard = function(_type) { return array_contains(events, _type); };
/// the outside world: in pretend mode a command, else tools/web/run.mjs does it when it reads the line
world = function(_command, _value = 0) { if (mock) telegram_mock_command(_command, _value); else show_debug_message("TEST please " + _command); };

var _steps = [function() {
    test_equal(__telegram_escape("a b&c=ñ/漢"), "a%20b%26c%3D%C3%B1%2F%E6%BC%A2", "escape");
    test_equal(__telegram_escape("😀"), "%F0%9F%98%80", "escape an emoji");
    test_equal(__telegram_hex(#1A2B3C), "#1a2b3c", "colour to text");
    test_equal(__telegram_color("#1A2B3C", 0), #1A2B3C, "text to colour");
    test_equal(__telegram_color("#zz0000", 5), 5, "a broken colour");
    test_check(telegram_is_available() == inside, "is_available");
}];

if (!inside || old) {
    array_push(_steps, function() {
        want = inside ? "NOT_SUPPORTED" : "NOT_AVAILABLE";
        if (!inside) {
            test_check(!telegram_ready() && !telegram_expand() && !telegram_mock_command("theme"), "harmless outside");
            test_equal(telegram_get_init_data(), "", "no start data");
            test_equal(player.user_id, "", "no player");
            test_equal(telegram_get_version(), "", "no version");
        }
        test_check(telegram_is_active(), "active");
        test_check(!telegram_haptic_impact() && !telegram_haptic_selection() && !telegram_show_back_button(true) && !telegram_lock_orientation(true), "no effects");
        test_check(telegram_motion_get(TELEGRAM_GYROSCOPE) == undefined, "no motion");
        var _safe = telegram_get_safe_area();
        test_check(_safe.top == 0 && _safe.left == 0, "no safe area");
        test_check(telegram_get_theme().text != telegram_get_theme().bg, "a theme anyway");
        test_check(!telegram_storage_set(TELEGRAM_CLOUD, "a", "b", test_cb("set", function(_r) { test_equal(_r.error, want, "set"); })), "returns false");
        telegram_storage_get(TELEGRAM_DEVICE, "a", test_cb("get", function(_r) { test_check(_r.error == want && _r.value == "" && !_r.found, "get"); }));
        telegram_storage_remove(TELEGRAM_SECURE, "a", test_cb("remove", function(_r) { test_equal(_r.error, want, "remove"); }));
        telegram_cloud_get_many(["a"], test_cb("many", function(_r) { test_check(_r.error == want && array_length(_r.keys) == 0, "many"); }));
        telegram_cloud_get_keys(test_cb("keys", function(_r) { test_equal(_r.error, want, "keys"); }));
        telegram_show_popup("a", "b", [], test_cb("popup", function(_r) { test_check(_r.error == want && _r.button == "", "popup"); }));
        telegram_show_confirm("b", test_cb("confirm", function(_r) { test_equal(_r.error, want, "confirm"); }));
        telegram_open_invoice("https://t.me/$a", test_cb("invoice", function(_r) { test_check(_r.error == want && _r.status == "failed", "invoice"); }));
        telegram_share_message("a", test_cb("share", function(_r) { test_equal(_r.error, want, "share"); }));
        telegram_set_fullscreen(true, test_cb("fullscreen", function(_r) { test_equal(_r.error, want, "fullscreen"); }));
        telegram_check_home_screen(test_cb("home", function(_r) { test_equal(_r.error, want, "home"); }));
        telegram_request_write_access(test_cb("write", function(_r) { test_check(_r.error == want && !_r.granted, "write access"); }));
        telegram_scan_qr("", test_cb("qr", function(_r) { test_equal(_r.error, want, "qr"); }));
        telegram_motion_start(TELEGRAM_GYROSCOPE, 50, test_cb("motion", function(_r) { test_equal(_r.error, want, "motion"); }));
        telegram_storage_set(TELEGRAM_CLOUD, "a", "no callback");
    });
} else {
    array_push(_steps, function() {
        test_check(string_pos("hash=", telegram_get_init_data()) > 0, "start data");
        test_equal(player.start_param, "room42", "start parameter");
        if (player.user_id != "") {
            test_equal(player.user_id, "777000111", "player id");
            test_equal(player.first_name + " " + player.last_name, "Test Player", "player name");
        } else {
            show_debug_message("TEST without a player");
        }
        test_check(telegram_version_at_least("9.0") && !telegram_version_at_least("99.1"), "versions");
        test_check(telegram_ready() && telegram_expand(), "ready, expand");
        test_check(telegram_set_header_color("#123456") && telegram_set_background_color(c_black) && telegram_set_bottom_bar_color(#102030), "bar colours");
        test_check(!telegram_set_header_color("blue-ish"), "a wrong colour");
        test_check(telegram_set_closing_confirmation(true) && telegram_set_closing_confirmation(false) && telegram_set_vertical_swipes(false) && telegram_lock_orientation(true) && telegram_lock_orientation(false), "switches");
        test_check(telegram_haptic_impact() && telegram_haptic_notification(TELEGRAM_NOTIFY_ERROR) && telegram_haptic_selection(), "vibration");
        test_check(!telegram_haptic_impact("wild"), "a wrong vibration");
        test_hold(30);
    }, function() {
        var _t = telegram_get_theme(), _safe = telegram_get_safe_area();
        test_equal(_t.bg, #17212B, "theme");
        test_check(_t.is_dark, "dark");
        test_check(_safe.top > 10 && _safe.bottom > 0 && _safe.left == 0, "safe area " + string(_safe.top) + " " + string(_safe.bottom));
        test_check(telegram_show_back_button(true) && telegram_show_settings_button(true), "back and settings button");
        test_check(telegram_set_main_button({ text: "Play", is_visible: true, color: #FF0000, text_color: c_white, has_shine_effect: true }), "main button");
        test_check(telegram_set_main_button({ is_loading: true }) && telegram_set_main_button({ is_loading: false }), "loading");
        test_check(telegram_set_secondary_button({ text: "No", is_visible: true, position: "left" }), "second button");
        test_check(!telegram_set_main_button({ text: "" }), "a button without text");
        world("back"); world("main"); world("second"); world("settings");
        test_wait(function() { return heard("back_button") && heard("main_button") && heard("secondary_button") && heard("settings_button"); });
    }, function() {
        test_check(heard("back_button") && heard("main_button") && heard("secondary_button") && heard("settings_button"), "button events");
        telegram_set_main_button({ is_visible: false });
        telegram_set_secondary_button({ is_visible: false });
        telegram_show_back_button(false);
        telegram_show_settings_button(false);
        telegram_storage_set(TELEGRAM_CLOUD, "score", emoji, test_cb("cloud set", function(_r) { test_check(_r.success, "cloud set " + _r.message); }));
        telegram_storage_set(TELEGRAM_DEVICE, "level", "7", test_cb("device set", function(_r) { test_check(_r.success, "device set " + _r.message); }));
        telegram_storage_set(TELEGRAM_SECURE, "token", "abc", test_cb("secure set", function(_r) { test_check(_r.success, "secure set " + _r.message); }));
        telegram_storage_set(TELEGRAM_CLOUD, "bad key!", "x", test_cb("bad key", function(_r) { test_equal(_r.error, "INVALID_PARAMS", "a key with a space"); }));
        telegram_storage_set(TELEGRAM_CLOUD, "long", string_repeat("x", 4097), test_cb("too long", function(_r) { test_equal(_r.error, "INVALID_PARAMS", "a value that is too long"); }));
        telegram_storage_get(TELEGRAM_CLOUD, "", test_cb("no key", function(_r) { test_equal(_r.error, "INVALID_PARAMS", "no key"); }));
    }, function() {
        telegram_storage_get(TELEGRAM_CLOUD, "score", test_cb("cloud get", function(_r) { test_equal(_r.value, emoji, "cloud get"); test_check(_r.found, "found"); }));
        telegram_storage_get(TELEGRAM_DEVICE, "level", test_cb("device get", function(_r) { test_equal(_r.value, "7", "device get"); }));
        telegram_storage_get(TELEGRAM_SECURE, "token", test_cb("secure get", function(_r) { test_equal(_r.value, "abc", "secure get"); }));
        telegram_storage_get(TELEGRAM_CLOUD, "nothing", test_cb("missing", function(_r) { test_check(_r.success && !_r.found && _r.value == "", "a missing key"); }));
        telegram_storage_get(TELEGRAM_DEVICE, "nothing", test_cb("missing 2", function(_r) { test_check(_r.success && !_r.found, "a missing key on the device"); }));
        telegram_cloud_get_many(["score", "nothing"], test_cb("many", function(_r) { test_check(_r.success && _r.values[0] == emoji && _r.values[1] == "", "many keys"); }));
        telegram_cloud_get_many([], test_cb("no keys", function(_r) { test_check(_r.success, "no keys at all"); }));
        telegram_cloud_get_keys(test_cb("keys", function(_r) { test_check(array_contains(_r.keys, "score"), "all keys"); }));
    }, function() {
        telegram_storage_remove(TELEGRAM_CLOUD, "score", test_cb("cloud remove", function(_r) { test_check(_r.success, "cloud remove"); }));
        telegram_storage_remove(TELEGRAM_DEVICE, "level", test_cb("device remove", function(_r) { test_check(_r.success, "device remove"); }));
        telegram_storage_remove(TELEGRAM_SECURE, "token", test_cb("secure remove", function(_r) { test_check(_r.success, "secure remove " + _r.message); }));
    }, function() {
        telegram_storage_get(TELEGRAM_CLOUD, "score", test_cb("gone", function(_r) { test_check(_r.success && !_r.found, "removed"); }));
        telegram_storage_get(TELEGRAM_DEVICE, "level", test_cb("gone 2", function(_r) { test_check(_r.success && !_r.found, "removed from the device"); }));
        telegram_show_popup("Title", "Message", [{ id: "yes", type: "destructive", text: "Yes" }, { id: "no", type: "cancel" }], test_cb("popup", function(_r) { test_equal(_r.button, "yes", "popup"); }));
        telegram_show_alert("two at once", test_cb("second popup", function(_r) { test_equal(_r.error, "BUSY", "two popups at once"); }));
    }, function() {
        telegram_show_popup("", "", [], test_cb("empty popup", function(_r) { test_equal(_r.error, "INVALID_PARAMS", "an empty popup"); }));
        telegram_show_confirm("Sure?", test_cb("confirm", function(_r) { test_equal(_r.button, "ok", "confirm, after a wrong popup"); }));
        telegram_open_invoice("https://example.com/x", test_cb("wrong invoice", function(_r) { test_equal(_r.error, "INVALID_PARAMS", "a wrong invoice address"); }));
        telegram_open_invoice("https://t.me/$abc_1", test_cb("invoice", function(_r) { test_check(_r.success && _r.status == "paid", "invoice paid"); }));
        telegram_open_invoice("https://t.me/$abc_2", test_cb("second invoice", function(_r) { test_equal(_r.error, "BUSY", "two invoices at once"); }));
        telegram_share_message("prepared1", test_cb("share", function(_r) { test_check(_r.success, "share a message"); }));
        telegram_request_write_access(test_cb("write access", function(_r) { test_check(_r.granted, "write access"); }));
        telegram_scan_qr("Scan", test_cb("qr", function(_r) { test_check(_r.success && string_length(_r.text) > 3, "qr " + _r.text); }));
        telegram_check_home_screen(test_cb("home", function(_r) { test_equal(_r.status, "missed", "home screen"); }));
        telegram_set_fullscreen(true, test_cb("fullscreen", function(_r) { test_check(_r.success && telegram_is_fullscreen(), "full screen"); }));
        test_check(telegram_share_link("https://t.me/bot/game?startapp=a b", "Hi 😀"), "share a link");
        test_check(telegram_share_story("https://example.com/a.png", { text: "Hi" }), "story");
        test_check(telegram_open_link("https://example.com/"), "open a link");
        test_check(!telegram_open_telegram_link("https://example.com/"), "a wrong Telegram link");
        test_check(!telegram_send_data(""), "send nothing");
        test_check(telegram_add_to_home_screen(), "add to the home screen");
    }, function() {
        telegram_set_fullscreen(true, test_cb("fullscreen again", function(_r) { test_check(_r.success, "already full screen"); }));
        telegram_motion_start(TELEGRAM_ACCELEROMETER, 20, test_cb("accelerometer", function(_r) { test_check(_r.success, "accelerometer"); }));
        telegram_motion_start(TELEGRAM_GYROSCOPE, 20, test_cb("gyroscope", function(_r) { test_check(_r.success, "gyroscope"); }));
        telegram_motion_start(TELEGRAM_ORIENTATION, 20, test_cb("orientation", function(_r) { test_check(_r.success, "orientation"); }));
        telegram_call("isVersionAtLeast", ["8.0"], false, test_cb("call", function(_r) { test_equal(_r.result, "true", "call by name"); }));
        telegram_call("CloudStorage.getKeys", [], true, test_cb("call with callback", function(_r) { test_check(string_pos("[null,[", _r.result) == 1, "call with a callback " + _r.result); }));
        telegram_call("nothing.here", [], false, test_cb("wrong call", function(_r) { test_equal(_r.error, "NOT_SUPPORTED", "call nothing"); }));
        test_hold(40);
    }, function() {
        test_check(heard("home_screen_added") && heard("fullscreen"), "events for home screen and full screen");
        var _a = telegram_motion_get(TELEGRAM_ACCELEROMETER), _g = telegram_motion_get(TELEGRAM_GYROSCOPE), _o = telegram_motion_get(TELEGRAM_ORIENTATION);
        test_check(_a != undefined && abs(_a[2]) > 8, "accelerometer values");
        test_check(_g != undefined && _g[2] == 0.3 && abs(_g[0]) < 1, "gyroscope values");
        test_check(_o != undefined && _o[2] == 0.7, "orientation values");
        test_check(telegram_motion_stop(TELEGRAM_ACCELEROMETER) && telegram_motion_stop(TELEGRAM_GYROSCOPE) && telegram_motion_stop(TELEGRAM_ORIENTATION), "stop motion");
        telegram_set_fullscreen(false, test_cb("window", function(_r) { test_check(_r.success && !telegram_is_fullscreen(), "leave full screen"); }));
        voice = audio_play_sound(tune, 1, true);
        test_wait(function() { return audio_sound_get_track_position(voice) > 0.05; });
    }, function() {
        test_check(telegram_motion_get(TELEGRAM_GYROSCOPE) == undefined, "motion is off");
        test_check(audio_sound_get_track_position(voice) > 0.05, "the sound plays (" + string(audio_sound_get_track_position(voice)) + " s)");
        global.gtest.pending++;             // waits for the event "activated"
        world("deactivate", 1500);
    }, function() {
        test_check(woke.gap > 1200, "away for " + string(woke.gap) + " ms");
        test_check(woke.frames <= 2, "no frames while away (" + string(woke.frames) + ")");
        test_check(abs(woke.position) < 0.4, "the sound stood still (" + string(woke.position) + " s)");
        test_check(telegram_is_active(), "back again");
        mark = audio_sound_get_track_position(voice);
        test_wait(function() { return abs(audio_sound_get_track_position(voice) - mark) > 0.05; });
    }, function() {
        test_check(abs(audio_sound_get_track_position(voice) - mark) > 0.05, "the sound goes on");
        if (mock) {
            telegram_mock_command("invoice", "cancelled");
            telegram_mock_command("popup", "none");
            telegram_mock_command("qr", "none");
            telegram_mock_command("write", "cancelled");
            telegram_mock_command("fail", "storage");
            telegram_mock_command("fail", "motion");
            telegram_mock_command("fail", "fullscreen");
            telegram_mock_command("fail", "share");
            telegram_mock_command("theme");
        }
        test_hold(20);
    }, function() {
        if (!mock) return;
        test_check(heard("theme") && !telegram_get_theme().is_dark, "a new theme");
        telegram_open_invoice("https://t.me/$abc_3", test_cb("cancelled invoice", function(_r) { test_check(_r.error == "CANCELLED" && _r.status == "cancelled", "a cancelled invoice"); }));
        telegram_show_alert("closed", test_cb("closed popup", function(_r) { test_check(_r.success && _r.button == "", "a closed popup"); }));
        telegram_scan_qr("", test_cb("closed qr", function(_r) { test_equal(_r.error, "CANCELLED", "a closed scanner"); }));
        telegram_request_write_access(test_cb("no write", function(_r) { test_check(_r.success && !_r.granted, "no write access"); }));
        telegram_share_message("a", test_cb("share failed", function(_r) { test_check(!_r.success, "a message that wasn't sent"); }));
        telegram_set_fullscreen(true, test_cb("no fullscreen", function(_r) { test_equal(_r.error, "FAILED", "no full screen"); }));
        telegram_motion_start(TELEGRAM_GYROSCOPE, 50, test_cb("no gyroscope", function(_r) { test_equal(_r.error, "FAILED", "no gyroscope"); }));
        telegram_storage_set(TELEGRAM_CLOUD, "a", "b", test_cb("failed cloud", function(_r) { test_equal(_r.error, "FAILED", "the cloud fails"); }));
        telegram_storage_get(TELEGRAM_DEVICE, "a", test_cb("failed device", function(_r) { test_equal(_r.error, "FAILED", "the device fails"); }));
    }, function() {
        test_check(telegram_is_available() && telegram_get_version() != "", "still working");
        test_check(telegram_close(), "close");
    });
}
test_begin(_steps);
