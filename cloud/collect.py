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
FULL = 60  # столько сегодняшних лавок хватает, чтобы убрать вчерашние
GAP = float(os.getenv('GAP', '2'))
NOW = int(os.getenv('NOW') or time.time())
KEEP = ('lavka_number', 'ostime', 'items_sell', 'price_sell', 'count_sell', 'item_id_sell', 'enchant_sell',
        'items_buy', 'price_buy', 'count_buy', 'item_id_buy', 'enchant_buy')

os.makedirs(OUT + '/hist', exist_ok=True)
opener = urllib.request.build_opener(urllib.request.HTTPCookieProcessor(http.cookiejar.CookieJar()))
VER = 3  # поднять, чтобы после правки сборщик не ждал старую паузу
EXTRA = json.loads(os.getenv('MCR_HEADERS') or '{}')  # заголовки для сайта MCR лежат в секретах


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
    site = '/'.join(url.split('/')[:3])
    extra = {} if url == SRV else {k: v.replace('{S}', site) for k, v in EXTRA.items()}
    req = urllib.request.Request(url, headers={'User-Agent': UA, 'Accept': 'application/json', **extra, **(headers or {})})
    try:
        with opener.open(req, timeout=60) as r:
            return r.read().decode('utf-8')
    except urllib.error.HTTPError as e:
        body = e.read(500).decode('utf-8', 'replace')
        why = f'HTTP {e.code}, {e.headers.get("Server", "?")}, cf-mitigated={e.headers.get("cf-mitigated", "-")}: {" ".join(body.split())[:200]}'
        if e.code in (401, 403, 429):
            raise Refused(why)
        raise RuntimeError(why)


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
        s.update(err=str(e)[:300], errAt=NOW, next=NOW + wait - 60)
        print(f'{name}: {e}')


def shops():
    tok = json.loads(get(LAV + '/token')).get('token')
    if not tok:
        raise RuntimeError('сайт не дал пропуск')
    new = json.loads(get(f'{LAV}?serverId={MAIN}', {'x-lavka-access-token': tok}))
    if not isinstance(new, list):
        raise RuntimeError('вместо лавок пришло другое')
    # В 05:00 по Москве рестарт: места лавок освобождаются. Вчерашние держим, пока не наберётся FULL сегодняшних,
    # чтобы база никогда не была пустой. По времени ostime хелпер видит, какая лавка вчерашняя.
    start = (NOW - 7200) // 86400 * 86400 + 7200
    today, old = {}, {}
    for e in load('shops.json', []) + new:
        t, no = e.get('ostime') or 0, e.get('lavka_number')
        if str(e.get('serverId')) != str(MAIN) or not no or t < start - 14 * 86400:
            continue
        d = today if t >= start else old
        if no not in d or d[no]['ostime'] <= t:
            d[no] = {'serverId': str(MAIN), **{k: e[k] for k in KEEP if k in e}}
    if len(today) >= FULL:
        old = {}
    rows = list(today.values()) + [e for no, e in old.items() if no not in today]
    if not rows:
        raise RuntimeError('лавок нет ни на сайте, ни в запасе')
    prev = {e['lavka_number']: e for e in load('shops.json', []) if e.get('lavka_number') and (e.get('ostime') or 0) >= start}
    try:
        sold = sales(prev, today)
    except Exception as e:  # счёт продаж не должен мешать самим лавкам
        sold = f'ошибка: {e}'
        print('sales:', e)
    save('shops.json', rows)
    if today:
        history(today.values())
        try:
            market(today.values())
        except Exception as e:
            print('base:', e)
    return f'лавок {len(today)}, вчерашних {len(rows) - len(today)}, с сайта {len(new)}, продаж {sold}'


def goods(e):
    """Товары на продажу: предмет -> {цена: штук}. Вещи с заточкой не считаем: у них своя цена."""
    out = {}
    ids, pr, cn, en = (e.get(k + '_sell') or [] for k in ('item_id', 'price', 'count', 'enchant'))
    for k, (item, price) in enumerate(zip(ids, pr)):
        lvl = k < len(en) and isinstance(en[k], dict) and en[k].get('lvl')
        n = cn[k] if k < len(cn) and isinstance(cn[k], (int, float)) else 1
        if item and price and price > 0 and not lvl:
            d = out.setdefault(str(item), {})
            d[price] = d.get(price, 0) + max(1, int(n))
    return out


