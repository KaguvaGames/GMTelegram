// GMTelegram 1.0.0 - Telegram Mini Apps for GameMaker HTML5 games. Guide: docs/GUIDE.md.
//
// Every callback gets one struct with success (bool), error ("" or a code) and message, and runs once, at the start
// of a frame. Outside Telegram, and on other targets, every request answers with error "NOT_AVAILABLE".
// What the game learns here (who plays, whether an invoice was paid) can be faked by the player. Let your server decide:
// send it telegram_get_init_data() and check that there (server/).

#macro TELEGRAM_VERSION "1.0.0"

#macro TELEGRAM_ERROR_NOT_AVAILABLE "NOT_AVAILABLE"
#macro TELEGRAM_ERROR_NOT_SUPPORTED "NOT_SUPPORTED"
#macro TELEGRAM_ERROR_INVALID_PARAMS "INVALID_PARAMS"
#macro TELEGRAM_ERROR_BUSY "BUSY"
#macro TELEGRAM_ERROR_TIMEOUT "TIMEOUT"
#macro TELEGRAM_ERROR_CANCELLED "CANCELLED"
#macro TELEGRAM_ERROR_FAILED "FAILED"

// where telegram_storage_* keeps things
#macro TELEGRAM_CLOUD "cloud"
#macro TELEGRAM_DEVICE "device"
#macro TELEGRAM_SECURE "secure"

// telegram_haptic_impact and telegram_haptic_notification
#macro TELEGRAM_IMPACT_LIGHT "light"
#macro TELEGRAM_IMPACT_MEDIUM "medium"
#macro TELEGRAM_IMPACT_HEAVY "heavy"
#macro TELEGRAM_IMPACT_RIGID "rigid"
#macro TELEGRAM_IMPACT_SOFT "soft"
#macro TELEGRAM_NOTIFY_SUCCESS "success"
#macro TELEGRAM_NOTIFY_WARNING "warning"
#macro TELEGRAM_NOTIFY_ERROR "error"

// telegram_motion_*
#macro TELEGRAM_ACCELEROMETER "accelerometer"
#macro TELEGRAM_GYROSCOPE "gyroscope"
#macro TELEGRAM_ORIENTATION "orientation"

function __telegram_on_web() {
    return os_browser != browser_not_a_browser && os_type != os_operagx;
}

function __telegram_wrap(_cb) {
    if (_cb == undefined) return undefined;
    return method({ user_cb: _cb }, function(_json) {
        var _data = json_parse(_json);
        user_cb(_data);
    });
}

/// Answers "not available" in the next frame.
function __telegram_no(_cb, _data = {}) {
    if (_cb == undefined) return false;
    _data.success = false;
    _data.error = TELEGRAM_ERROR_NOT_AVAILABLE;
    _data.message = "Telegram Mini Apps need an HTML5 build";
    call_later(1, time_source_units_frames, method({ user_cb: _cb, data: _data }, function() { user_cb(data); }));
    return false;
}

function __telegram_hex(_color) {
    if (is_string(_color)) return _color;
    var _c = [color_get_red(_color), color_get_green(_color), color_get_blue(_color)], _digits = "0123456789abcdef", _s = "#";
    for (var i = 0; i < 3; i++) _s += string_char_at(_digits, (_c[i] div 16) + 1) + string_char_at(_digits, (_c[i] mod 16) + 1);
    return _s;
}

function __telegram_color(_hex, _default) {
    if (!is_string(_hex) || string_length(_hex) != 7) return _default;
    var _v = [0, 0, 0];
    _hex = string_lower(_hex);
    for (var i = 0; i < 6; i++) {
        var _d = string_pos(string_char_at(_hex, i + 2), "0123456789abcdef") - 1;
        if (_d < 0) return _default;
        _v[i div 2] = _v[i div 2] * 16 + _d;
    }
    return make_color_rgb(_v[0], _v[1], _v[2]);
}

