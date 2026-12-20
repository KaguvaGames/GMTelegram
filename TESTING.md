# Testing GMTelegram

You need GameMaker with runtime 2024.14.4.268, Python, Node 22 or newer, Edge, and a copy of [Telegram's script](https://telegram.org/js/telegram-web-app.js).

```powershell
powershell -ExecutionPolicy Bypass -File tools\web\build.ps1 -Out C:\work\telegram
```
```powershell
python tools/web/make_plans.py C:/work/telegram-web-app.js
```
```powershell
node tools/web/run_all.mjs C:/work/telegram/site C:/work/telegram/results
```
```powershell
node server/test.mjs
```

`run.mjs` starts a hidden Edge and answers every request itself, so nothing reaches the internet. Telegram's real script runs in the page; `fake_telegram_app.js` plays the app behind it.

| Plan | What it runs |
|---|---|
| `tests_mock` | The self-test in pretend mode, also cancelled and failed requests |
| `tests_app` | The self-test with the pretend app from outside (Bot API 9.6) |
| `tests_app_nouser` | The same, started without a player |
| `tests_old` | A very old Telegram (6.0): everything answers `NOT_SUPPORTED` |
| `tests_outside` | An ordinary page |
| `tests_noscript` | Telegram's script can't be loaded |
| `demo_phone`, `demo_desktop` | Pictures of the demo |

The self-test alone: open the game with `?autotest=1`. The browser's console ends with `RESULT=PASS` or `RESULT=FAIL`.

## In Telegram (needs your account and a bot)

- [ ] The game starts on Android, iPhone, desktop and web; the theme fits; nothing is hidden under Telegram's buttons, also in full screen.
- [ ] The music stops when the game is minimized, and goes on afterwards.
- [ ] Back button, main button, vibration, popup.
- [ ] A save is there on another device.
- [ ] `server/server.mjs` accepts the start data, with your token.
- [ ] A purchase in Telegram's test environment: paid, cancelled, and paid while the game is closed.
- [ ] Share a link with `startapp`, and start from it.
- [ ] Home screen shortcut, motion sensors.
