#!/usr/bin/env python3
"""Раз в день обновляет forum.json: ленту скриптов для Arizona RP с blast.hk.

Берём только то, что видно в открытых темах: название, автора, даты, просмотры, имена файлов, адреса скриншотов
и первую фразу описания. Сами файлы не скачиваем (robots.txt закрывает /attachments/), их человек берёт у автора.
Сайт отвечает 403/429 - останавливаемся и оставляем прошлую ленту.
"""
import html, json, os, re, sys, time, urllib.error, urllib.request

HOST = 'https://www.blast.hk'
UA = 'PrideFamHelper-Cloud (+https://github.com/hrachevskiy/fam-helper-mods)'
PAGES, NEW, PAUSE = 3, 25, 3
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'forum.json')
# читы, взломанные копии чужих скриптов и обходы в ленту не берём
BAD = re.compile(r'чит(?!а)|cheat|aim\b|аимбот|wall ?hack|\bwh\b|\besp\b|trigger|triggerbot|rapid|airbreak|god ?mode|\bgm\b|bypass|обход|spoof|взлом|cracked|crack\b|reversed|деобф|deobf|декомпил|fast ?brake|limit ?brake|car ?stop|мгновенн\w+ тормож|тормозн\w+ пут|click ?warp|телепорт|флуд|flood', re.I)
CAT = [('trade', r'лавк|маркет|market|цен[аы]|скуп|автобазар|аренд|прибыл|profit'), ('hud', r'\bhud\b|худ|диалог|dialog|карта|на экране'), ('inv', r'инвентар|invent|шкаф|склад|багажник'),
       ('auto', r'\bавто|\bauto|сбор|открыт'), ('chat', r'чат|chat|биндер|binder|пиар|реклам'), ('car', r'машин|автомоб|транспорт|\bcar'), ('look', r'скин|анимаци|аксессуар|аур|визуальн'),
       ('fix', r'фикс|fix|restore|возврат|почин|анти-?афк|antiafk|разблок|unlock'), ('help', r'')]


def get(url):
    r = urllib.request.Request(url, headers={'User-Agent': UA})
    with urllib.request.urlopen(r, timeout=40) as f:
        return f.read().decode('utf-8', 'replace')


def text(s):
    s = re.sub(r'(?s)<(script|style|template)\b.*?</\1>', ' ', s)
    return re.sub(r'\s+', ' ', html.unescape(re.sub(r'<[^>]+>', ' ', s)).replace('\u200b', '')).strip()


def num(s):
    m = re.match(r'([\d.,]+)\s*([KМM]?)', s.strip())
    return int(float(m[1].replace(',', '.')) * {'': 1, 'K': 1000, 'M': 1e6, 'М': 1e6}[m[2]]) if m else 0


def listing(page):
    out = []
    for b in re.split(r'(?=<div class="structItem structItem--thread)', page)[1:]:
        a = re.search(r'<a href="/threads/(?:[^"/]*\.)?(\d+)/"[^>]*data-tp-primary[^>]*>(.*?)</a>', b, re.S)
        if not a or '>Arizona<' not in b:
            continue
        dd = re.findall(r'<dd>(.*?)</dd>', b, re.S)
        ts = re.findall(r'data-time="(\d+)"', b)
        out.append(dict(id=int(a[1]), t=text(a[2]), a=html.unescape(re.search(r'data-author="([^"]*)"', b)[1]), r=num(dd[0]) if dd else 0, v=num(dd[1]) if len(dd) > 1 else 0,
                        d=int(ts[0]) if ts else 0, u=int(ts[-1]) if ts else 0))
    return out


def tidy(t):
    t = re.sub(r'[\U0001F000-\U0001FAFF\u2600-\u27BF\uFE0F]', '', t)
    t = re.sub(r'\[[^\]]{1,14}\]|\((?:Arizona|актуальн)[^)]*\)', '', t, flags=re.I)
    t = re.split(r'\s[|—–]\s| - ', t.strip(' |-—'))[0].strip()
    return t[:80] or 'Без названия'


