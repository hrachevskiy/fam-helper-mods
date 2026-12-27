script_name('Chat Calculator')
script_author('hrachevskiy, идея Adrian G.')
script_version('1.0-pf1')
-- Калькулятор в строке чата. Написан заново для Fam Helper: не нужны старый imgui и отдельные
-- шрифты, пример считает свой разбор (без load), понимает 5кк, 300к и проценты.

local imgui = require 'mimgui'

-- к = тысяча, кк = миллион, ккк = миллиард (и латинские k)
local function number(s, p)
    local a, b = s:find('^%d[%d ]*%.?%d*', p)
    if not a then a, b = s:find('^%.%d+', p) end
    if not a then return nil end
    local v = tonumber((s:sub(a, b):gsub(' ', '')))
    if not v then return nil end
    p = b + 1
    local k = s:match('^k+', p)
    if k then
        if #k > 3 then return nil end
        v, p = v * 1000 ^ #k, p + #k
    end
    return v, p
end
local function skip(s, p) return s:find('%S', p) or #s + 1 end

local expr
local function atom(s, p, depth)
    if depth > 40 then return nil end
    p = skip(s, p)
    local c = s:sub(p, p)
    local v
    if c == '-' or c == '+' then
        v, p = atom(s, p + 1, depth + 1)
        if not v then return nil end
        return c == '-' and -v or v, p
    elseif c == '(' then
        v, p = expr(s, p + 1, depth + 1)
        if not v then return nil end
        p = skip(s, p)
        if s:sub(p, p) ~= ')' then return nil end
        p = p + 1
    else
        v, p = number(s, p)
        if not v then return nil end
    end
    p = skip(s, p)
    if s:sub(p, p) == '^' then
        local e
        e, p = atom(s, p + 1, depth + 1)
        if not e then return nil end
        return v ^ e, p
    end
    return v, p
end
-- 250 * 30% = 75, 250 + 10% = 275
local function percent(s, p)
    p = skip(s, p)
    if s:sub(p, p) == '%' then return true, p + 1 end
    return false, p
end
local function term(s, p, depth)
    local v, pc
    v, p = atom(s, p, depth)
    if not v then return nil end
    pc, p = percent(s, p)
    local only = pc
    if pc then v = v / 100 end
    while true do
        p = skip(s, p)
        local c = s:sub(p, p)
        if c ~= '*' and c ~= '/' then return v, p, only end
        only = false
        local r
        r, p = atom(s, p + 1, depth)
        if not r then return nil end
        pc, p = percent(s, p)
        if pc then r = r / 100 end
        if c == '*' then v = v * r else v = v / r end
    end
end
function expr(s, p, depth)
    local v
    v, p = term(s, p, depth or 0)
    if not v then return nil end
    while true do
        p = skip(s, p)
        local c = s:sub(p, p)
        if c ~= '+' and c ~= '-' then return v, p end
        local r, pc
        r, p, pc = term(s, p + 1, depth or 0)
        if not r then return nil end
        if pc then r = v * r end
        if c == '+' then v = v + r else v = v - r end
    end
end

local function solve(text)
    if #text > 120 or not text:find('%d') then return nil end
    -- русские «к» и запятая приводятся к одному виду
    local s = text:gsub('[\234\202K]', 'k'):gsub(',', '.')
    if s:find('[^%d%s%.k%+%-%*/%^%%%(%)]') then return nil end
    if not s:gsub('^%s*[%+%-]', ''):find('[%+%-%*/%^%%]') then return nil end
    local v, p = expr(s, 1, 0)
    if not v or skip(s, p) <= #s then return nil end
    if v ~= v or v == math.huge or v == -math.huge or math.abs(v) > 1e15 then return nil end
    return v
end

local function plain(v)
    v = math.floor(v * 100 + 0.5) / 100
    local s = ('%.2f'):format(v):gsub('0+$', ''):gsub('%.$', '')
    return s == '-0' and '0' or s
end
local function pretty(v)
    local s = plain(v)
    local sign, int, frac = s:match('^(%-?)(%d+)(%.?%d*)$')
    int = int:reverse():gsub('(%d%d%d)', '%1 '):reverse():gsub('^ ', '')
    return sign .. int .. frac
end
CHAT_CALC = { solve = solve, plain = plain, pretty = pretty }

local last, value, dead = nil, nil, false

function main()
    while not isSampAvailable() do wait(100) end
    while true do
        wait(50)
        if sampIsChatInputActive() then
            local text = sampGetChatInputText() or ''
            if text ~= last then last, value = text, solve(text) end
        else
            last, value = nil, nil
        end
    end
end

imgui.OnInitialize(function() imgui.GetIO().IniFilename = nil end)

imgui.OnFrame(function() return value ~= nil and not dead and not isPauseMenuActive() end, function(self)
    self.HideCursor = true   -- в открытом чате курсор уже есть
    local x, y = 30, 400
    pcall(function()
        local input = getStructElement(sampGetInputInfoPtr(), 0x8, 4)
        x, y = getStructElement(input, 0x8, 4), getStructElement(input, 0xC, 4) + 100
    end)
    local _, sh = getScreenResolution()
    imgui.SetNextWindowPos(imgui.ImVec2(x, math.max(10, math.min(y, sh - 60))), imgui.Cond.Always)
    imgui.PushStyleVarFloat(imgui.StyleVar.WindowRounding, 10)
    imgui.PushStyleVarFloat(imgui.StyleVar.FrameRounding, 7)
    imgui.PushStyleVarFloat(imgui.StyleVar.WindowBorderSize, 0)
    imgui.PushStyleVarVec2(imgui.StyleVar.WindowPadding, imgui.ImVec2(12, 9))
    imgui.PushStyleColor(imgui.Col.WindowBg, imgui.ImVec4(0.07, 0.07, 0.09, 0.95))
    imgui.PushStyleColor(imgui.Col.Text, imgui.ImVec4(0.96, 0.96, 0.97, 1))
    imgui.PushStyleColor(imgui.Col.Button, imgui.ImVec4(1, 1, 1, 0.09))
    imgui.PushStyleColor(imgui.Col.ButtonHovered, imgui.ImVec4(1, 1, 1, 0.17))
    imgui.PushStyleColor(imgui.Col.ButtonActive, imgui.ImVec4(1, 1, 1, 0.25))
    imgui.Begin('##pfcalc', nil, imgui.WindowFlags.NoDecoration + imgui.WindowFlags.AlwaysAutoResize
        + imgui.WindowFlags.NoMove + imgui.WindowFlags.NoSavedSettings + imgui.WindowFlags.NoFocusOnAppearing)
    imgui.AlignTextToFramePadding()
    imgui.TextColored(imgui.ImVec4(0.95, 0.76, 0.31, 1), '= ' .. pretty(value))
    imgui.SameLine(0, 14)
    local v = value
    if imgui.Button('В чат') then sampSetChatInputText(pretty(v)) end
    imgui.SameLine(0, 6)
    if imgui.Button('Копировать') then setClipboardText(plain(v)) end
    imgui.End()
    imgui.PopStyleColor(5)
    imgui.PopStyleVar(4)
end)
