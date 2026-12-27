script_name('CEF Reload')
script_version('1.0-pf1')
local ffi = require('ffi')

ffi.cdef[[
    void* LoadLibraryA(const char* lpLibFileName);
    void* GetProcAddress(void* hModule, const char* lpProcName);
]]

local kernel32 = ffi.load('kernel32')

local CACHE_FILE = getWorkingDirectory() .. "\\config\\!cef_cache.json"
local COLLECT_AFTER_SPAWN = 5
local RESTART_DELAY = 2000
local INV_EVENT = 'event.inventory.playerInventory'
local INV_CHUNK = 15

local SKIP_EVENTS = {
}

local packets = {}
local eventSlot = {}
local eventCount = {}
local lastMoney = nil
local collecting = false
local replaying = false
local session = 0
local dirty = false
local inv = {}

local function msg(text)
    sampAddChatMessage('[CEF Reload] ' .. text, -1)
end

local function parseEvent(cmd)
    return cmd:match("window%.executeEvent%('([%w%._]+)'")
end

local function isSkipped(event)
    for _, name in ipairs(SKIP_EVENTS) do
        if event == name then return true end
    end
    return false
end

local function invReset()
    inv = {}
end

local function invParse(cmd)
    local action = tonumber(cmd:match('"action":(%d+)'))
    if action ~= 0 and action ~= 2 then return false end

    local t = tonumber(cmd:match('"data":{"type":(%d+)'))
    local body = cmd:match('"items":%[(.*)%]}}%]')
    if not t or not body then return false end

    local slots = inv[t] or {}
    inv[t] = slots

    for raw in body:gmatch('%b{}') do
        local s = tonumber(raw:match('"slot":(%d+)'))
        if s then
            local i = tonumber(raw:match('"id":(%d+)')) or -1
            local key = s .. ':' .. i
            local old = slots[key]
            local keepOld = old
                and not raw:find('"amount":', 1, true)
                and raw:find('"item":', 1, true)
                and old.raw:match('"item":(%d+)') == raw:match('"item":(%d+)')
            if not keepOld then
                slots[key] = { s = s, i = i, raw = raw }
            end
        end
    end
    return true
end