def thread(page):
    p = page.find('message--post')
    q = page.find('message--post', p + 200)
    m = page[p:q if q > 0 else None]
    w = re.search(r'(?s)<div class="bbWrapper">(.*?)</article>', m)
    body = w[1] if w else ''
    files, shots = [], []
    att = re.search(r'(?s)<ul class="attachmentList">(.*?)</ul>', m)
    for f in re.split(r'(?=<li class="file)', att[1])[1:] if att else []:
        i, n = re.search(r'href="/attachments/(?:[^"/]*\.)?(\d+)/', f), re.search(r'class="file-name" title="([^"]*)"', f)
        s, im = re.search(r'class="file-meta">\s*([\d.,]+)\s*([KMG]?B)', f), re.search(r'<img[^>]+src="(/data/attachments/[^"]+)"', f)
        if im:
            shots.append(HOST + im[1])
        elif i and n and re.search(r'\.(lua|luac|zip|rar|7z)$', n[1], re.I):
            files.append(dict(id=int(i[1]), n=html.unescape(n[1]), s=(s[1].replace('.', ',') + ' ' + {'KB': 'КБ', 'MB': 'МБ', 'B': 'Б', 'GB': 'ГБ'}[s[2]]) if s else ''))
    for t in re.findall(r'<img[^>]*\bbbImage\b[^>]*>', body):
        a = dict(re.findall(r'([\w-]+)="([^"]*)"', t))
        u = html.unescape(a.get('data-url') or a.get('src') or '')
        u = HOST + u if u.startswith('/') else u
        if u.startswith('https://') and '?hash' not in u and u not in shots:
            shots.append(u)
    s = re.sub(r'^.{0,80}?(Описание|Что делает|Что это)\W*', '', text(body))
    if len(s) > 170:
        s = re.sub(r'\s\S*$', '', s[:170]) + '…'
    return files[:6], shots[:5], s


def main():
    old = json.load(open(OUT, encoding='utf-8'))
    have, fresh, seen = {x['id']: x for x in old['list']}, 0, []
    try:
        for n in range(1, PAGES + 1):
            seen += listing(get(f'{HOST}/forums/107/{"page-%d" % n if n > 1 else ""}?prefix_id[0]=148'))
            time.sleep(PAUSE)
        if not seen:
            sys.exit('темы не нашлись: сайт поменял разметку или просит проверку, лента не тронута')
        for x in seen:
            o = have.get(x['id'])
            if o:                                                      # описание уже есть: обновляем только цифры
                moved = x['u'] > o['u']
                o.update(u=x['u'], v=x['v'], r=x['r'])
                if not moved:
                    continue
            elif BAD.search(x['t']):
                continue
            if fresh >= NEW:
                continue
            files, shots, s = thread(get(f'{HOST}/threads/{x["id"]}/'))
            fresh += 1
            time.sleep(PAUSE)
            if not files or (not o and BAD.search(s)):
                continue
            if o:
                o['files'], o['shots'] = files, shots or o['shots']
            else:
                k = x['t'] + ' ' + s
                have[x['id']] = dict(id=x['id'], cat=next(c for c, r in CAT if re.search(r, k, re.I)), t=tidy(x['t']), a=x['a'], d=x['d'], u=x['u'], v=x['v'], r=x['r'], files=files, shots=shots, s=s)
    except urllib.error.HTTPError as e:
        if e.code in (403, 429, 503):
            print('сайт просит подождать:', e.code)
        else:
            raise
    old['list'] = sorted(have.values(), key=lambda x: -x['u'])[:300]
    old['at'] = int(time.time())
    json.dump(old, open(OUT, 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':'))
    print('в ленте', len(old['list']), 'прочитано тем', fresh)


if __name__ == '__main__':
    main()
