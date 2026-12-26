# GMTelegram

Telegram Mini Apps for GameMaker: an HTML5 game inside Telegram, with functions that start with `telegram_`.

- The player, the start parameter and the signed start data, with a server example that checks them.
- Theme colours, safe areas, full screen, Telegram's back and main buttons, vibration, popups.
- Saves in Telegram's cloud, on the device, or encrypted.
- Payments with Telegram Stars, sharing, stories, home screen shortcut, motion sensors, QR scanner.
- The game and its sound stop while it is minimized.
- Every callback runs exactly once. Nothing happens outside Telegram and on other platforms.
- A pretend mode, so that you can test without Telegram: `?telegram_mock=1`.

[Guide](docs/GUIDE.md) with every function, Telegram's rules and how to publish. [Server](server/README.md). [Comparison](docs/COMPARISON.md) with Playgama's bridge. [Tests](TESTING.md).

## When to use it

**A good choice for:**

- Web games opened inside Telegram that use the player's name, Telegram's buttons, sharing and its cloud saves.
- Selling things in a Telegram game with Telegram Stars, the only payment Telegram allows there for digital goods.

**Better with something else:**

- A game that only needs to be shared in a chat: a normal web page and its link need no bot and no extension.
- Android, iOS and computer builds: the functions do nothing there, since it is only for web games inside Telegram.
- Launch day without your own tests: it has never run inside the real Telegram, only with a pretend app.

## Tests

| Where | Result |
|---|---|
| HTML5, headless Edge on Windows: pretend mode | 97 passed, 0 failed |
| HTML5, headless Edge on Windows: pretend app, Bot API 9.6 | 87 passed, 0 failed |
| HTML5, headless Edge on Windows: pretend app, no player | 85 passed, 0 failed |
| HTML5, headless Edge on Windows: very old Telegram (6.0) | 27 passed, 0 failed |
| HTML5, headless Edge on Windows: outside Telegram | 31 passed, 0 failed |
| HTML5, headless Edge on Windows: Telegram's script missing | 31 passed, 0 failed |
| Windows, macOS, Linux, Android, iOS: the functions do nothing there | not run |
| Server example (`node server/test.mjs`), made-up token and pretend Telegram | 32 passed, 0 failed |

**Not tried:** Telegram itself (phones, desktop, web), real payments, a real bot token, real phones. That needs your Telegram account and a bot. The tests run Telegram's own script with a pretend app behind it.

**Not included** as functions: location, fingerprint, contact, emoji status, choosing chats, downloads. `telegram_call` reaches them, untested.

<img src="docs/images/phone.png" width="240" alt="The demo on a phone-sized page"> <img src="docs/images/desktop.png" width="480" alt="The demo on a wide page">

## Support

GMTelegram is free, also in games that you sell (see the licence). If it helps your game, you can support Kaguva Games
on Ko-fi: https://ko-fi.com/kaguva. Tips pay for new extensions and test devices. They are never required.

## Licence

Free to use, also in games you sell: put "Uses GMTelegram by Kaguva Games" in the credits. See [LICENSE](LICENSE). Telegram's script isn't in this repository: the page loads it from telegram.org. This project isn't made or approved by Telegram.
