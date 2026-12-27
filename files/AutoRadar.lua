script_name('Auto Radar')
script_author('hrachevskiy')
script_version('1.0')
-- Радар автобазара для Fam Helper. Идея - ABarz (pechkin), код написан заново.
-- Делает одно: выставили машину - карточка на экране, большая красная метка над табличкой
-- и строка в чат с ценой, ТТ и средней.
-- Ничего не опрашивает: слушает только таблички (модель 15256), которые присылает сервер.
-- Машины, что уже стояли, когда ты зашёл в салон, запоминаются молча.

require 'lib.moonloader'
local ffi = require 'ffi'
local imgui = require 'mimgui'
local ev = require 'lib.samp.events'
local encoding = require 'encoding'
encoding.default = 'CP1251'
local u8 = encoding.UTF8
local function cp(s) return u8:decode(s) end
local V2 = imgui.ImVec2

local SIGN = 15256          -- табличка у машины на автобазаре
local ARROW = 19605         -- красная метка
local SCALE = 3             -- во сколько раз метка больше обычной
local MARK_TIME = 20        -- сколько секунд висит метка
local CARD_TIME = 10        -- сколько секунд висит карточка
local QUIET = 6             -- секунд тишины после входа в салон
local SOUND = 1052
local WORK = getWorkingDirectory()
local CFG = WORK .. '\\config\\PrideFamChat\\'

-- ================================================================ НАСТРОЙКИ (галочки в меню хелпера)
local opt = { card = true, chat = true, mark = true, sound = true, cheap = false, tt = false }
local optRaw
local function readFile(p)
    local f = io.open(p, 'rb')
    if not f then return nil end
    local s = f:read('*a')
    f:close()
    return s
end
local function loadOptions()
    local raw = readFile(CFG .. 'mods\\radar.ini')
    if not raw or raw == optRaw then return end
    optRaw = raw
    for k, v in raw:gmatch('(%w+)=(%d)') do if opt[k] ~= nil then opt[k] = v == '1' end end
end

-- ================================================================ СРЕДНИЕ ЦЕНЫ (скан автобазара из Fam Helper)
-- В названиях встречаются похожие буквы двух алфавитов («C5 СEO»), поэтому сравниваем по виду.
local LOOK = { ['а'] = 'a', ['в'] = 'b', ['е'] = 'e', ['к'] = 'k', ['м'] = 'm', ['н'] = 'h', ['о'] = 'o', ['р'] = 'p', ['с'] = 'c', ['т'] = 't', ['у'] = 'y', ['х'] = 'x' }
local UPPER = {}
do
    local up, lo = 'АБВГДЕЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯ', 'абвгдежзийклмнопрстуфхцчшщъыьэюя'
    for i = 1, #up, 2 do UPPER[up:sub(i, i + 1)] = lo:sub(i, i + 1) end
end
local function fold(s)
    s = tostring(s or ''):lower():gsub('[\208\209][\128-\191]', function(c)
        c = UPPER[c] or c
        return LOOK[c] or c
    end)
    s = s:gsub('mercedes%-benz', 'mercedes'):gsub('mercedes benz', 'mercedes')
    s = s:gsub('«', ' '):gsub('»', ' '):gsub('[%.,:;%-_/%(%)%[%]"]+', ' '):gsub('%s+', ' ')
    return (s:gsub('^ ', ''):gsub(' $', ''))
end

local base, baseAt = {}, -100
local function loadBase()
    if os.clock() - baseAt < 10 then return end
    baseAt = os.clock()
    local raw = readFile(CFG .. 'auto_market_prices.tsv') or readFile(WORK .. '\\lib\\pride_fam\\base\\auto_market_prices.tsv')
    if not raw then return end
    base = {}
    for line in raw:gmatch('[^\r\n]+') do
        local name, price, t = line:match('^([^\t]+)\t(%d+)\t(%d+)')
        price = tonumber(price)
        if price and price > 0 then
            local n = u8(name)
            base[fold(n)] = { name = n, price = price, t = tonumber(t) or 0 }
        end
    end