local function invToList()
    local list = {}
    for t, slots in pairs(inv) do
        for _, e in pairs(slots) do
            list[#list + 1] = { t = t, s = e.s, i = e.i, raw = e.raw }
        end
    end
    return list
end

local function invFromList(list)
    invReset()
    for _, e in ipairs(list or {}) do
        if e.t and e.s and e.i and e.raw then
            inv[e.t] = inv[e.t] or {}
            inv[e.t][e.s .. ':' .. e.i] = { s = e.s, i = e.i, raw = e.raw }
        end
    end
end

local function rebuildIndex()
    eventSlot, eventCount = {}, {}
    for i, cmd in ipairs(packets) do
        local event = parseEvent(cmd)
        if event then
            eventCount[event] = (eventCount[event] or 0) + 1
            eventSlot[event] = i
        end
    end
end

local function saveCache()
    if #packets == 0 then return end
    local file = io.open(CACHE_FILE, "w")
    if not file then return end
    file:write(encodeJson({
        packets = packets,
        lastMoney = lastMoney,
        invItems = invToList()
    }))
    file:close()
    print("[CEF Reload] saved " .. #packets .. " packets to cache")
end

local function loadCache()
    local file = io.open(CACHE_FILE, "r")
    if not file then return false end
    local content = file:read("*all")
    file:close()

    local ok, data = pcall(decodeJson, content)
    if not ok or type(data) ~= "table" or type(data.packets) ~= "table" then
        return false
    end

    packets = data.packets
    lastMoney = data.lastMoney
    invFromList(data.invItems)
    rebuildIndex()
    print("[CEF Reload] loaded " .. #packets .. " packets from cache")
    return #packets > 0
end

local function deleteCache()
    os.remove(CACHE_FILE)
end

local function emulate(code)
    local bs = raknetNewBitStream()
    raknetBitStreamWriteInt8(bs, 17)
    raknetBitStreamWriteInt32(bs, 0)
    raknetBitStreamWriteInt16(bs, #code)
    raknetBitStreamWriteInt8(bs, 0)
    raknetBitStreamWriteString(bs, code)
    raknetEmulPacketReceiveBitStream(220, bs)
    raknetDeleteBitStream(bs)
end

local function replayInventory()
    for t, slots in pairs(inv) do
        local list = {}
        for _, e in pairs(slots) do list[#list + 1] = e end
        table.sort(list, function(a, b)
            if a.i ~= b.i then return a.i < b.i end
            return a.s < b.s
        end)

        local n = 1
        while n <= #list do
            local part = {}
            for j = n, math.min(n + INV_CHUNK - 1, #list) do
                part[#part + 1] = list[j].raw
            end
            emulate("window.executeEvent('" .. INV_EVENT .. "', `[{\"action\":0,\"data\":{\"type\":" .. t .. ",\"items\":[" .. table.concat(part, ',') .. "]}}]`);")
            n = n + INV_CHUNK
            wait(0)
        end
    end
end

local function record(cmd)
    local event = parseEvent(cmd)
    if event and isSkipped(event) then return end

    if event == INV_EVENT then
        if invParse(cmd) then dirty = true end
        return
    end

    if event == 'event.player.updateMoney' then
        local money = cmd:match('%[(%-?%d+)%]')
        if money then lastMoney = money end
    end

    if collecting then
        packets[#packets + 1] = cmd
        if event then
            eventCount[event] = (eventCount[event] or 0) + 1
            eventSlot[event] = #packets
        end
    elseif event and eventCount[event] == 1 and eventSlot[event] then
        packets[eventSlot[event]] = cmd
    end
end

local function startCollecting()
    session = session + 1
    local mySession = session

    deleteCache()
    packets, eventSlot, eventCount, lastMoney = {}, {}, {}, nil
    invReset()
    collecting = true

    lua_thread.create(function()
        local startTime = os.clock()
        while (os.clock() - startTime < COLLECT_AFTER_SPAWN)
            or (not sampIsLocalPlayerSpawned())
            or (sampGetGamestate() ~= 3) do
            wait(100)
            if mySession ~= session then return end
        end
        if mySession ~= session then return end
        collecting = false
        saveCache()
    end)
end

local function closeBrowsers()
    os.execute("taskkill /F /IM cef_process.exe 2>nul")
    wait(500)

    local loader = kernel32.LoadLibraryA("loader.dll")
    if loader ~= nil then
        local proc = kernel32.GetProcAddress(loader, "CloseAllBrowsers")
        if proc ~= nil then
            local CloseAllBrowsers = ffi.cast("void(__stdcall*)(void)", proc)
            CloseAllBrowsers()
        end
    end
end

local function reloadCef()
    if #packets == 0 then loadCache() end

    if #packets == 0 then
        msg('Нет сохранённых пакетов. Один раз сделайте /rec и дождитесь входа в игру, потом повторите /cef.reload')
        return
    end

    if collecting then
        msg('Идёт сбор данных после входа в игру. Подождите несколько секунд')
        return
    end

    msg('Запущен CEF Reload (0/2). Подождите и ничего не нажимайте')
    closeBrowsers()
    msg('Состояние 1/2. CEF закрыт, ждём перезапуска')
    wait(RESTART_DELAY)

    replaying = true
    for i, cmd in ipairs(packets) do
        emulate(cmd)
        if i % 20 == 0 then wait(0) end
    end
    if lastMoney then
        emulate("window.executeEvent('event.player.updateMoney', `[" .. lastMoney .. "]`);")
    end
    replayInventory()
    replaying = false

    msg('Состояние 2/2. Восстановлено пакетов: ' .. #packets)
    msg('Если интерфейса нет, откройте любое меню. Если виден только курсор, выполните /cef.reload ещё раз')
end

function main()
    while not isSampAvailable() do wait(100) end

    loadCache()

    sampRegisterChatCommand('cef.reload', function()
        lua_thread.create(reloadCef)
    end)

    while true do
        wait(3000)
        if dirty and not collecting then
            dirty = false
            saveCache()
        end
    end
end

addEventHandler('onSendPacket', function(id, bs)
    if id ~= 220 then return end

    raknetBitStreamReadInt8(bs)
    local packetType = raknetBitStreamReadInt8(bs)
    local length = raknetBitStreamReadInt16(bs)
    local text = raknetBitStreamReadString(bs, length)
    raknetBitStreamResetReadPointer(bs)

    if packetType ~= 0 and packetType ~= 1 and #text > 2 and text:find('gta_sa') then
        startCollecting()
    end
end)

addEventHandler('onReceivePacket', function(id, bs)
    if id ~= 220 or replaying then return end

    raknetBitStreamIgnoreBits(bs, 8)
    local cefPacketId = raknetBitStreamReadInt8(bs)
    if cefPacketId == 17 then
        raknetBitStreamIgnoreBits(bs, 32)
        local length = raknetBitStreamReadInt16(bs)
        local encoded = raknetBitStreamReadInt8(bs)
        local cmd
        if encoded ~= 0 then
            cmd = raknetBitStreamDecodeString(bs, length + encoded)
        else
            cmd = raknetBitStreamReadString(bs, length)
        end
        raknetBitStreamResetReadPointer(bs)
        if cmd and #cmd > 0 then record(cmd) end
    else
        raknetBitStreamResetReadPointer(bs)
    end
end)

function onScriptTerminate(scr, quitGame)
    if scr == thisScript() and not quitGame then
        saveCache()
    end
end
