var _ui = ui_begin(theme.bg), _u = _ui.u, _m = _u, _safe = telegram_get_safe_area();
var _left = _m + _safe.left, _w = _ui.w - _m - _safe.right - _left, _y = _m * 0.6 + _safe.top, _end = _ui.h - _safe.bottom - (telegram_is_mock() ? 34 : 0);
var _wide = _ui.w > _ui.h, _colw = _wide ? (_w - _m) * 0.5 : _w;

_y += ui_text(_left, _y, player.first_name == "" ? "Hello" : "Hello " + player.first_name, _u * 1.5, theme.text, _colw, fa_left, 1);
_y += ui_text(_left, _y, playing ? "Bot API " + telegram_get_version() + "   " + telegram_get_platform() + "   " + player.language_code : "Not in Telegram: add ?telegram_mock=1 to the address", _u * 0.8, theme.hint, _colw);
_y += ui_text(_left, _y, "Coins " + string(coins), _u * 1.2, theme.accent_text) + _u * 0.3;

var _names = ["Take a coin", "Buy 50 coins", "Invite a friend", "Ask a question", full ? "Leave full screen" : "Full screen", "Add to home screen", motion ? "Stop motion" : "Tilt the phone", "Music " + (music < 0 ? "on" : "off")];
var _n = array_length(_names), _bw = (_colw - _u * 0.5) / 2, _bh = clamp((_end - _y - _u * (_wide ? 1 : 10)) / 4 - _u * 0.4, _u * 1.6, _u * 2.6), _pressed = -1;
for (var i = 0; i < _n; i++) {
    if (ui_button(_left + (i mod 2) * (_bw + _u * 0.5), _y + (i div 2) * (_bh + _u * 0.4), _bw, _bh, _names[i], theme.button, theme.button_text)) _pressed = i;
}
_y += (_n div 2) * (_bh + _u * 0.4);
if (_pressed >= 0) telegram_haptic_impact(TELEGRAM_IMPACT_LIGHT);

switch (_pressed) {
    case 0:
        coins++;
        save();
        break;
    case 1: buy(); break;
    case 2: telegram_share_link("https://t.me/your_bot/your_game?startapp=room42", "Play with me!"); break;
    case 3:
        telegram_show_popup("Coins", "Give all your coins away?", [{ id: "yes", type: "destructive", text: "Give away" }, { id: "no", type: "cancel" }], function(_r) {
            if (_r.button == "yes") { coins = 0; save(); }
            ui_log(_r.success ? "Answer: " + (_r.button == "" ? "closed" : _r.button) : "No question: " + _r.error);
        });
        break;
    case 4: telegram_set_fullscreen(!full, function(_r) { if (!_r.success) ui_log("No full screen: " + _r.error); }); break;
    case 5: if (!telegram_add_to_home_screen()) ui_log("No home screen: " + telegram_last_error()); break;
    case 6:
        if (motion) {
            telegram_motion_stop(TELEGRAM_ACCELEROMETER);
            motion = false;
        } else {
            telegram_motion_start(TELEGRAM_ACCELEROMETER, 50, function(_r) { motion = _r.success; if (!_r.success) ui_log("No sensor: " + _r.error); });
        }
        break;
    case 7:
        if (music < 0) {
            music = audio_play_sound(tune, 1, true);
        } else {
            audio_stop_sound(music);
            music = -1;
        }
        break;
}

var _px = _wide ? _left + _colw + _m : _left, _py = _wide ? _m * 0.6 + _safe.top : _y + _u * 0.3, _ph = _wide ? (_end - _py) * 0.35 : _u * 4;
draw_set_color(theme.secondary_bg);
draw_roundrect_ext(_px, _py, _px + _colw, _py + _ph, 12, 12, false);
draw_set_color(theme.accent_text);
draw_circle(_px + _colw * (0.5 + tilt[0] * 0.45), _py + _ph * (0.5 + tilt[1] * 0.35), _u * 0.7, false);
_py += _ph + _u * 0.5;
ui_draw_log(_px, _py, _colw, _end - _py, _u * 0.8, theme.text, theme.hint);