end
-- Точное имя, иначе самое длинное имя из базы, с которого начинается название («S600 W124» - это «S600»).
-- Наоборот не подставляем: «BMW M3» и «BMW M3 GTR» - разные машины.
local function average(model)
    loadBase()
    local k = fold(model)
    if base[k] then return base[k], true end
    local tight = k:gsub(' ', '')
    for bk, e in pairs(base) do if bk:gsub(' ', '') == tight then return e, true end end
    local best, len
    for bk, e in pairs(base) do
        if #bk >= 4 and k:sub(1, #bk + 1) == bk .. ' ' and (not len or #bk > len) then best, len = e, #bk end
    end
    return best, false
end

-- ================================================================ ТАБЛИЧКА
local function dots(n)
    local s = tostring(math.floor(math.abs(tonumber(n) or 0)))
    return (s:reverse():gsub('(%d%d%d)', '%1.'):reverse():gsub('^%.', ''))
end
local function short(n)
    n = math.abs(n)
    local function f(x) return (('%.1f'):format(x):gsub('%.0$', '')) end
    if n >= 1e9 then return f(n / 1e9) .. 'ккк' end
    if n >= 1e6 then return f(n / 1e6) .. 'кк' end
    if n >= 1e3 then return f(n / 1e3) .. 'к' end
    return tostring(n)
end

-- «$1.234.567», «:CASH:1.234.567», «1.5кк», «120 млн»
local function money(s)
    s = s:gsub(':%u+:', ' ')
    local num, tail = s:match('(%d[%d%., ]*)(.*)$')
    if not num then return nil end
    num = num:gsub('[%., ]+$', '')
    tail = fold(tail):match('^%s*([^%s%d%$]+)') or ''
    local mul = ({ ['kkk'] = 1e9, ['млрд'] = 1e9, ['mлpд'] = 1e9, ['kk'] = 1e6, ['mлh'] = 1e6, ['mln'] = 1e6, ['k'] = 1e3, ['tыc'] = 1e3 })[tail]
    if mul and num:match('^%d+[%.,]%d%d?$') then return math.floor(tonumber((num:gsub(',', '.'))) * mul + 0.5) end
    local n = tonumber((num:gsub('%D', '')))
    return n and math.floor(n * (mul or 1)) or nil
end

local SKIP = { 'Владел', 'Продавец', 'Пробег', 'Состояние', ' км', 'ID:', 'id:', 'Twin', 'TWIN', 'twin' }
local function skipLine(l) for _, w in ipairs(SKIP) do if l:find(w, 1, true) then return true end end return l:match('^до ') ~= nil end
local function goodModel(s)
    if not s or #s < 2 or #s > 60 or s:find('***', 1, true) then return false end
    if s:match('^%[?%d+%]?$') or s:match('^%w+_[%w_]+$') or skipLine(s) then return false end
    if s:match('^[^%s]*:%s') and s:find('Цена', 1, true) then return false end
    for _, w in ipairs({ 'Продажа', 'Аукцион', 'Ставка', 'ставка', 'Цена', 'Стоимость', 'Свободн' }) do if s:find(w, 1, true) then return false end end
    return s:find('[%a\208\209]') ~= nil
end

