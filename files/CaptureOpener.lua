script_name('Capture Opener')
script_version('1.0-pf1')
-- Правки для Fam Helper: что раскалывать, выбирается галочками в меню (остальное сохраняется),
-- предметы сверяются по ID без скачивания таблицы с чужого сайта, цикл сам останавливается,
-- если кейсы закончились. Настройки: config\PrideFamChat\mods\capture.ini

-- ID предметов по группам. Чего здесь нет, то всегда сохраняется.
local GROUPS = {
    skins = { 10194, 10202, 10207, 10208, 10211, 10216, 10218 },
    cars = { 2005, 3609, 3610, 3669, 3670, 3671, 3672, 3673, 3674, 3675, 3676, 3677, 3678, 3764, 3765, 3766, 3767, 3768, 3769, 3770, 3771, 3772, 3773, 3854, 3855, 3856, 3857, 3858, 3859, 3860, 3861, 3862, 3863, 7903, 7921, 8618, 10223, 10224, 10225, 10491, 10512, 10513, 10514, 10515, 10516, 10517, 10518 },
    vinyl = { 10258, 10259, 10260, 10261, 10262, 10263, 10264, 10265 },
    boxes = { 1637, 1769, 1770, 1852, 1853, 1939 },
    coins = { 10361, 10362 },
    divid = { 9770 },
}
local DEFAULTS = { skins = true, cars = true, vinyl = true, boxes = true, coins = false, divid = false }
local sellIds = {}

local function loadOptions()
    local on = {}
    for k, v in pairs(DEFAULTS) do on[k] = v end
    local f = io.open(getWorkingDirectory() .. '\\config\\PrideFamChat\\mods\\capture.ini', 'r')
    if f then
        for line in f:lines() do
            local k, v = line:match('^(%w+)=(%d)')
            if k and DEFAULTS[k] ~= nil then on[k] = v == '1' end
        end
        f:close()
    end
    sellIds = {}
    for k, list in pairs(GROUPS) do
        if on[k] then for _, id in ipairs(list) do sellIds[id] = true end end
    end
end

local function say(text) sampAddChatMessage('[Капт-кейсы] {FFFFFF}' .. text, 0xF2C14E) end

local CFG = {
    -- SELL (расколоть) — ждём notify "Вы раскололи предметы"
    SELL_WAIT           = 450,   -- мс, ждём notify
    SELL_RETRY_WAIT     = 550,   -- мс, ждём notify после ретрая
    POLL                = 0,     -- мс, частота проверки (0 = каждый кадр)

    SAVE_DELAY          = 400,   -- мс, фиксированная пауза после save

    -- Застрявший интерфейс
    SCREEN_WAIT         = 800,
    SCREEN_RETRIES      = 3,
    SCREEN_RETRY_DELAY  = 300,

    -- Открытие кейса
    OPEN_RETRY          = 4,
    OPEN_MAX_RETRIES    = 3,

    -- Общее
    COOLDOWN            = 1000,
    TICK                = 100,
}

local STATE_IDLE       = 0
local STATE_OPENING    = 1
local STATE_PROCESSING = 2
local STATE_COOLDOWN   = 3

local state           = STATE_IDLE
local stateTime       = 0
local openRetries     = 0
local lastOpenSent    = 0
local cooldownUntil   = 0

local spam       = false
local stuckRow   = 0      -- неудач подряд
local totalOpened = 0
local totalStuck  = 0

local rewardsReceived  = false
local pendingRewards   = nil
local actionConfirmed  = false
local screenMain       = false

local function setState(s)
    state = s
    stateTime = os.clock()
end

local function log(msg) print('[opencase] ' .. tostring(msg)) end

local function enterCooldown(reason)
    totalStuck = totalStuck + 1
    stuckRow = stuckRow + 1
    log('stuck: ' .. reason)
    setState(STATE_COOLDOWN)
    cooldownUntil = os.clock() + (CFG.COOLDOWN / 1000)
end

local function resetFlags()
    rewardsReceived = false
    pendingRewards = nil
    actionConfirmed = false
    screenMain = false
    openRetries = 0
end


local function waitForNotify(timeout)
    local deadline = os.clock() + (timeout / 1000)
    while os.clock() < deadline do
        wait(CFG.POLL)
        if actionConfirmed then return true end
        if not spam then return false end
    end
    return false
end

local function sendSell(cmd, label)
    actionConfirmed = false
    send(cmd)
    if waitForNotify(CFG.SELL_WAIT) then return true end

    -- ретрай
    actionConfirmed = false
    send(cmd)
    log(string.format('  retry %s', label))
    if waitForNotify(CFG.SELL_RETRY_WAIT) then return true end

    log(string.format('  SKIP %s', label))
    return false
end

local function sendSave(cmd, label)
    send(cmd)
    wait(CFG.SAVE_DELAY)
    return true
end

local function sendAction(cmd, label, action)
    if action == 'sell' then
        return sendSell(cmd, label)
    else
        return sendSave(cmd, label)
    end
end

local function waitForScreen()
    -- selectScreen мог прийти ещё во время save/sell
    if screenMain then return true end

    local deadline = os.clock() + (CFG.SCREEN_WAIT / 1000)
    while os.clock() < deadline do
        wait(CFG.POLL)
        if screenMain then return true end
        if not spam then return false end
    end
    return false
end

local function stopSpam(why)
    spam = false
    setState(STATE_IDLE)
    say(why .. ' Открыто: ' .. totalOpened .. '.')
