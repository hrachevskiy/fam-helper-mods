script_name('Server Time')
script_version('1.0-pf1')
-- Время сервера (идея Server Time by Kalashnikov). Рисуется поверх игры, поэтому не занимает
-- номера серверных надписей. Москва = UTC+3; если часы на ПК врут, поправка берётся из окна /time.

local sampev = require 'samp.events'
local opt = { date = false, left = false }
local optRaw
local function loadOptions()
    local f = io.open(getWorkingDirectory() .. '\\config\\PrideFamChat\\mods\\servertime.ini', 'rb')
    if not f then return end
    local raw = f:read('*a')
    f:close()
    if raw == optRaw then return end
    optRaw = raw
    for k, v in raw:gmatch('(%w+)=(%d)') do if opt[k] ~= nil then opt[k] = v == '1' end end
end

local shift = 0

function sampev.onShowDialog(id, style, title, b1, b2, text)
    if type(text) ~= 'string' then return end
    local clean = text:gsub('{%x%x%x%x%x%x}', '')
    local d, mo, y = clean:match('Сегодняшняя дата:%s*(%d+):(%d+):(%d+)')
    local h, mi, s = clean:match('Текущее время:%s*(%d+):(%d+):(%d+)')
    if not (d and h) then return end
    local utc = os.time()
    local as = function(t) return os.time({ year = t.year, month = t.month, day = t.day, hour = t.hour, min = t.min, sec = t.sec, isdst = false }) end
    local now = as(os.date('!*t', utc + 3 * 3600))
    local srv = as({ year = tonumber(y), month = tonumber(mo), day = tonumber(d), hour = tonumber(h), min = tonumber(mi), sec = tonumber(s) })
    if math.abs(srv - now) < 86400 then shift = srv - now end
end
SERVER_SHIFT = function() return shift end

function main()
    while not isSampAvailable() do wait(100) end
    local font = renderCreateFont('Arial', 12, 5)
    local small = renderCreateFont('Arial', 9, 5)
    local at = -10
    while true do
        wait(0)
        if os.clock() - at > 1 then at = os.clock() loadOptions() end
        if not isPauseMenuActive() then
            local sw, sh = getScreenResolution()
            local t = os.time() + 3 * 3600 + shift
            local text = os.date('!%H:%M:%S', t)
            local w = renderGetFontDrawTextLength(font, text)
            local x = opt.left and 24 or (sw - w) / 2
            renderFontDrawText(font, text, x, sh - 34, 0xFFF2C14E)
            if opt.date then renderFontDrawText(small, os.date('!%d.%m.%Y', t), x, sh - 50, 0xFFE1E1E1) end
        end
    end
end
