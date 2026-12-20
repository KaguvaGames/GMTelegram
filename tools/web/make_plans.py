"""Writes plans/*.json for run.mjs.   python tools/web/make_plans.py <a copy of https://telegram.org/js/telegram-web-app.js>
The copy isn't in this repo: it is Telegram's. It is served to the test page in place of the real address."""
import json, os, shutil, sys
from urllib.parse import urlencode
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "plans"); os.makedirs(D, exist_ok=True)
TG = {"https://telegram.org/js/telegram-web-app.js": "telegram-web-app.js"}
shutil.copyfile(sys.argv[1], os.path.join(D, "telegram-web-app.js"))
USER = {"id": 777000111, "first_name": "Test", "last_name": "Player", "language_code": "pt-br"}      # nobody real


def start(query, version="9.6", user=True):
    d = {"auth_date": "1790000000", "start_param": "room42", "hash": "0" * 64}
    if user: d["user"] = json.dumps(USER)
    return "/index.html" + query + "#" + urlencode({"tgWebAppData": urlencode(d), "tgWebAppVersion": version, "tgWebAppPlatform": "ios", "tgWebAppThemeParams": json.dumps({"bg_color": "#17212b", "text_color": "#f5f5f5"})})


END = [{"until": "RESULT=", "timeout": 120000}, {"wait": 300}, {"shot": "end"}]
PRESS = [{"until": "TEST please settings", "timeout": 180000}, {"eval": "['back_button_pressed','main_button_pressed','secondary_button_pressed','settings_button_pressed'].forEach(function(e){__tg.send(e)})"},
         {"until": "TEST please deactivate", "timeout": 180000}, {"eval": "__tg.send('visibility_changed',{is_visible:false})"}, {"wait": 300}, {"eval": "__tg.send('visibility_changed',{is_visible:true});__tg.send('visibility_changed',{is_visible:false})"}, {"wait": 2000}, {"eval": "__tg.send('visibility_changed',{is_visible:true})"}]
APP = dict(boot=["../fake_telegram_app.js"], fake=TG)
P = {
    "tests_mock": dict(fake=TG, url="/index.html?autotest=1&telegram_mock=1", steps=END),
    "tests_app": dict(APP, url=start("?autotest=1"), steps=PRESS + END),
    "tests_app_nouser": dict(APP, url=start("?autotest=1", user=False), steps=PRESS + END),
    "tests_old": dict(APP, url=start("?autotest=1", "6.0"), steps=END),
    "tests_outside": dict(fake=TG, url="/index.html?autotest=1", steps=END),
    "tests_noscript": dict(url="/index.html?autotest=1", steps=END),
    "demo_phone": dict(fake=TG, url="/index.html?telegram_mock=1", size=[412, 780, 1, True], steps=[{"until": "[telegram mock] ready", "timeout": 180000}, {"wait": 1500}, {"shot": "phone"}]),
    "demo_desktop": dict(fake=TG, url="/index.html?telegram_mock=1", size=[1280, 720], steps=[{"until": "[telegram mock] ready", "timeout": 180000}, {"wait": 1500}, {"shot": "desktop"}]),
}
for n, p in P.items():
    # browsers allow sound only after a press
    if n.startswith("tests"): p["steps"] = [{"until": "TEST inside", "timeout": 180000}, {"click": [640, 300]}] + p["steps"]
    p.update(origin="https://game.example.com", timeout=600000, stopOnTimeout=True); p.setdefault("fake", {})
    json.dump(p, open(os.path.join(D, n + ".json"), "w", newline="\n"), indent=1)
