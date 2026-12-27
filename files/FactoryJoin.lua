script_name('Factory Auto Join')
script_version('1.0-pf1')
-- Авто-коннект к МП «Фабрика желаний». Правки для Fam Helper: включается и выключается галочкой в меню
-- (в исходнике команда /fj ничего не выключала), заявки не чаще 4 раз в секунду, позиция чтения
-- пакета возвращается на место, чтобы не мешать другим скриптам.

local NAME = '"name":%s*"Фабрика [Жж]еланий"'
local PAUSE = 0.25
local sentAt, told = -10, false

local function join()
    local text = 'eventPass.event.eventButton|1'
    local bs = raknetNewBitStream()
    raknetBitStreamWriteInt8(bs, 220)
    raknetBitStreamWriteInt8(bs, 18)
    raknetBitStreamWriteInt16(bs, #text)
    raknetBitStreamWriteString(bs, text)
    raknetBitStreamWriteInt32(bs, 0)
    raknetSendBitStream(bs)
    raknetDeleteBitStream(bs)
end

local function read(bs)
    raknetBitStreamResetReadPointer(bs)
    raknetBitStreamIgnoreBits(bs, 8)
    local text
    if raknetBitStreamReadInt8(bs) == 17 then
        raknetBitStreamIgnoreBits(bs, 32)
        local len = raknetBitStreamReadInt16(bs)
        local encoded = raknetBitStreamReadInt8(bs)
        if len > 60 then
            text = encoded ~= 0 and raknetBitStreamDecodeString(bs, len + encoded) or raknetBitStreamReadString(bs, len)
        end
    end
    raknetBitStreamResetReadPointer(bs)
    return text
end

function onReceivePacket(id, bs)
    if id ~= 220 then return end
    local s = read(bs)
    local at = s and s:find(NAME)
    if not at then return end
    local players = tonumber(s:match('"players":%s*{.-"current":%s*(%d+)', at)) or 0
    local limit = tonumber(s:match('"players":%s*{.-"max":%s*(%d+)', at)) or 12
    local attempts = tonumber(s:match('"attempts":%s*{.-"current":%s*(%d+)', at)) or 0
    local button = s:match('"button_type":%s*"(.-)"', at)
    if button ~= 'join' then told = false return end
    if players >= limit or attempts <= 0 or os.clock() - sentAt < PAUSE then return end
    sentAt = os.clock()
    join()
    if not told then
        told = true
        sampAddChatMessage('[Фабрика желаний] {FFFFFF}Есть место, захожу (' .. players .. ' из ' .. limit .. ').', 0xF2C14E)
    end
end

function main()
    wait(-1)
end
