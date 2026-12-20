# GMTelegram: guide

A Telegram Mini App is a web page that Telegram opens inside a chat. This extension gives a GameMaker HTML5 game Telegram's official functions.

## Set up

1. Copy the extension `GMTelegram` and the script `GMTelegram_API` into your project (GameMaker: *Tools > Import Local Package*, or *Add Existing*).
2. Game Options > HTML5: set WebGL to *Required*. If you fit the game to the window yourself, also set the scaling to *Full Scale*: with *Keep aspect ratio* a phone shows it squashed. The extension keeps the page from scrolling.
3. Call `telegram_init` in the first room.

The extension puts Telegram's own script (`https://telegram.org/js/telegram-web-app.js`) first in `index.html`. Use a configuration of its own for the Telegram build, and switch the extension off in the others, so that they don't load it.

```gml
playing = telegram_init(function(_event) {
    if (_event.type == "back_button") go_back();
    if (_event.type == "theme") theme = telegram_get_theme();
});
telegram_set_vertical_swipes(false);      // dragging in the game must not minimize it
telegram_expand();
telegram_storage_get(TELEGRAM_CLOUD, "save", function(_r) {
    if (_r.success) {
        loaded = true;
        if (_r.found) progress = json_parse(_r.value);
    }
    telegram_ready();                     // takes Telegram's loading picture away
});
```

After a failed load, don't save over the old progress: load again first.

**The player can change everything in the game.** The name, the id and "paid" are good for showing, not for deciding. Send `telegram_get_init_data()` to your server and check it there: [server/README.md](../server/README.md).

Every callback gets one struct: `success`, `error` ("" or a code), `message`, and the fields named below. It runs exactly once, at the start of a frame. Functions without a callback return `true` when Telegram got the request, else `telegram_last_error()` says why.

