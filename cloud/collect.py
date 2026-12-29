"""Облако Fam Helper: забирает лавки, карту, донат и серверы и складывает в ветку data.

Данные лавок, карты и доната: arz-mcr.ru, с разрешения автора (Mr.Sand).
Запросы подписаны именем хелпера. Если сайт ответил 403 или 429, сборщик останавливается и ждёт.
Ники владельцев лавок не сохраняются.
"""
import http.cookiejar, json, os, statistics, sys, time, urllib.error, urllib.request
from datetime import datetime, timezone

OUT = sys.argv[1] if len(sys.argv) > 1 else 'data'
LAV = os.getenv('LAV_URL', 'https://online.arz-mcr.ru/api/lavkas')
WIKI = os.getenv('WIKI_URL', 'https://wiki.arz-mcr.ru/api/')
SRV = os.getenv('SRV_URL', 'https://api.arizona-five.com/launcher/servers')
UA = 'PrideFamHelper-Cloud (+https://github.com/hrachevskiy/fam-helper-mods)'
MAIN = 32
GAP = float(os.getenv('GAP', '2'))
NOW = int(time.time())
KEEP = ('lavka_number', 'ostime', 'items_sell', 'price_sell', 'count_sell', 'item_id_sell', 'enchant_sell',
        'items_buy', 'price_buy', 'count_buy', 'item_id_buy', 'enchant_buy')

os.makedirs(OUT + '/hist', exist_ok=True)
jar = http.cookiejar.CookieJar()
opener = urllib.request.build_opener(urllib.request.HTTPCookieProcessor(jar))
opened = set()
VER = 2  # поднять, чтобы после правки сборщик не ждал старую паузу


class Refused(Exception):
    pass


def load(name, default):
    try:
        with open(f'{OUT}/{name}', encoding='utf-8') as f:
            return json.load(f)
    except (OSError, ValueError):
        return default


def save(name, obj):
    tmp = f'{OUT}/{name}.tmp'
    with open(tmp, 'w', encoding='utf-8') as f:
        f.write(obj if isinstance(obj, str) else json.dumps(obj, ensure_ascii=False, separators=(',', ':')))
    os.replace(tmp, f'{OUT}/{name}')


def get(url, headers=None):
    req = urllib.request.Request(url, headers={'User-Agent': UA, 'Accept': 'application/json', **(headers or {})})
    try:
        with opener.open(req, timeout=60) as r:
            return r.read().decode('utf-8')
    except urllib.error.HTTPError as e:
        body = e.read(500).decode('utf-8', 'replace')
        why = f'HTTP {e.code}, {e.headers.get("Server", "?")}, cf-mitigated={e.headers.get("cf-mitigated", "-")}: {" ".join(body.split())[:200]}'
        if e.code in (401, 403, 429):
            raise Refused(why)
        raise RuntimeError(why)


def session(url):
    """API отвечает только внутри сессии сайта (так сказал автор): один раз за запуск открываем главную."""
    root = '/'.join(url.split('/')[:3]) + '/'
    if root not in opened:
        get(root, {'Accept': 'text/html'})
        opened.add(root)
        print(f'сессия {root}: cookie {sorted(c.name for c in jar) or "нет"}')
        time.sleep(1)


state = load('status.json', {})
if state.get('ver') != VER:
    state['ver'] = VER
    for v in state.values():
        if isinstance(v, dict):
            v.update(next=0, fails=0)


def job(name, every, fn):
    """Запустить задачу не чаще раза в every секунд; после отказа ждать полчаса."""
    s = state.setdefault(name, {})
    if NOW < s.get('next', 0):
        return
    try:
        s['info'] = fn()
        s.update(ok=NOW, err=None, fails=0, next=NOW + every - 60)
        print(f'{name}: ok, {s["info"]}')
    except Exception as e:
        s['fails'] = s.get('fails', 0) + 1
        wait = 1800 if isinstance(e, Refused) else min(3600, 300 * s['fails'])
        s.update(err=f'{e} | cookie: {sorted(c.name for c in jar)}'[:400], errAt=NOW, next=NOW + wait - 60)
        print(f'{name}: {e}')


def shops():
    session(LAV)
    tok = json.loads(get(LAV + '/token')).get('token')
    if not tok:
        raise RuntimeError('сайт не дал пропуск')
    new = json.loads(get(f'{LAV}?serverId={MAIN}', {'x-lavka-access-token': tok}))
    if not isinstance(new, list) or not new:
        raise RuntimeError('пустой список лавок')
    # рестарт сервера в 05:00 по Москве: лавки прошлого дня не нужны
    start = (NOW - 7200) // 86400 * 86400 + 7200
    best = {}
    for e in load('shops.json', []) + new:
        if str(e.get('serverId')) != str(MAIN) or not e.get('lavka_number') or (e.get('ostime') or 0) < start:
            continue
        no = e['lavka_number']
        if no not in best or best[no]['ostime'] <= e['ostime']:
            best[no] = {'serverId': str(MAIN), **{k: e[k] for k in KEEP if k in e}}
    save('shops.json', list(best.values()))
    history(best.values())
    return f'лавок {len(best)}, с сайта {len(new)}'


def history(rows):
    """История цен по дням: предмет -> [мин. продажа, медиана продажи, макс. скупка, медиана скупки]."""
    day = datetime.fromtimestamp(NOW + 10800, timezone.utc)
    p = {}
    for e in rows:
        for i, side in enumerate(('sell', 'buy')):
            ids, pr, en = e.get('item_id_' + side) or [], e.get('price_' + side) or [], e.get('enchant_' + side) or []
            for k, (item, price) in enumerate(zip(ids, pr)):
                lvl = k < len(en) and isinstance(en[k], dict) and en[k].get('lvl')
                if item and price and price > 0 and not lvl:
                    p.setdefault(str(item), ([], []))[i].append(price)
    name = f'hist/{day:%Y-%m}.json'
    h = load(name, {})
    h[f'{day:%d}'] = {k: [min(s, default=0), int(statistics.median(s)) if s else 0, max(b, default=0), int(statistics.median(b)) if b else 0] for k, (s, b) in p.items()}
    save(name, h)


def estate(ids):
    def run():
        session(WIKI)
        n = 0
        for i in ids:
            body = get(f'{WIKI}map?server={i}')
            if len(json.loads(body).get('items') or []) < 10:
                raise RuntimeError(f'пустая карта {i}')
            save(f'map_{i}.json', body)
            n += 1
            time.sleep(GAP)
        return f'карт {n}'
    return run


def donate():
    session(WIKI)
    body = get(WIKI + 'donate?server=all')
    n = len(json.loads(body).get('items') or [])
    if not n:
        raise RuntimeError('пустой донат')
    save('don.json', body)
    return f'товаров {n}'


def servers():
    body = get(SRV, {'Referer': 'https://arizona-rp.com/'})
    n = len(json.loads(body).get('arizona') or [])
    if not n:
        raise RuntimeError('пустой список серверов')
    save('srv.json', body)
    return f'серверов {n}'


job('srv', 300, servers)
job('shops', 300, shops)
job('map', 1800, estate([MAIN]))
job('don', 3600, donate)
# остальные серверы редко; если главная карта не открылась, их не трогаем
if not state['map'].get('err'):
    job('maps', 21600, estate([i for i in range(1, 34) if i != MAIN]))
state['at'] = NOW
save('status.json', json.dumps(state, ensure_ascii=False, indent=1))