local function parse(raw)
    local text = u8(raw):gsub('{%x%x%x%x%x%x}', ''):gsub('~[nN]~', '\n'):gsub('\\n', '\n'):gsub('~%a~', ''):gsub('\194\160', ' ')
    local L = {}
    for l in text:gmatch('[^\r\n]+') do
        l = l:gsub('^%s+', ''):gsub('%s+$', '')
        if l ~= '' then L[#L + 1] = l end
    end
    if #L < 2 or L[1]:find('Аукцион', 1, true) then return nil end
    local i = 1
    if L[1]:find('Продажа транспорта', 1, true) or L[1]:find('Автомобиль №', 1, true) then i = 2 end
    local lot = { model = L[i] }
    if not goodModel(lot.model) then return nil end
    for _, l in ipairs(L) do
        local p = l:match('^Цена[^:]*:%s*(.+)$') or l:match('^Стоимость[^:]*:%s*(.+)$')
        if p then lot.price = money(p); break end
    end
    if not lot.price then
        for j = i + 1, math.min(#L, i + 3) do
            if not skipLine(L[j]) then
                lot.price = money(L[j])
                break
            end
        end
    end
    if not lot.price or lot.price < 5001 then return nil end
    lot.vc = text:find('VC%$') ~= nil or text:find(':CASHV:', 1, true) ~= nil
    local low = text:lower()
    lot.tt = low:find('twin turbo', 1, true) ~= nil or low:find('twinturbo', 1, true) ~= nil
    lot.owner = (text:match('Владелец%s*:%s*([^\n]+)') or text:match('Продавец%s*:%s*([^\n]+)') or ''):gsub('%[%d+%]', ''):gsub('%s+', '')
    lot.token = fold(lot.model) .. '/' .. lot.price .. '/' .. tostring(lot.tt)
    return lot
end

-- если сервер поменяет вид таблички, по этому файлу видно, что именно пришло
local logged, seenLog = 0, {}
local function logUnknown(raw)
    if logged >= 40 or seenLog[raw] then return end
    logged, seenLog[raw] = logged + 1, true
    local f = io.open(CFG .. 'mods\\radar_log.txt', logged == 1 and 'wb' or 'ab')
    if f then f:write(u8(raw):gsub('\n', ' | '), '\r\n'); f:close() end
end

-- ================================================================ КРАСНАЯ МЕТКА
local marks, modelReady = {}, false
local lift = 2.4
local function ensureModel()
    if modelReady then return true end
    requestModel(ARROW)
    if hasModelLoaded(ARROW) then
        modelReady = true
        -- метка растёт в обе стороны: поднимаем её, чтобы не закрыла табличку
        local ok, _, _, z1 = pcall(getModelDimensions, ARROW)
        if ok and type(z1) == 'number' and z1 < 0 and z1 > -3 then lift = 1.2 - z1 * (SCALE - 1) end
    end
    return modelReady
end
local function unmark(id)
    local m = marks[id]
    if not m then return end
    if m.obj and doesObjectExist(m.obj) then deleteObject(m.obj) end
    marks[id] = nil
end
local function unmarkAll() for id in pairs(marks) do unmark(id) end end
local function mark(id, x, y, z)
    if not x then return end
    unmark(id)
    local n, oldest = 0, nil
    for k, m in pairs(marks) do n = n + 1; if not oldest or m.t < marks[oldest].t then oldest = k end end
    if n >= 5 then unmark(oldest) end
    marks[id] = { t = os.clock(), x = x, y = y, z = z }
end
local function pumpMarks()
    if next(marks) == nil then return false end
    local now = os.clock()
    for id, m in pairs(marks) do
        if now - m.t > MARK_TIME then unmark(id)
        elseif not m.obj then
            if ensureModel() then
                local o = createObject(ARROW, m.x, m.y, m.z + lift)
                if o and doesObjectExist(o) then
                    m.obj = o
                    pcall(setObjectCollision, o, false)
                    pcall(setObjectScale, o, SCALE)
                else marks[id] = nil end
            end
        elseif doesObjectExist(m.obj) then setObjectHeading(m.obj, (now * 90) % 360)
        else marks[id] = nil end
    end
    return true
end

-- ================================================================ НОВАЯ МАШИНА
local cards = {}
local function chatLine(s) sampAddChatMessage(cp(s:gsub('%%', '')), 0xF3C65A) end
local function announce(id, lot, o)
    local avg, exact = nil, true
    if not lot.vc then avg, exact = average(lot.model) end
    local cur = lot.vc and 'VC$' or '$'
    local diff = avg and lot.price - avg.price or nil
    if opt.tt and not lot.tt then return end
    if opt.cheap and not (diff and diff < 0) then return end

    if opt.sound then
        local ok, x, y, z = pcall(getCharCoordinates, PLAYER_PED)
        if ok and x then pcall(addOneOffSound, x, y, z, SOUND) end
    end
    if opt.mark then mark(id, o.x, o.y, o.z) end
    if opt.card then
        table.insert(cards, 1, { lot = lot, avg = avg, exact = exact, diff = diff, cur = cur, t = os.clock() })
        while #cards > 4 do table.remove(cards) end
    end
    if opt.chat then
        -- строка чата вмещает 144 символа, поэтому средняя идёт второй строкой
        chatLine('[Автобазар] {FFFFFF}На продаже: {F3C65A}' .. lot.model .. '{FFFFFF} за ' .. dots(lot.price) .. cur
            .. (lot.tt and ' {FF69B4}ТТ' or ' {A0A0A0}не ТТ'))
        if avg then
            local how = diff == 0 and '{FFFFFF}ровно по средней'
                or (diff < 0 and '{4AD590}дешевле на ' or '{F8666B}дороже на ') .. dots(diff) .. '$'
            chatLine('[Автобазар] {FFFFFF}Средняя' .. (exact and '' or ' (' .. avg.name .. ')') .. ': ' .. dots(avg.price) .. '$, ' .. how)
        elseif not lot.vc then
            chatLine('[Автобазар] {A0A0A0}Средней цены этой машины в базе нет')
        end
    end
end

-- ================================================================ ТАБЛИЧКИ: ЧТО НОВОЕ, А ЧТО УЖЕ СТОЯЛО
local signs, spots, queue = {}, {}, {}
local signCount, quietUntil, far, lastInt = 0, 0, 0, -1
local px, py, pz, movedAt = 0, 0, 0, -100

local function push(e) e.t = os.clock(); queue[#queue + 1] = e end
local function spotKey(o) return ('%d:%d:%d'):format(math.floor(o.x * 2 + 0.5), math.floor(o.y * 2 + 0.5), math.floor(o.z + 0.5)) end
local function dist(o) return math.sqrt((o.x - px) ^ 2 + (o.y - py) ^ 2 + (o.z - pz) ^ 2) end

-- табличка, которую создали до запуска скрипта
local function findSign(id)
    local ok, h = pcall(sampGetObjectHandleBySampId, id)
    if not ok or type(h) ~= 'number' or h <= 0 or not doesObjectExist(h) or getObjectModel(h) ~= SIGN then return nil end
    local okC, a, x, y, z = pcall(getObjectCoordinates, h)
    if not okC then return nil end
    if type(a) == 'number' then x, y, z = a, x, y end
    if not z then return nil end
    return { x = x, y = y, z = z, born = -100, slots = {} }
end

local function onText(id, slot, raw, t)
    local o = signs[id]
    if not o then
        o = findSign(id)
        if not o then return end
        signs[id] = o
        signCount = signCount + 1
    end
    local key = spotKey(o)
    local lot = not raw:match('^%s*$') and parse(raw) or nil
    if not lot then
        if o.lotSlot == slot then o.lotSlot = nil; spots[key] = 'пусто'; unmark(id)
        elseif raw:match('^%s*$') then spots[key] = spots[key] or 'пусто'
        else logUnknown(raw) end
        return
    end
    o.lotSlot = slot
    local before = spots[key]
    spots[key] = lot.token
    if before == lot.token or t < quietUntil then return end
    -- табличка только что подгрузилась на краю видимости, пока ты идёшь: машина стояла и раньше
    if before == nil and t - o.born < 1.5 and o.edge then return end
    local ok, pid = sampGetPlayerIdByCharHandle(PLAYER_PED)
    if ok and lot.owner ~= '' and lot.owner == sampGetPlayerNickname(pid) then return end
    announce(id, lot, o)
end

local function pumpQueue()
    if #queue == 0 then return end
    local q = queue
    queue = {}
    for _, e in ipairs(q) do
        if e.k == 'new' then
            if signCount == 0 then quietUntil = math.max(quietUntil, e.t + QUIET) end
            if not signs[e.id] then signCount = signCount + 1 end
            local o = { x = e.x, y = e.y, z = e.z, born = e.t, slots = {} }
            local d = dist(o)
            far = math.max(far, d)
            o.edge = d > far - 15 and os.clock() - movedAt < 4
            signs[e.id] = o
        elseif e.k == 'gone' then
            if signs[e.id] then signs[e.id] = nil; signCount = math.max(0, signCount - 1); unmark(e.id) end
        elseif e.k == 'move' then
            local o = signs[e.id]
            if o then o.x, o.y, o.z = e.x, e.y, e.z end
        elseif e.k == 'text' then onText(e.id, e.slot, e.text, e.t)
        elseif e.k == 'reset' then signs, spots, signCount, far = {}, {}, 0, 0; unmarkAll() end
    end
end

-- в обработчиках только копируем данные, работа идёт в основном цикле
function ev.onCreateObject(id, d)
    if type(d) ~= 'table' or d.modelId ~= SIGN or not d.position then return end
    push({ k = 'new', id = id, x = d.position.x, y = d.position.y, z = d.position.z })
    for _, m in ipairs(d.materialText or d.materials_text or {}) do
        if type(m.text) == 'string' then push({ k = 'text', id = id, slot = m.materialId or 0, text = m.text }) end
    end
end
function ev.onSetObjectMaterialText(id, d)
    if type(d) == 'table' and type(d.text) == 'string' then push({ k = 'text', id = id, slot = d.materialId or 0, text = d.text }) end
end
function ev.onDestroyObject(id) push({ k = 'gone', id = id }) end
function ev.onSetObjectPosition(id, p) if p then push({ k = 'move', id = id, x = p.x, y = p.y, z = p.z }) end end
function ev.onConnectionLost() push({ k = 'reset' }) end
function ev.onConnectionClosed() push({ k = 'reset' }) end

-- ================================================================ КАРТОЧКА
local THEMES = { { 0.953, 0.776, 0.353 }, { 0.690, 0.560, 1.000 }, { 0.330, 0.760, 1.000 }, { 0.330, 0.900, 0.640 }, { 1.000, 0.430, 0.450 } }
local C = { bg = { 0.055, 0.058, 0.066 }, surf = { 0.118, 0.123, 0.138 }, line = { 0.180, 0.186, 0.206 }, text = { 0.953, 0.937, 0.910 }, text2 = { 0.655, 0.635, 0.604 },
    good = { 0.290, 0.835, 0.565 }, bad = { 0.973, 0.400, 0.420 }, dark = { 0.10, 0.07, 0.02 }, pink = { 1.0, 0.45, 0.72 } }
local accent = THEMES[1]
do
    local ui = ((readFile(CFG .. 'settings.ini') or '') .. '\n['):match('%[ui%](.-)\n%s*%[') or ''
    accent = THEMES[tonumber(ui:match('theme%s*=%s*(%d+)') or 1)] or THEMES[1]
end
local ICON = { car = '\239\134\185', down = '\239\129\163', up = '\239\129\162', tag = '\239\128\171' }
local F, iconsOn = {}, false
local function u32(c, a)
    return math.floor((a or 1) * 255 + 0.5) * 16777216 + math.floor(c[3] * 255 + 0.5) * 65536 + math.floor(c[2] * 255 + 0.5) * 256 + math.floor(c[1] * 255 + 0.5)
end

imgui.OnInitialize(function()
    local io = imgui.GetIO()
    io.IniFilename = nil
    local dir = getFolderPath(0x14)
    local function pick(l) for _, n in ipairs(l) do if doesFileExist(dir .. '\\' .. n) then return dir .. '\\' .. n end end end
    local semi, bold = pick({ 'seguisb.ttf', 'segoeuib.ttf', 'trebucbd.ttf' }), pick({ 'segoeuib.ttf', 'seguisb.ttf', 'trebucbd.ttf' })
    if not (semi and bold) then return end
    local b = imgui.ImFontGlyphRangesBuilder()
    b:AddRanges(io.Fonts:GetGlyphRangesCyrillic())
    b:AddText('•№≈')
    F.ranges = imgui.ImVector_ImWchar()
    b:BuildRanges(F.ranges)
    local b85 = (readFile(WORK .. '\\lib\\fAwesome6_solid.lua') or ''):match('FONT_BASE85 = "([^"]+)"')
    if b85 then
        local ib = imgui.ImFontGlyphRangesBuilder()
        for _, v in pairs(ICON) do ib:AddText(v) end
        F.icons = imgui.ImVector_ImWchar()
        ib:BuildRanges(F.icons)
        iconsOn = true
    end
    local function add(file, size)
        local f = io.Fonts:AddFontFromFileTTF(file, size, nil, F.ranges[0].Data)
        if b85 then
            local cfg = imgui.ImFontConfig()
            cfg.MergeMode = true
            cfg.PixelSnapH = true
            io.Fonts:AddFontFromMemoryCompressedBase85TTF(b85, math.floor(size * 0.9), cfg, F.icons[0].Data)
        end
        return f
    end
    F.small, F.bold, F.big, F.icon = add(semi, 14), add(bold, 18), add(bold, 25), add(semi, 22)
end)

local function width(s, f)
    if f then imgui.PushFont(f) end
    local w = imgui.CalcTextSize(s).x
    if f then imgui.PopFont() end
    return w
end
local function fit(s, w, f)
    if width(s, f) <= w then return s end
    while #s > 1 and width(s .. '...', f) > w do s = s:gsub('[%z\1-\127\192-\255][\128-\191]*$', '') end
    return s .. '...'
end

local FL = imgui.WindowFlags
local frame = imgui.OnFrame(function() return #cards > 0 and not isPauseMenuActive() end, function(self)
    self.HideCursor = true
    local now = os.clock()
    for i = #cards, 1, -1 do if now - cards[i].t > CARD_TIME then table.remove(cards, i) end end
    local dsp = imgui.GetIO().DisplaySize
    imgui.SetNextWindowPos(V2(0, 0), imgui.Cond.Always)
    imgui.SetNextWindowSize(V2(dsp.x, dsp.y), imgui.Cond.Always)
    imgui.Begin('##autoradar', nil, FL.NoTitleBar + FL.NoResize + FL.NoMove + FL.NoInputs + FL.NoFocusOnAppearing
        + FL.NoBringToFrontOnFocus + FL.NoSavedSettings + FL.NoBackground + FL.NoScrollbar)
    local dl = imgui.GetWindowDrawList()
    local W, H = 390, 128
    local y = math.floor(dsp.y * 0.30)
    local function txt(x, yy, s, c, f, a) dl:AddTextFontPtr(f or imgui.GetFont(), f and f.FontSize or imgui.GetFontSize(), V2(x, yy), u32(c, a), s) end
    for _, c in ipairs(cards) do
        local age = now - c.t
        local k = math.min(1, age / 0.25)
        local a = k * (age > CARD_TIME - 0.5 and math.max(0, (CARD_TIME - age) / 0.5) or 1)
        local x = dsp.x - W - 18 + (1 - k) * 60
        local col = c.diff and (c.diff < 0 and C.good or (c.diff > 0 and C.bad)) or accent
        for i = 1, 5 do dl:AddRectFilled(V2(x - i * 2, y - i * 2), V2(x + W + i * 2, y + H + i * 2), u32({ 0, 0, 0 }, 0.07 * a), 14 + i * 2) end
        dl:AddRectFilled(V2(x, y), V2(x + W, y + H), u32(C.bg, 0.96 * a), 14)
        dl:AddRect(V2(x, y), V2(x + W, y + H), u32(accent, 0.45 * a), 14, 15, 1)
        -- значок
        dl:AddRectFilled(V2(x + 14, y + 14), V2(x + 58, y + 58), u32(accent, a), 13)
        if iconsOn then local iw = width(ICON.car, F.icon); txt(x + 36 - iw / 2, y + 25, ICON.car, C.dark, F.icon, a) end
        -- модель и цена
        txt(x + 70, y + 11, fit(c.lot.model, W - 150, F.bold), C.text, F.bold, a)
        txt(x + 70, y + 32, dots(c.lot.price) .. ' ' .. c.cur, accent, F.big, a)
        -- ТТ / не ТТ
        local tt, tc = c.lot.tt and 'ТТ' or 'не ТТ', c.lot.tt and C.pink or C.text2
        local tw = width(tt, F.small) + 18
        dl:AddRectFilled(V2(x + W - 14 - tw, y + 12), V2(x + W - 14, y + 34), u32(tc, 0.16 * a), 11)
        txt(x + W - 5 - tw, y + 15, tt, tc, F.small, a)
        -- средняя
        dl:AddLine(V2(x + 14, y + 70), V2(x + W - 14, y + 70), u32(C.line, a), 1)
        if c.avg then
            txt(x + 16, y + 78, fit('Средняя' .. (c.exact and '' or ' (' .. c.avg.name .. ')') .. ': ' .. dots(c.avg.price) .. ' $', W - 32, F.small), C.text2, F.small, a)
            local pct = math.min(999, math.floor(math.abs(c.diff) / c.avg.price * 100 + 0.5))
            local s = c.diff == 0 and 'Ровно по средней' or ((c.diff < 0 and 'Дешевле на ' or 'Дороже на ') .. short(c.diff) .. ' (' .. pct .. '%)')
            local ix = 0
            if iconsOn and c.diff ~= 0 then txt(x + 16, y + 98, c.diff < 0 and ICON.down or ICON.up, col, F.small, a); ix = 18 end
            txt(x + 16 + ix, y + 97, s, col, F.small, a)
        else
            txt(x + 16, y + 78, c.lot.vc and 'Vice City: средние цены не считаются' or 'Средней цены в базе нет', C.text2, F.small, a)
            if not c.lot.vc then txt(x + 16, y + 97, 'Обнови скан автобазара в разделе «Цены»', C.text2, F.small, 0.8 * a) end
        end
        dl:AddRectFilled(V2(x + 14, y + H - 5), V2(x + 14 + (W - 28) * math.max(0, 1 - age / CARD_TIME), y + H - 3), u32(accent, 0.6 * a), 1)
        y = y + (H + 12) * k
    end
    imgui.End()
end)

-- ================================================================ ЦИКЛ
function main()
    while not isSampAvailable() do wait(100) end
    loadOptions()
    -- скрипт включили уже внутри салона: то, что стоит, не считаем новым
    quietUntil = os.clock() + QUIET
    local nextOpt = 0
    while true do
        local now = os.clock()
        if now >= nextOpt then nextOpt = now + 2; loadOptions() end
        local int = getActiveInterior()
        if int ~= lastInt then lastInt = int; quietUntil = now + QUIET; far = 0; unmarkAll() end
        if signCount > 0 or #queue > 0 then
            local x, y, z = getCharCoordinates(PLAYER_PED)
            if math.abs(x - px) + math.abs(y - py) > 0.3 then movedAt = now end
            px, py, pz = x, y, z
            local ok, err = pcall(pumpQueue)
            if not ok then print('[Auto Radar] ' .. tostring(err)) end
        end
        wait(pumpMarks() and 0 or 50)
    end
end

function onScriptTerminate(scr, quitGame)
    if scr == thisScript() and not quitGame then
        pcall(unmarkAll)
        if modelReady then pcall(markModelAsNoLongerNeeded, ARROW) end
    end
end