function __telegram_state() {
    if (!__telegram_on_web()) return { available: false, mock: false, version: "", platform: "", active: true, fullscreen: false, expanded: false, last_error: TELEGRAM_ERROR_NOT_AVAILABLE, callback_errors: 0 };
    return json_parse(__telegram_info("state"));
}

// ---------------------------------------------------------------------------------------------------------------------
// start
// ---------------------------------------------------------------------------------------------------------------------

/// @desc Starts the extension; call it first. Returns true inside Telegram (or in pretend mode).
/// @param {Function} [event_callback]  gets a struct with type: see the guide for the list
function telegram_init(_event_cb = undefined) {
    if (!__telegram_on_web()) return false;
    return __telegram_init(__telegram_wrap(_event_cb)) > 0;
}

/// @desc Tell Telegram that the game can be seen: it takes its loading picture away.
function telegram_ready() { return __telegram_on_web() && __telegram_ready() > 0; }

/// @desc True when Telegram opened the game, or in pretend mode.
function telegram_is_available() { return __telegram_state().available; }

/// @desc True in pretend mode (?telegram_mock=1 in the page's address).
function telegram_is_mock() { return __telegram_state().mock; }

/// @desc The player's version of Telegram's Bot API, such as "9.6".
function telegram_get_version() { return __telegram_state().version; }

/// @desc True when the player's Telegram knows that version of the Bot API, such as "8.0".
function telegram_version_at_least(_version) { return __telegram_on_web() && __telegram_at_least(_version) > 0; }

/// @desc "android", "ios", "tdesktop", "macos", "weba", "webk"... "" outside.
function telegram_get_platform() { return __telegram_state().platform; }

/// @desc The last error as text, for your log.
function telegram_last_error() { return __telegram_state().last_error; }

/// @desc The signed start data as Telegram gave it. Send it to your server, which checks it.
function telegram_get_init_data() { return __telegram_on_web() ? string(__telegram_info("init_data")) : ""; }

/// @desc Who plays: user_id (text), first_name, last_name, username, language_code, is_premium, photo_url, start_param,
/// chat_type. Good for a greeting, never as a proof. user_id is "" when Telegram sends no player.
function telegram_get_player() {
    if (!__telegram_on_web()) return { user_id: "", first_name: "", last_name: "", username: "", language_code: "", is_premium: false, photo_url: "", start_param: "", chat_type: "" };
    return json_parse(__telegram_info("player"));
}

// ---------------------------------------------------------------------------------------------------------------------
// window, theme, safe areas
// ---------------------------------------------------------------------------------------------------------------------

/// @desc On (default): the game and its sound stop while the Mini App is minimized. Off: you only get the events.
function telegram_set_auto_pause(_on) { if (__telegram_on_web()) __telegram_auto_pause(_on ? 1 : 0); }

/// @desc Makes the Mini App as high as it can be.
function telegram_expand() { return __telegram_on_web() && __telegram_expand() > 0; }

/// @desc Closes the Mini App.
function telegram_close() { return __telegram_on_web() && __telegram_close() > 0; }

/// @desc Full screen on or off (Bot API 8.0).
function telegram_set_fullscreen(_on, _cb = undefined) {
    if (!__telegram_on_web()) return __telegram_no(_cb);
    return __telegram_fullscreen(_on ? 1 : 0, __telegram_wrap(_cb)) > 0;
}
function telegram_is_fullscreen() { return __telegram_state().fullscreen; }
function telegram_is_expanded() { return __telegram_state().expanded; }

/// @desc False while the Mini App is minimized.
function telegram_is_active() { return __telegram_state().active; }

/// @desc Keeps the phone's current orientation (Bot API 8.0).
function telegram_lock_orientation(_on) { return __telegram_on_web() && __telegram_toggle("orientation", _on ? 1 : 0) > 0; }