end

local function buildCommands(items)
    local cmds = {}
    for k, v in ipairs(items) do
        local name = 'ID ' .. tostring(v.item)
        local idx = k - 1
        local action = sellIds[tonumber(v.item) or -1] and 'sell' or 'save'
        local cmd = string.format('openCase.%s|[%s]', action, idx)
        table.insert(cmds, { cmd = cmd, label = string.format('%s #%d', action, idx), name = name, action = action })
    end
    return cmds
end

function fireNextOpen()
    if not spam then
        setState(STATE_IDLE)
        return
    end
    resetFlags()
    setState(STATE_OPENING)
    send('openCase.open')
    lastOpenSent = os.clock()
end

function processRewards(items)
    lua_thread.create(function()
        if not items or type(items) ~= 'table' or #items == 0 then
            fireNextOpen()
            return
        end

        local cmds = buildCommands(items)
        log(string.format('%d items', #cmds))

        for _, c in ipairs(cmds) do
            if not spam then setState(STATE_IDLE) return end
            log(string.format('[%s] %s', c.action, c.name))
            sendAction(c.cmd, c.label, c.action)
        end

        if waitForScreen() then
            fireNextOpen()
            return
        end

        for attempt = 1, CFG.SCREEN_RETRIES do
            if not spam then setState(STATE_IDLE) return end
            log(string.format('screen stuck, resend all #%d', attempt))

            for _, c in ipairs(cmds) do
                send(c.cmd)
                wait(CFG.SCREEN_RETRY_DELAY)
                if screenMain then break end
            end

            if waitForScreen() then
                log(string.format('unstuck on attempt #%d', attempt))
                fireNextOpen()
                return
            end
        end

        log('all retries failed, forcing open')
        fireNextOpen()
    end)
end

function main()
    while not isSampAvailable() do wait(0) end

    loadOptions()
    sampRegisterChatCommand('spamvenni', function()
        if spam then stopSpam('Остановлено.')
        else
            loadOptions()
            spam, stuckRow = true, 0
            totalOpened = 0
            say('Открываю кейсы. Чтобы остановить, нажми кнопку ещё раз или напиши /spamvenni.')
        end
        setState(STATE_IDLE)
        resetFlags()
    end)

    while true do
        if spam then

            if state == STATE_IDLE then
                resetFlags()
                setState(STATE_OPENING)
                send('openCase.open')
                lastOpenSent = os.clock()

            elseif state == STATE_OPENING then
                if rewardsReceived and pendingRewards then
                    stuckRow = 0
                    totalOpened = totalOpened + 1
                    setState(STATE_PROCESSING)
                    processRewards(pendingRewards)
                    pendingRewards = nil
                    rewardsReceived = false
                else
                    local sinceSend = os.clock() - lastOpenSent
                    if sinceSend >= CFG.OPEN_RETRY then
                        if openRetries < CFG.OPEN_MAX_RETRIES then
                            openRetries = openRetries + 1
                            log('retry open #' .. openRetries)
                            send('openCase.open')
                            lastOpenSent = os.clock()
                        else
                            enterCooldown('no rewards')
                        end
                    end
                end

            elseif state == STATE_PROCESSING then
                if (os.clock() - stateTime) > 25 then
                    enterCooldown('processing timeout')
                end

            elseif state == STATE_COOLDOWN then
                if os.clock() >= cooldownUntil then
                    setState(STATE_IDLE)
                    if stuckRow >= 2 then stopSpam('Кейсы не открываются: закончились или закрыто окно.') end
                end
            end

            wait(CFG.TICK)
        else
            if state ~= STATE_IDLE then
                setState(STATE_IDLE)
                resetFlags()
            end
            wait(500)
        end
    end
end

function onReceivePacket(id, bs)
    if id ~= 220 or not spam then return end   -- пока выключено, пакеты не разбираем

    raknetBitStreamResetReadPointer(bs)
    raknetBitStreamIgnoreBits(bs, 8)
    if raknetBitStreamReadInt8(bs) ~= 17 then raknetBitStreamResetReadPointer(bs) return end

    raknetBitStreamIgnoreBits(bs, 32)
    local length = raknetBitStreamReadInt16(bs)
    local encoded = raknetBitStreamReadInt8(bs)
    local str = (encoded ~= 0)
        and raknetBitStreamDecodeString(bs, length + encoded)
        or raknetBitStreamReadString(bs, length)
    raknetBitStreamResetReadPointer(bs)

    if str:find('openCase.initializeRewards') then
        local event, jsonWrap = str:match("window%.executeEvent%(\'.-%.(.+)\', `(.+)`%);")
        if event and event:find('initializeRewards') then
            local ok, json = pcall(decodeJson, jsonWrap)
            if ok and json and json[1] then
                pendingRewards = json[1]
                rewardsReceived = true
            end
        end
    end

    if state == STATE_PROCESSING and str:find('event.notify.initialize') then
        actionConfirmed = true
    end
    if str:find('openCase.selectScreen') and str:find('"main"') then
        screenMain = true
    end
end
function send(str)
    local bs = raknetNewBitStream()
    raknetBitStreamWriteInt8(bs, 220)
    raknetBitStreamWriteInt8(bs, 18)
    raknetBitStreamWriteInt16(bs, #str)
    raknetBitStreamWriteString(bs, str)
    raknetBitStreamWriteInt32(bs, 0)
    raknetSendBitStream(bs)
    raknetDeleteBitStream(bs)
end