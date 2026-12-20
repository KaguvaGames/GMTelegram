if (ui_has_switch("autotest")) {
    room_goto(rm_tests);
    exit;
}
coins = 0;
theme = telegram_get_theme();
full = false;
motion = false;
tune = ui_make_tune();
music = -1;
tilt = [0, 0];
away = 0;

// Your server makes the invoice with your bot (see server/). In pretend mode any address of this form works.
invoice_server = "";

save = function() {
    telegram_storage_set(TELEGRAM_CLOUD, "coins", string(coins), function(_r) { ui_log(_r.success ? "Saved in the cloud" : "Not saved: " + _r.error); });
};

playing = telegram_init(function(_event) {
    switch (_event.type) {
        case "theme": theme = telegram_get_theme(); break;
        case "main_button": buy(); break;
        case "back_button":
            telegram_show_confirm("Leave the game?", function(_r) { if (_r.button == "ok") telegram_close(); });
            break;
        case "settings_button": ui_log("Settings"); break;
        case "home_screen_added": ui_log("The game is on the home screen"); break;
        case "fullscreen": full = _event.enabled; break;
        case "deactivated": ui_log("Minimized"); break;      // comes just before the whole game stops
        case "activated": ui_log("Back again"); break;
    }
});
player = telegram_get_player();
ui_log(playing ? "Telegram " + telegram_get_version() + " on " + telegram_get_platform() + (telegram_is_mock() ? " (pretend mode)" : "") : "Not in Telegram. Add ?telegram_mock=1 to the address.");
if (player.start_param != "") ui_log("Started with \"" + player.start_param + "\"");

telegram_set_vertical_swipes(false);       // dragging in the game must not minimize it
telegram_expand();
telegram_set_header_color(theme.bg);
telegram_show_back_button(true);
telegram_set_main_button({ text: "Buy 50 coins", is_visible: true, color: theme.button, text_color: theme.button_text });

telegram_storage_get(TELEGRAM_CLOUD, "coins", function(_r) {
    if (_r.found) try { coins = real(_r.value); } catch (_e) { coins = 0; }
    ui_log(_r.success ? (_r.found ? "Loaded " + string(coins) + " coins" : "No save yet") : "Load failed: " + _r.error);
    telegram_ready();
});

paid = function(_r) {
    telegram_set_main_button({ is_loading: false });
    if (_r.status == "paid") {
        // a real game asks its server now and adds the coins only when the server says so
        coins += 50;
        telegram_haptic_notification(TELEGRAM_NOTIFY_SUCCESS);
        save();
    }
    ui_log("Invoice: " + _r.status + (_r.success ? "" : " (" + _r.error + ")"));
};
buy = function() {
    if (!telegram_is_mock()) {
        ui_log("Buying needs your server: see server/README.md");
        return;
    }
    telegram_set_main_button({ is_loading: true });
    telegram_open_invoice("https://t.me/$pretend-invoice", paid);
};
