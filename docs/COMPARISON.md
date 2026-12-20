# Playgama's bridge and Telegram Mini Apps: what works

Tested on 2026-12-19: Playgama Bridge for GameMaker 2.5.0 (official release; its core 2.5.0 and 2.5.3 read as source), a small game built with GameMaker 2024.14.4.268 for HTML5, in headless Edge without any network. Telegram's own script (`telegram-web-app.js`) ran in the page, with a pretend Telegram app behind it and a made-up player. Nothing was sent to Telegram or Playgama.

| Part of Telegram Mini Apps | Playgama Bridge 2.5.0 | GMTelegram |
|---|---|---|
| Start with a player | Works | Works |
| Start without a player (some keyboard buttons and inline starts) | **Wrong**: the bridge fails and the game never starts | Works |
| Player's id and name | Works | Works, also username, language, Premium, picture |
| Signed start data, to prove on a server who plays | Missing | Works, with a server example |
| Start parameter from the link | Missing | Works |
| Language | Works | Works |
| Cloud storage | Works for set and get; success is reported before Telegram answers, and several saves are sent as one after up to 5 s | Works, also delete, list, several at once |
| Device and encrypted storage | Missing | Works |
| Theme colours, light or dark, changes | Missing | Works |
| Safe areas (camera, Telegram's own buttons) | Missing | Works, in the game's own pixels |
| Full screen, expand, orientation lock | Missing | Works |
| Closing question, vertical swipes, bar colours | Missing | Works |
| Back, main, second and settings button | Missing | Works |
| Vibration | Missing | Works |
| Popups, questions | Missing | Works |
| Payments with Telegram Stars | Missing (`payments` reports "not supported") | Works in the game; a server example sells and checks |
| Share a link, message or story; inline mode | Missing (share and invite report "not supported") | Works |
| Home screen shortcut | Missing ("not supported") | Works |
| Motion sensors | Missing | Works |
| Pause while minimized | Missing: no message in the test, the game went on | Works: the game and its sound stop |
| QR scanner, permission to write | Missing | Works |
| Location, fingerprint, contact, emoji status, chat choice, downloads | Missing | No function of its own; `telegram_call` reaches them |
| Leaderboard | Missing | Not a part of Mini Apps (it belongs to Telegram's older Games) |
| Ads | Only through a third company (Adsgram), with its own account | Not included: Telegram has no ad functions for Mini Apps |

About the bridge itself:

- The GameMaker part is under the MIT licence, the core is LGPL-3.
- No Playgama account is needed for these parts.
- **It sends data to Playgama by default:** every 30 seconds to `api.playgama.com`, with the player's Telegram id, the session, the device, the game's events and its errors. Seen in the test. The setting `sendAnalyticsEvents: false` turns it off.
- Its page loads the newest core from Playgama's server, not the version in the package; only if that fails, it takes the copy in the game. So the code of a published game can change by itself.

## Decision

Our own extension. The bridge covers the start, the player's name and the cloud storage. Everything that makes a game feel at home in Telegram is missing, and so are payments and the signed start data.
