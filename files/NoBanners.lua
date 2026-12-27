script_name('No Banners')
script_version('1.0-pf1')
-- Без баннеров: AutoCloseBanner и ArzCloseUpdates (FREYM) одним скриптом для Fam Helper.
-- Позиция чтения пакета возвращается на место, чтобы не мешать другим скриптам.

local opt = { reward = true, security = true }
local optRaw
local function loadOptions()
    local f = io.open(getWorkingDirectory() .. '\\config\\PrideFamChat\\mods\\banners.ini', 'rb')
    if not f then return end
    local raw = f:read('*a')
    f:close()
    if raw == optRaw then return end
    optRaw = raw
    for k, v in raw:gmatch('(%w+)=(%d)') do if opt[k] ~= nil then opt[k] = v == '1' end end
end

local function close(what)
    local bs = raknetNewBitStream()
    raknetBitStreamWriteInt8(bs, 220)
    raknetBitStreamWriteInt8(bs, 18)
    raknetBitStreamWriteInt16(bs, #what)
    raknetBitStreamWriteString(bs, what)
    raknetBitStreamWriteInt32(bs, 0)
    raknetSendBitStream(bs)
    raknetDeleteBitStream(bs)
end

function onReceivePacket(id, bs)
    if id ~= 220 then return end
    raknetBitStreamResetReadPointer(bs)
    raknetBitStreamIgnoreBits(bs, 8)
    local s
    if raknetBitStreamReadInt8(bs) == 17 then
        raknetBitStreamIgnoreBits(bs, 32)
        local len = raknetBitStreamReadInt16(bs)
        local enc = raknetBitStreamReadInt8(bs)
        if len > 0 then s = enc ~= 0 and raknetBitStreamDecodeString(bs, len + enc) or raknetBitStreamReadString(bs, len) end
    end
    raknetBitStreamResetReadPointer(bs)
    if not s then return end
    if opt.reward and s:find('RewardBanner', 1, true) and s:find('event.setActiveView', 1, true) then close('rewardBanner.close') end
    if opt.security and s:find('securityBanner', 1, true) and s:find('cef.modals.showModal', 1, true) then close('securityBanner.close') end
end

function main()
    while true do loadOptions() wait(1000) end
end