/// @desc Telegram asks "are you sure" before the player closes the game (Bot API 6.2).
function telegram_set_closing_confirmation(_on) { return __telegram_on_web() && __telegram_toggle("closing", _on ? 1 : 0) > 0; }

/// @desc Off: dragging down in the game no longer minimizes it (Bot API 7.7). Most games want this off.
function telegram_set_vertical_swipes(_on) { return __telegram_on_web() && __telegram_toggle("swipes", _on ? 1 : 0) > 0; }

/// @desc Telegram's colours as GameMaker colours: bg, text, hint, link, button, button_text, secondary_bg, header_bg,
/// accent_text, destructive_text, and is_dark.
function telegram_get_theme() {
    var _t = __telegram_on_web() ? json_parse(__telegram_info("theme")) : { scheme: "dark" };
    var _dark = _t.scheme != "light", _get = function(_from, _name, _default) { return __telegram_color(variable_struct_exists(_from, _name) ? variable_struct_get(_from, _name) : "", _default); };
    var _bg = _get(_t, "bg_color", _dark ? #17212B : c_white), _text = _get(_t, "text_color", _dark ? #F5F5F5 : #222222), _button = _get(_t, "button_color", #5288C1);
    return {
        is_dark: _dark,
        bg: _bg,
        text: _text,
        hint: _get(_t, "hint_color", #808C99),
        link: _get(_t, "link_color", _button),
        button: _button,
        button_text: _get(_t, "button_text_color", c_white),
        secondary_bg: _get(_t, "secondary_bg_color", _dark ? #232E3C : #F1F1F1),
        header_bg: _get(_t, "header_bg_color", _bg),
        accent_text: _get(_t, "accent_text_color", _button),
        destructive_text: _get(_t, "destructive_text_color", #EC3942)
    };
}

/// @desc The colour of Telegram's bar above the game, behind the game, and below it. A GameMaker colour or "#rrggbb".
function telegram_set_header_color(_color) { return __telegram_on_web() && __telegram_colors("header", __telegram_hex(_color)) > 0; }
function telegram_set_background_color(_color) { return __telegram_on_web() && __telegram_colors("background", __telegram_hex(_color)) > 0; }
function telegram_set_bottom_bar_color(_color) { return __telegram_on_web() && __telegram_colors("bottom", __telegram_hex(_color)) > 0; }

/// @desc How far Telegram's buttons and the phone's own parts (camera, home line) reach into the game: top, bottom,
/// left, right, in pixels of the GUI layer.
function telegram_get_safe_area() {
    if (!__telegram_on_web()) return { top: 0, bottom: 0, left: 0, right: 0 };
    var _a = json_parse(__telegram_info("area")), _w = display_get_gui_width(), _h = display_get_gui_height();
    return { top: _a.top * _h, bottom: _a.bottom * _h, left: _a.left * _w, right: _a.right * _w };
}

// ---------------------------------------------------------------------------------------------------------------------
// Telegram's buttons and vibration
// ---------------------------------------------------------------------------------------------------------------------

/// @desc The arrow in Telegram's bar. A press comes as the event "back_button".
function telegram_show_back_button(_on) { return __telegram_on_web() && __telegram_toggle("back", _on ? 1 : 0) > 0; }

/// @desc "Settings" in Telegram's menu. A press comes as the event "settings_button".
function telegram_show_settings_button(_on) { return __telegram_on_web() && __telegram_toggle("settings", _on ? 1 : 0) > 0; }

/// @desc The big button under the game. A press comes as the event "main_button".
/// @param {Struct} options  any of: text, is_visible, is_active, is_loading, has_shine_effect, color, text_color
function telegram_set_main_button(_options) { return __telegram_on_web() && __telegram_button("main", __telegram_button_json(_options)) > 0; }

/// @desc A second one beside it (Bot API 7.10); also takes position: "left", "right", "top" or "bottom".
function telegram_set_secondary_button(_options) { return __telegram_on_web() && __telegram_button("second", __telegram_button_json(_options)) > 0; }

function __telegram_button_json(_options) {
    var _o = {}, _names = variable_struct_get_names(_options);
    for (var i = 0; i < array_length(_names); i++) {
        var _v = variable_struct_get(_options, _names[i]);
        if (string_pos("color", _names[i]) > 0) _v = __telegram_hex(_v);
        else if (string_pos("is_", _names[i]) == 1 || string_pos("has_", _names[i]) == 1) _v = bool(_v);
        variable_struct_set(_o, _names[i], _v);
    }
    return json_stringify(_o);
}

/// @desc A short vibration, as if something was hit (TELEGRAM_IMPACT_...).
function telegram_haptic_impact(_style = TELEGRAM_IMPACT_MEDIUM) { return __telegram_on_web() && __telegram_haptic("impact", _style) > 0; }
/// @desc A vibration for a result (TELEGRAM_NOTIFY_...).
function telegram_haptic_notification(_type) { return __telegram_on_web() && __telegram_haptic("notification", _type) > 0; }
/// @desc A tiny vibration while the player moves through choices.
function telegram_haptic_selection() { return __telegram_on_web() && __telegram_haptic("selection", "") > 0; }

// ---------------------------------------------------------------------------------------------------------------------
// saves
// ---------------------------------------------------------------------------------------------------------------------

/// @desc Keeps a text.
/// @param {String} where  TELEGRAM_CLOUD (on all the player's devices; 1024 keys, 4096 characters each), TELEGRAM_DEVICE
/// (this device, 5 MB) or TELEGRAM_SECURE (this device, encrypted, 10 keys)
function telegram_storage_set(_where, _key, _value, _cb = undefined) {
    if (!__telegram_on_web()) return __telegram_no(_cb);
    return __telegram_storage("set", _where, string(_key), string(_value), __telegram_wrap(_cb)) > 0;
}

/// @desc Reads a text. The answer has value and found.
function telegram_storage_get(_where, _key, _cb) {
    if (!__telegram_on_web()) return __telegram_no(_cb, { value: "", found: false });
    return __telegram_storage("get", _where, string(_key), "", __telegram_wrap(_cb)) > 0;
}

/// @desc Deletes a key.
function telegram_storage_remove(_where, _key, _cb = undefined) {
    if (!__telegram_on_web()) return __telegram_no(_cb);
    return __telegram_storage("remove", _where, string(_key), "", __telegram_wrap(_cb)) > 0;
}

/// @desc Reads several keys of the cloud at once. The answer has two arrays, keys and values ("" for a missing one).
function telegram_cloud_get_many(_keys, _cb) {
    if (!__telegram_on_web()) return __telegram_no(_cb, { keys: [], values: [] });
    return __telegram_storage("many", TELEGRAM_CLOUD, json_stringify(_keys), "", __telegram_wrap(_cb)) > 0;
}

/// @desc All keys in the cloud. The answer has the array keys.
function telegram_cloud_get_keys(_cb) {
    if (!__telegram_on_web()) return __telegram_no(_cb, { keys: [], values: [] });
    return __telegram_storage("keys", TELEGRAM_CLOUD, "", "", __telegram_wrap(_cb)) > 0;
}

// ---------------------------------------------------------------------------------------------------------------------
// windows, payments, sharing
// ---------------------------------------------------------------------------------------------------------------------

/// @desc Telegram's own message window (Bot API 6.2). The answer has button: the pressed button's id, "" when closed.
/// @param {String} title  up to 64 letters, "" for none
/// @param {String} message  1 to 256 letters
/// @param {Array} buttons  1 to 3 of { id, type, text }; type is "default", "destructive", "ok", "close" or "cancel"
function telegram_show_popup(_title, _message, _buttons, _cb = undefined) {
    if (!__telegram_on_web()) return __telegram_no(_cb, { button: "" });
    return __telegram_popup(json_stringify({ title: _title, message: _message, buttons: _buttons }), __telegram_wrap(_cb)) > 0;
}

/// @desc A message with one button.
function telegram_show_alert(_message, _cb = undefined) { return telegram_show_popup("", _message, [{ id: "ok", type: "ok" }], _cb); }

/// @desc A question. The answer's button is "ok" for yes.
function telegram_show_confirm(_message, _cb) { return telegram_show_popup("", _message, [{ id: "ok", type: "ok" }, { id: "cancel", type: "cancel" }], _cb); }

/// @desc Opens an invoice that your bot made (Telegram Stars). The answer has status: "paid", "pending", "cancelled" or
/// "failed". Don't hand out what was bought for "paid": ask your server, which hears it from Telegram itself.
function telegram_open_invoice(_url, _cb) {
    if (!__telegram_on_web()) return __telegram_no(_cb, { status: "failed" });
    return __telegram_invoice(string(_url), __telegram_wrap(_cb)) > 0;
}

/// @desc Opens the player's list of chats to send them a link, such as "https://t.me/mybot/mygame?startapp=room42".
function telegram_share_link(_url, _text = "") {
    return telegram_open_telegram_link("https://t.me/share/url?url=" + __telegram_escape(_url) + "&text=" + __telegram_escape(_text));
}

/// @desc Shares a message that your bot prepared with savePreparedInlineMessage (Bot API 8.0).
function telegram_share_message(_prepared_id, _cb = undefined) {
    if (!__telegram_on_web()) return __telegram_no(_cb);
    return __telegram_share(string(_prepared_id), __telegram_wrap(_cb)) > 0;
}

/// @desc Opens the story editor with a picture or video from the web (Bot API 7.8).
/// @param {Struct} [options]  text, widget_link: { url, name } (the link is for Premium players)
function telegram_share_story(_media_url, _options = {}) { return __telegram_on_web() && __telegram_story(string(_media_url), json_stringify(_options)) > 0; }

/// @desc Writes your bot's name and a text into a chat's input line (Bot API 6.7; the bot needs inline mode).
/// @param {Array<String>} [chat_types]  the player picks a chat of these types: "users", "bots", "groups", "channels"; none: this chat
function telegram_switch_inline_query(_text, _chat_types = []) { return __telegram_on_web() && __telegram_link("inline", string(_text), json_stringify(_chat_types)) > 0; }

/// @desc Opens a page in the browser; the game stays open. Call it from a press.
function telegram_open_link(_url, _instant_view = false) { return __telegram_on_web() && __telegram_link("web", string(_url), _instant_view ? 1 : 0) > 0; }

/// @desc Opens a t.me link inside Telegram.
function telegram_open_telegram_link(_url) { return __telegram_on_web() && __telegram_link("telegram", string(_url), 0) > 0; }

/// @desc Sends a text (4096 bytes at most) to the bot and closes the game. Only for a game opened from a keyboard button.
function telegram_send_data(_text) { return __telegram_on_web() && __telegram_link("data", string(_text), 0) > 0; }

/// @desc Asks whether the bot may write to the player (Bot API 6.9). The answer has granted.
function telegram_request_write_access(_cb) {
    if (!__telegram_on_web()) return __telegram_no(_cb, { granted: false });
    return __telegram_write_access(__telegram_wrap(_cb)) > 0;
}

/// @desc Opens Telegram's scanner for QR codes (Bot API 6.4; phones). The answer has text; error "CANCELLED" when closed.
function telegram_scan_qr(_words, _cb) {
    if (!__telegram_on_web()) return __telegram_no(_cb, { text: "" });
    return __telegram_scan(string(_words), __telegram_wrap(_cb)) > 0;
}

/// @desc Asks the player to put the game on the home screen (Bot API 8.0). Success comes as the event "home_screen_added".
function telegram_add_to_home_screen() { return __telegram_on_web() && __telegram_home(1, undefined) > 0; }

/// @desc The answer has status: "unsupported", "unknown", "added" or "missed".
function telegram_check_home_screen(_cb) {
    if (!__telegram_on_web()) return __telegram_no(_cb, { status: "unsupported" });
    return __telegram_home(0, __telegram_wrap(_cb)) > 0;
}

// ---------------------------------------------------------------------------------------------------------------------
// motion
// ---------------------------------------------------------------------------------------------------------------------

/// @desc Starts a motion sensor (Bot API 8.0).
/// @param {String} kind  TELEGRAM_ACCELEROMETER, TELEGRAM_GYROSCOPE or TELEGRAM_ORIENTATION
/// @param {Real} [ms]  time between two values, 20 to 1000
function telegram_motion_start(_kind, _ms = 50, _cb = undefined) {
    if (!__telegram_on_web()) return __telegram_no(_cb);
    return __telegram_motion_start(_kind, _ms, __telegram_wrap(_cb)) > 0;
}

function telegram_motion_stop(_kind) { return __telegram_on_web() && __telegram_motion_stop(_kind) > 0; }

/// @desc The newest value as an array of 3: x, y, z (m/s2 or rad/s), or alpha, beta, gamma (radians). undefined when off.
function telegram_motion_get(_kind) {
    if (!__telegram_on_web()) return undefined;
    var _s = string(__telegram_motion(_kind));
    if (_s == "") return undefined;
    var _p = string_split(_s, ",");
    return [real(_p[0]), real(_p[1]), real(_p[2])];
}

// ---------------------------------------------------------------------------------------------------------------------
// everything else
// ---------------------------------------------------------------------------------------------------------------------

/// @desc Calls any other function of Telegram's script by its name, such as "BiometricManager.init" or "setEmojiStatus".
/// @param {Array} args  its arguments, without the callback
/// @param {Bool} has_callback  true: the answer comes when Telegram calls back; result is a JSON array of what it said
function telegram_call(_name, _args = [], _has_callback = false, _cb = undefined) {
    if (!__telegram_on_web()) return __telegram_no(_cb, { result: "" });
    return __telegram_call(string(_name), json_stringify(_args), _has_callback ? 1 : 0, __telegram_wrap(_cb)) > 0;
}

/// @desc Pretend mode only: play Telegram's part. See the guide for the commands.
function telegram_mock_command(_command, _value = 0) { return __telegram_on_web() && __telegram_mock(_command, _value) > 0; }

/// A text for an address: every letter except A-Z a-z 0-9 - _ . ~ as %XX.
function __telegram_escape(_text) {
    var _out = "", _digits = "0123456789ABCDEF";
    var _n = string_length(_text);
    for (var i = 1; i <= _n; i++) {
        var _c = string_ord_at(_text, i), _bytes = [];
        if ((_c >= 48 && _c <= 57) || (_c >= 65 && _c <= 90) || (_c >= 97 && _c <= 122) || _c == 45 || _c == 46 || _c == 95 || _c == 126) {
            _out += chr(_c);
            continue;
        }
        if (_c >= 0xD800 && _c < 0xDC00 && i < _n) {      // the web counts an emoji as two letters
            i++;
            _c = 0x10000 + (_c - 0xD800) * 1024 + string_ord_at(_text, i) - 0xDC00;
        }
        if (_c < 0x80) _bytes = [_c];
        else if (_c < 0x800) _bytes = [192 + _c div 64, 128 + _c mod 64];
        else if (_c < 0x10000) _bytes = [224 + _c div 4096, 128 + (_c div 64) mod 64, 128 + _c mod 64];
        else _bytes = [240 + _c div 262144, 128 + (_c div 4096) mod 64, 128 + (_c div 64) mod 64, 128 + _c mod 64];
        for (var j = 0; j < array_length(_bytes); j++) _out += "%" + string_char_at(_digits, _bytes[j] div 16 + 1) + string_char_at(_digits, _bytes[j] mod 16 + 1);
    }
    return _out;
}
