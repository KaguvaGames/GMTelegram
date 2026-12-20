# Hand-over notes

- `extensions/GMTelegram/GMTelegram.js` holds everything; `scripts/GMTelegram_API` is the public GML side. Project files are written by `tools/gen_project.py`, never by hand. `tools/html_head.html` goes into `index.html`.
- **Requests** go through `ask()` in the JavaScript: it checks the version and that no window of the same kind is open, and makes sure that the first answer is the only one.
- **Stopping the game while minimized** uses the same code as GMYouTubePlayables; its notes say how. Both can be in one game.
- **Pretend mode:** `html_head.html` puts pretend start data into the address before Telegram's script reads it; `makeMock()` is the app behind it (`window.TelegramWebviewProxy`). So Telegram's own code runs in every test.

## Traps

- Telegram's script throws on an old version, a second popup or a wrong address. All calls are guarded.
- It keeps the start data in the browser tab's `sessionStorage`: after pretend mode, use a new tab to see the game without it.
- Outside Telegram its platform is "unknown" and the version "6.0".
- The invoice's and popup's answers may never come if Telegram is closed: no time limit, the kind stays busy.
- `struct_get` on the web doesn't find some names (`score`, `id`). The answers use arrays and other names.
- GML counts two numbers less than 0.00001 apart as equal, also in `<`.

- With "keep aspect ratio" in the HTML5 options, a window of another shape squashes what Draw GUI draws after `display_set_gui_size`. The demo uses "full scale".
- A second pause while the sound still wakes up from the first must count the sound as on (`S.waking`), and the game starts again only when its audio is awake (`thaw()`): the runner drops sounds started before.

## Open

- A run in real Telegram, with a bot and its test payments.
- Safe areas on real phones: the numbers come from Telegram, the arithmetic is in `A.info("area")`.
