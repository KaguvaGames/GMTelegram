# A small server for GMTelegram

Shows the two things that a game can't do alone: prove who plays, and sell for Telegram Stars. Node 18 or newer, no packages.

- `telegram_check.mjs` checks the signed start data. Copy it into your own server.
- `server.mjs` is an example with one item, 50 coins for 10 Stars. It keeps orders in a file and is made for one process. For a bigger game use a database.
- `test.mjs` tests both with a made-up token and a pretend Telegram: `node server/test.mjs`.

## Start

Set `BOT_TOKEN` (from @BotFather), `WEBHOOK_SECRET` (a long random text of `A-Z a-z 0-9 _ -`) and `ALLOW_ORIGIN` (your game's address, such as `https://your-game.example`) as environment variables. Never write the token into a file that others see.

```powershell
node server/server.mjs
```

It needs https in front of it. Then tell Telegram once where it is, with the Bot API's `setWebhook`: the address `https://your-server.example/webhook`, the same secret as `secret_token`, and `allowed_updates` with `message` and `pre_checkout_query`.

## Requests from the game

All are POST with JSON, and all carry `init_data`.

| Address | Body | Answer |
|---|---|---|
| `/me` | `init_data` | `user_id`, `first_name`, `coins` |
| `/buy` | `init_data`, `item` | `order`, `invoice_url` |
| `/order` | `init_data`, `order` | `paid`, `coins` |

```gml
http_request("https://your-server.example/buy", "POST", ds_map_create(), json_stringify({ init_data: telegram_get_init_data(), item: "coins50" }));
// in the Async HTTP event: keep "order", then telegram_open_invoice(invoice_url, callback)
// in the callback, for "paid" or "pending": ask /order until paid is true (Telegram can be a few seconds later)
```

## What it checks

- The signature of the start data, and that it isn't older than a day.
- The player's id comes only from the checked data.
- Telegram's messages carry the secret. The price and the order must fit, and an order counts once, also when Telegram tells it twice.
- The charge id is kept. You need it to give Stars back (`refundStarPayment`).

Not included: limits on how often a player may ask, backups, `/support` and `/terms`.