Errors, also as macros such as `TELEGRAM_ERROR_BUSY`: `NOT_AVAILABLE` (not in Telegram, or not HTML5), `NOT_SUPPORTED` (the player's Telegram is too old), `INVALID_PARAMS`, `BUSY` (the same kind of window is open), `CANCELLED`, `TIMEOUT` (no answer after 15 s), `FAILED`.

Outside Telegram and on other platforms nothing happens: every request answers `NOT_AVAILABLE`.

## Events

`{type: ...}`: `activated`, `deactivated` (minimized), `theme`, `viewport` (with `stable`), `safe_area`, `fullscreen` (with `enabled`), `back_button`, `main_button`, `secondary_button`, `settings_button`, `home_screen_added`.

While the Mini App is minimized, the whole game and its sound stop. The event `deactivated` runs just before. The first `delta_time` afterwards is long, so limit it.

## Functions

The number in brackets is the version of Telegram's Bot API that the player's app needs.

**Start**

| Function | What it does |
|---|---|
| `telegram_init([event_callback])` | Starts everything. Returns `true` inside Telegram |
| `telegram_ready()` | The game can be seen |
| `telegram_is_available()`, `telegram_is_mock()` (pretend mode), `telegram_get_version()`, `telegram_version_at_least(version)`, `telegram_get_platform()`, `telegram_last_error()` | Where the game runs |
| `telegram_get_player()` | `user_id` (a text), `first_name`, `last_name`, `username`, `language_code`, `is_premium`, `photo_url`, `start_param`, `chat_type`. Empty when Telegram sends no player |
| `telegram_get_init_data()` | The signed start data, for your server |

**Window**

| Function | What it does |
|---|---|
| `telegram_expand()`, `telegram_close()` | Full height; close the game |
| `telegram_set_fullscreen(on, [callback])` (8.0), `telegram_is_fullscreen()` | Full screen |
| `telegram_is_expanded()`, `telegram_is_active()` | State |
| `telegram_set_auto_pause(on)` | Off: the game goes on while minimized, as far as the phone lets it |
| `telegram_lock_orientation(on)` (8.0) | Keeps the current orientation |
| `telegram_set_closing_confirmation(on)` (6.2) | Telegram asks before it closes the game |
| `telegram_set_vertical_swipes(on)` (7.7) | Off: dragging down doesn't minimize the game |
| `telegram_get_safe_area()` | `top`, `bottom`, `left`, `right`: how far Telegram's buttons and the phone's camera reach into the game, in pixels of the GUI layer |
| `telegram_get_theme()` | Telegram's colours as GameMaker colours: `is_dark`, `bg`, `text`, `hint`, `link`, `button`, `button_text`, `secondary_bg`, `header_bg`, `accent_text`, `destructive_text` |
| `telegram_set_header_color(color)`, `telegram_set_background_color(color)` (6.1), `telegram_set_bottom_bar_color(color)` (7.10) | A GameMaker colour or "#rrggbb" |

**Buttons and vibration**

| Function | What it does |
|---|---|
| `telegram_show_back_button(on)` (6.1) | The arrow in Telegram's bar |
| `telegram_show_settings_button(on)` (7.0) | "Settings" in Telegram's menu |
| `telegram_set_main_button(options)` | The big button under the game. Options: `text`, `is_visible`, `is_active`, `is_loading`, `has_shine_effect`, `color`, `text_color`; leave out what stays |
| `telegram_set_secondary_button(options)` (7.10) | A second one; also `position`: "left", "right", "top", "bottom" |
| `telegram_haptic_impact([style])`, `telegram_haptic_notification(type)`, `telegram_haptic_selection()` (6.1) | Short vibrations. Styles: `TELEGRAM_IMPACT_LIGHT`, `_MEDIUM`, `_HEAVY`, `_RIGID`, `_SOFT`. Types: `TELEGRAM_NOTIFY_SUCCESS`, `_WARNING`, `_ERROR` |

**Saves**

| Function | What it does |
|---|---|
| `telegram_storage_set(where, key, value, [callback])` | Keeps a text |
| `telegram_storage_get(where, key, callback)` | Answer: `value`, `found` |
| `telegram_storage_remove(where, key, [callback])` | Deletes a key |
| `telegram_cloud_get_many(keys, callback)` | Answer: the arrays `keys` and `values` |
| `telegram_cloud_get_keys(callback)` | Answer: the array `keys` |

| `where` | Kept | Limits |
|---|---|---|
| `TELEGRAM_CLOUD` (6.9) | In Telegram, on all the player's devices | 1024 keys, 4096 characters each; keys of `A-Z a-z 0-9 _ -` |
| `TELEGRAM_DEVICE` (9.0) | On this device | 5 MB |
| `TELEGRAM_SECURE` (9.0) | On this device, encrypted | 10 keys |

In the cloud an empty text counts as not found.

**Windows, payments, sharing**

| Function | What it does |
|---|---|
| `telegram_show_popup(title, message, buttons, [callback])` (6.2) | 1 to 3 buttons `{id, type, text}`; types "default", "destructive", "ok", "close", "cancel". Answer: `button`, "" when closed |
| `telegram_show_alert(message, [callback])`, `telegram_show_confirm(message, callback)` | Ready-made ones; `button` is "ok" for yes |
| `telegram_open_invoice(url, callback)` (6.1) | Answer: `status`: "paid", "pending", "cancelled", "failed" |
| `telegram_share_link(url, [text])` (6.1) | The player picks a chat and sends the link |
| `telegram_share_message(prepared_id, [callback])` (8.0) | A message that your bot made with `savePreparedInlineMessage` |
| `telegram_share_story(media_url, [options])` (7.8) | Opens the story editor |
| `telegram_switch_inline_query(text, [chat_types])` (6.7) | For a bot with inline mode |
| `telegram_open_link(url)`, `telegram_open_telegram_link(url)` (6.1) | Call them from a press |
| `telegram_request_write_access(callback)` (6.9) | May the bot write to the player? Answer: `granted` |
| `telegram_scan_qr(text, callback)` (6.4) | Answer: `text` |
| `telegram_send_data(text)` | To the bot, then the game closes. Only for a start from a keyboard button |
| `telegram_add_to_home_screen()`, `telegram_check_home_screen(callback)` (8.0) | Answer: `status`: "unsupported", "unknown", "added", "missed" |

**Motion (8.0)**

| Function | What it does |
|---|---|
| `telegram_motion_start(kind, [ms], [callback])` | `TELEGRAM_ACCELEROMETER`, `TELEGRAM_GYROSCOPE` or `TELEGRAM_ORIENTATION`; 20 to 1000 ms between values |
| `telegram_motion_get(kind)` | The newest value, an array of 3; `undefined` when off |
| `telegram_motion_stop(kind)` | Saves battery |

**Everything else:** `telegram_call(name, [args], [has_callback], [callback])` calls any function of [Telegram's script](https://core.telegram.org/bots/webapps#initializing-mini-apps), such as `telegram_call("setEmojiStatus", ["5361800828313167608", {}], true, callback)`. `result` is JSON text.

## Payments with Telegram Stars

Digital goods in a Mini App must be sold for Telegram Stars.

1. The game asks your server for an invoice and sends the start data along.
2. The server checks the start data and lets the bot make the invoice (`createInvoiceLink`, currency `XTR`).
3. The game opens it with `telegram_open_invoice`.
4. Telegram asks the bot before it takes the money (answer within 10 seconds), and tells it afterwards that it was paid.
5. When the game hears "paid" or "pending", it asks your server. The server hands out what was bought. The game never does that alone.

A working server is in [server](../server/README.md).

## Pretend mode

Open the game with `?telegram_mock=1` in the address (from your own web server; Telegram's script is loaded from telegram.org). A bar at the bottom shows Telegram's buttons, changes the theme and minimizes the game.

| In the address | |
|---|---|
| `telegram_mock_version=7.0` | An older Telegram |
| `telegram_mock_user=0` | No player |
| `telegram_mock_panel=0` | No bar |

From GML, `telegram_mock_command(command, [value])`:

- presses: `"back"`, `"main"`, `"second"`, `"settings"`
- `"deactivate"` (value: milliseconds until it is back), `"activate"`, `"theme"`
- answers for later: `"invoice"` ("paid", "cancelled", ...), `"popup"` (a button's id, or "none"), `"qr"` (a text, or "none"), `"write"` ("allowed" or "cancelled"), `"home"`
- `"fail"` and `"work"`: "storage", "motion", "fullscreen" or "share"; `"clear"` deletes the saves

The pretend start data isn't signed, so a real server refuses it.

## Telegram's rules

Read on 2026-12-19 at [core.telegram.org/bots/webapps](https://core.telegram.org/bots/webapps). Read the current version before you publish.

- Sell digital goods only for Telegram Stars.
- A bot that sells must help its customers (a `/support` command or another clear way), show its terms (`/terms`), and deal with disputes. `refundStarPayment` gives Stars back.
- Say what you keep about players.
- Telegram doesn't set a size limit for the page. It opens on phones with mobile data, so keep it small.
- The game must come over https.

## Publish

1. Upload the HTML5 build to your own https web space.
2. In Telegram, write to `@BotFather`: `/newbot` makes a bot, `/newapp` gives it a Mini App with your address. Keep the token secret: it belongs on the server, never in the game.
3. The game's link is `https://t.me/<bot>/<app>`. With `?startapp=room42` behind it, `start_param` is "room42".
4. Telegram has a separate test environment for trying payments without real Stars; it needs an account and a bot of its own there.