def sales(prev, cur):
    """Что похоже на продажу: лавка та же, а товара в ней стало меньше.

    sales.json: предмет -> [время, цена, штук, сколько часов лежал]. Кто продал и кто купил, не знаем и не пишем.
    """
    track, base = load('track.json', {}), load('sales.json', {})
    items, found, fresh = base.get('items', {}), 0, {}
    for no, e in cur.items():
        now, key, old = goods(e), str(no), prev.get(no)
        seen = track.get(key, {})
        if old and old['ostime'] < e['ostime']:
            was = goods(old)
            same = sum(1 for i in was if i in now)
            # осталось меньше половины товаров: лавку закрыли или на её место встал другой
            if was and same * 2 >= len(was):
                for i, prices in was.items():
                    have = now.get(i, {})
                    gone = sum(prices.values()) - sum(have.values())
                    if gone <= 0:
                        continue  # поменяли цену или добавили ещё
                    for p in sorted(prices):
                        n = min(gone, prices[p] - have.get(p, 0))
                        if n > 0:
                            first = seen.get(f'{i}:{p}', old['ostime'])
                            items.setdefault(i, []).append([e['ostime'], p, n, round(max(0, e['ostime'] - first) / 3600, 1)])
                            gone, found = gone - n, found + 1
                        if gone <= 0:
                            break
            else:
                seen = {}
        elif not old:
            seen = {}
        fresh[key] = {f'{i}:{p}': seen.get(f'{i}:{p}', e['ostime']) for i, d in now.items() for p in d}
    edge = NOW - 30 * 86400
    items = {i: [x for x in l if x[0] >= edge][-80:] for i, l in items.items()}
    save('track.json', fresh)
    save('sales.json', {'from': base.get('from', NOW), 'at': NOW, 'items': {i: l for i, l in items.items() if l}})
    return found


def moves(server, old, new):
    """Что изменилось на карте: дом ушёл на аукцион, освободился или сменил владельца. Ники не пишем."""
    was = {(x.get('kind'), x.get('id')): x for x in old}
    out = []
    for x in new:
        o = was.get((x.get('kind'), x.get('id')))
        if not o:
            continue
        a, b = (o.get('status'), bool(o.get('owner'))), (x.get('status'), bool(x.get('owner')))
        if a[0] != b[0]:
            what = 'auction' if b[0] == 'auction' else 'free' if b[0] == 'free' else 'bought'
        elif a[1] != b[1]:
            what = 'owner' if b[1] else 'free'
        elif o.get('owner') != x.get('owner') and b[0] != 'auction':
            what = 'owner'
        else:
            continue
        ev = {'t': NOW, 's': server, 'k': 'h' if x.get('kind') == 'house' else 'b', 'id': x.get('id'), 'w': what, 'x': x.get('x'), 'y': x.get('y')}
        if x.get('kind') != 'house' and x.get('name'):
            ev['n'] = x['name']
        for k, v in (('p', 'price'), ('e', 'endsAt')):
            if what == 'auction' and x.get(v):
                ev[k] = x[v]
            elif what == 'bought' and o.get(v):
                ev[k] = o[v]
        out.append(ev)
    # разом поменялась вся карта: это сбой сайта, а не новости
    return out if len(out) <= max(40, len(new) // 8) else []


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


def market(rows):
    """База цен по лавкам. base.json: предмет -> [продажа, скупка или 0, когда видели].

    Продажа - цена, которую держат хотя бы три лавки (разброс до 15%). Скупка - если её держат две.
    Одна лавка даёт один голос. Предмет пропал из лавок - прошлая цена остаётся на 60 дней.
    """
    votes = {}
    for e in rows:
        for i, side in enumerate(('sell', 'buy')):
            ids, pr, en = e.get('item_id_' + side) or [], e.get('price_' + side) or [], e.get('enchant_' + side) or []
            for k, (item, price) in enumerate(zip(ids, pr)):
                lvl = k < len(en) and isinstance(en[k], dict) and en[k].get('lvl')
                if item and price and price > 0 and not lvl:
                    d = votes.setdefault(str(item), ({}, {}, [0]))
                    no, best = e.get('lavka_number'), min if i == 0 else max
                    d[i][no] = best(d[i][no], price) if no in d[i] else price
                    d[2][0] = max(d[2][0], e.get('ostime') or 0)
    base = {k: v for k, v in load('base.json', {}).items() if v[2] >= NOW - 60 * 86400}
    for item, (sell, buy, at) in votes.items():
        s = sorted(sell.values())
        p = next((s[i + 1] for i in range(len(s) - 2) if s[i + 2] <= s[i] * 1.15), None)
        if not p:
            continue
        b = sorted(buy.values(), reverse=True)
        q = next((b[i] for i in range(len(b) - 1) if p * 0.5 <= b[i] <= p and b[i + 1] >= b[i] / 1.15), 0)
        base[item] = [int(p), int(q), int(at[0])]
    save('base.json', base)


def estate(ids):
    def run():
        n = got = 0
        for i in ids:
            body = get(f'{WIKI}map?server={i}')
            if len(json.loads(body).get('items') or []) < 10:
                raise RuntimeError(f'пустая карта {i}')
            old, new = load(f'map_{i}.json', {}).get('items') or [], json.loads(body)['items']
            ev = moves(i, old, new)
            if ev or not os.path.exists(f'{OUT}/estate.json'):
                log = [e for e in load('estate.json', []) if e['t'] >= NOW - 14 * 86400]
                save('estate.json', (log + ev)[-3000:])
            got += len(ev)
            save(f'map_{i}.json', body)
            n += 1
            time.sleep(GAP)
        return f'карт {n}, событий {got}'
    return run


def donate():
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
    job('maps', 1800, estate(sorted((i for i in range(1, 34) if i != MAIN), key=lambda i: load(f'map_{i}.json', {}).get('generatedAt') or '')[:3]))
state['at'] = NOW
save('status.json', json.dumps(state, ensure_ascii=False, indent=1))
