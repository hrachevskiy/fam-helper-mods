script_name("{e6953e}Auto-Interaction Securities {ffffff}by @nahmnenick008")
script_author('yargoff & Claude')

local tag = '{c99732}[Auto-Interaction Securities]{ffffff}'
local base_color = 0xFFe69f35

local ev = require('lib.samp.events')
local imgui = require 'mimgui'
local ffi = require('ffi')
local encoding = require 'encoding'
encoding.default = 'CP1251'
u8 = encoding.UTF8

function json(filePath)
    local filePath = getWorkingDirectory()..'\\config\\'..(filePath:find('(.+).json') and filePath or filePath..'.json')
    local class = {}
    if not doesDirectoryExist(getWorkingDirectory()..'\\config') then
        createDirectory(getWorkingDirectory()..'\\config')
    end
    
    local function mergeDefaults(dst, def)
        for k, v in pairs(def) do
            if type(v) == 'table' then
                if type(dst[k]) ~= 'table' then dst[k] = {} end
                mergeDefaults(dst[k], v)
            elseif dst[k] == nil then
                dst[k] = v
            end
        end
    end

    function class:Save(tbl)
        if type(tbl) ~= 'table' then
            return false, 'table = nil'
        end
        -- сначала кодируем, только потом открываем файл на запись: иначе сбой
        -- encodeJson оставляет пустой конфиг, и следующая загрузка падает
        local ok, data = pcall(encodeJson, tbl)
        if not ok or type(data) ~= 'string' or #data == 0 then
            return false, 'encode error'
        end
        local F = io.open(filePath, 'w')
        if not F then
            return false, 'io error'
        end
        F:write(data)
        F:close()
        return true, 'ok'
    end

    function class:Load(defaultTable)
        defaultTable = defaultTable or {}
        local TABLE = nil
        local F = io.open(filePath, 'r')
        if F then
            local raw = F:read('*a')
            F:close()
            if type(raw) == 'string' then
                raw = raw:gsub('^%s+', '')
                raw = raw:gsub('%s+$', '')
                if #raw > 0 then
                    local ok, decoded = pcall(decodeJson, raw)
                    if ok and type(decoded) == 'table' then
                        TABLE = decoded
                    end
                end
            end
        end
        -- нет файла / файл пустой / битый JSON - не падаем, а восстанавливаем дефолты
        if type(TABLE) ~= 'table' then
            TABLE = {}
        end
        mergeDefaults(TABLE, defaultTable)
        class:Save(TABLE)
        return TABLE
    end

    return class
end

local name_file = 'Auto-Interaction Securities.json'
local settings = json(name_file):Load({
    AutoSpawnPet = false,
    PaydaySpawn = true, -- призыв за минуту до зарплаты (XX:29 / XX:59), не зависит от AutoSpawnPet
    autoEatPet1 = false,
    autoEatPet2 = false,
    SOTG = false,
    typeEat1 = '',
    slotEda1 = '',
    ItemQuantity1 = '',
    typeEat2 = '',
    slotEda2 = '',
    ItemQuantity2 = '',
    Security = {},
    SpPet1 = {
        name = '',
        id = '',
        slot = ''
    },
    SpPet2 = {
        name = '',
        id = '',
        slot = ''
    },
    TimeUsePet = 0,
    TimeUseEat = 0
})
--Health
settings.SpPet1 = settings.SpPet1 or {}
settings.SpPet2 = settings.SpPet2 or {}

local renderWindow = imgui.new.bool(false)

local AutoSpPet = imgui.new.bool(settings.AutoSpawnPet)
local PaydaySpawnCB = imgui.new.bool(settings.PaydaySpawn)
local AutoEatPet1 = imgui.new.bool(settings.autoEatPet1)
local AutoEatPet2 = imgui.new.bool(settings.autoEatPet2)
local SOTG = imgui.new.bool(settings.SOTG)
local TimeUsePet = imgui.new.int(settings.TimeUsePet)
local TimeUseEat = imgui.new.int(settings.TimeUseEat)

local ComboTest1 = imgui.new.int()
local ComboTest2 = imgui.new.int()
local item_list = {}
for i, v in ipairs(settings.Security or {}) do
    table.insert(item_list, u8(string.format('%s [ID:%s | Slot:%s]', tostring(v.name), tostring(v.id), tostring(v.slot))))
end
-- массив нулевой длины ломает ffi, поэтому держим минимум один элемент
local ImItems = imgui.new['const char*'][(#item_list > 0) and #item_list or 1](item_list)

local typeEat = {
    [512] = 'Чипсы',
    [783] = 'Мясо',
    [1513] = 'Монеты охотника'
}

imgui.OnInitialize(function()
    imgui.GetIO().IniFilename = nil
    theme()
end)

local newFrame = imgui.OnFrame(
    function() return renderWindow[0] end,
    function(player)
        local resX, resY = getScreenResolution()
        local sizeX, sizeY = 300, 430
        imgui.SetNextWindowPos(imgui.ImVec2(resX / 2, resY / 2), imgui.Cond.FirstUseEver, imgui.ImVec2(0.5, 0.5))
        imgui.SetNextWindowSize(imgui.ImVec2(sizeX, sizeY), imgui.Cond.FirstUseEver)
        if imgui.Begin('Auto-Interaction Securities', renderWindow, imgui.WindowFlags.NoCollapse + imgui.WindowFlags.NoScrollbar + imgui.WindowFlags.NoResize) then
            imgui.PushStyleColor(imgui.Col.Text, imgui.ImVec4(0.90, 0.62, 0.21, 1.0))
            imgui.Text(u8'Auto-Interaction Securities')
            imgui.PopStyleColor()
            imgui.SameLine()
            imgui.TextColored(imgui.ImVec4(0.55, 0.55, 0.55, 1.0), u8'by @nahmnenick008')
            imgui.Separator()

            if imgui.Checkbox(u8'Призыв при входе в игру', AutoSpPet) then
                settings.AutoSpawnPet = AutoSpPet[0]
                json(name_file):Save(settings)
            end
            if imgui.Button(u8'Призвать прямо сейчас') then
                lua_thread.create(AutoSpawnPet)
            end
            imgui.Separator()
            if imgui.Checkbox(u8'Призыв за минуту до зарплаты (XX:29 / XX:59)', PaydaySpawnCB) then
                settings.PaydaySpawn = PaydaySpawnCB[0]
                json(name_file):Save(settings)
            end
            imgui.TextColored(imgui.ImVec4(0.55, 0.55, 0.55, 1.0), u8'Работает независимо от входа в игру,\nдаже если призыв при входе выключен')
            imgui.Separator()
            if imgui.Checkbox(u8'Призыв 2-ух охр-ов', SOTG) then
                settings.SOTG = SOTG[0]
                json(name_file):Save(settings)
            end
            imgui.Text(u8('Спавн охранников через '..settings.TimeUsePet..' сек. \nпосле подключения к серверу'))
            if imgui.SliderInt(u8'##Через сколько сп охранников', TimeUsePet, 0, 20) then
                settings.TimeUsePet = TimeUsePet[0]
                json(name_file):Save(settings)
            end
            if imgui.Checkbox(u8'Автокормление основного охранника', AutoEatPet1) then
                settings.autoEatPet1 = AutoEatPet1[0]
                json(name_file):Save(settings)
            end
            if settings.SOTG then
                if imgui.Checkbox(u8'Автокормление второго охранника', AutoEatPet2) then
                    settings.autoEatPet2 = AutoEatPet2[0]
                    json(name_file):Save(settings)
                end
            end
            if imgui.Button(u8'Получить список охранников') then
                lua_thread.create(CheckAllPet)
            end
            if imgui.BeginChild('Основной охранник', imgui.ImVec2(140, 80), true) then
                imgui.Text(u8'Основной охранник:')
                imgui.Text(u8((settings.SpPet1.name) or ('Отсутствует')))
                imgui.PushItemWidth(125)
                if imgui.Combo(u8'##1', ComboTest1, ImItems, #item_list) then
                    local index = ComboTest1[0] + 1

                    local selected = settings.Security[index]
                    if selected then
                        settings.SpPet1 = {
                            name = selected.name,
                            id = selected.id,
                            slot = selected.slot
                        }

                        sampAddChatMessage(tag..' Выбран: '..selected.name, base_color)
                        json(name_file):Save(settings)
                    end
                end
                imgui.PopItemWidth()
                imgui.EndChild()
            end
            if settings.SOTG then
                imgui.SameLine()
                if imgui.BeginChild('Второй охранник', imgui.ImVec2(140, 80), true) then
                    imgui.Text(u8'Второй охранник:')
                    imgui.Text(u8((settings.SpPet2.name) or ('Отсутствует')))
                    imgui.PushItemWidth(125)
                    if imgui.Combo(u8'##2',ComboTest2,ImItems, #item_list) then
                        local index = ComboTest2[0] + 1

                        local selected = settings.Security[index]
                        if selected then
                            settings.SpPet2 = {
                                name = selected.name,
                                id = selected.id,
                                slot = selected.slot
                            }

                            sampAddChatMessage(tag..' Выбран: '..selected.name, base_color)
                            json(name_file):Save(settings)
                        end
                    end
                    imgui.PopItemWidth()
                    imgui.EndChild()
                end
            end
            imgui.Text(u8'Выбрать тип еды:')
            if imgui.BeginChild('Еда для первого', imgui.ImVec2(140, 135), true) then
                imgui.Text(u8('Для основного \nохранника: \n'))
                imgui.Text('')
                imgui.SameLine()
                for i, v in pairs(typeEat) do
                    local type = tonumber(settings.typeEat1)
                    if i == type then
                        imgui.Text(u8(v))
                    end
                end
                for ideat, type in pairs(typeEat) do
                    if imgui.Button(u8(type)) then
                        if type then
                            local IDeat = tostring(ideat)
                            settings.typeEat1 = IDeat
                            local status, code = json(name_file):Save(settings)
                            sampAddChatMessage(tag..' Для осноговного охранника вы выбрали тип еды - '..type, base_color)
                            sampAddChatMessage(tag..' Учтите, что не каждый охранник в игре может есть то, что выбрали!', base_color)
                        end
                    end
                end
                imgui.EndChild()
            end
            if settings.SOTG then
                imgui.SameLine()
                if imgui.BeginChild('Еда для второго', imgui.ImVec2(140, 135), true) then
                    imgui.Text(u8('Для второго \nохранника: \n'))
                    imgui.Text('')
                    imgui.SameLine()
                    for i, v in pairs(typeEat) do
                        local type = tonumber(settings.typeEat2)
                        if i == type then
                            imgui.Text(u8(v))
                        end
                    end
                    for ideat, type in pairs(typeEat) do
                        if imgui.Button(u8(type)) then
                            if type then
                                local IDeat = tostring(ideat)
                                settings.typeEat2 = IDeat
                                local status, code = json(name_file):Save(settings)
                                sampAddChatMessage(tag..' Для второго охранника вы выбрали тип еды - '..type, base_color)
                                sampAddChatMessage(tag..' Учтите, что не каждый охранник в игре может есть то, что выбрали!', base_color)
                            end
                        end
                    end
                    imgui.EndChild()
                end
            end
            imgui.Text(u8'В какую минуту будет автоеда:')
            if imgui.SliderInt(u8'##В какую минуту будет автоеда', TimeUseEat, 0, 59) then
                settings.TimeUseEat = TimeUseEat[0]
                json(name_file):Save(settings)
            end
            imgui.End()
        end
    end
)

local sppet1, sppet2 = false, false
local offpet1, offpet2 = false, false
local eatpet1, eatpet2 = false, false
local checkAllPet = false
local checkAllPetDone = false
local autoSpawnPetRunId = 0
local spawnedPet1Known, spawnedPet2Known = false, false
local spawnCheckRequested = false
local spawnCheckAnswered = false
local lastSpawnCheckMinute = -1
local lastEatMinute = -1
local serverBusyUntil = 0
local lastInventAt = 0
local INVENT_COOLDOWN = 2.5 -- сервер не даёт открывать инвентарь чаще раза в секунду
local awaitDialogUntil = 0
local awaitFeedUntil = 0
local petMissingWarned = {}

-- состояние подключения: опрос isSampAvailable/gamestate/spawned на Arizona
-- остаётся "залипшим" после кика, поэтому ведём его по RakNet-пакетам
local netConnected = false
local inGame = false
local connectedAt = 0
local autoSpawnArmed = false
local autoSpawnTimerRunId = 0

function cleanServerMessage(text)
    return tostring(text or ''):gsub('%b{}', '')
end

function cancelAutoSpawnRetries()
    autoSpawnPetRunId = autoSpawnPetRunId + 1
    sppet1, sppet2 = false, false
end

function ResetSessionState()
    cancelAutoSpawnRetries()
    autoSpawnTimerRunId = autoSpawnTimerRunId + 1
    offpet1, offpet2 = false, false
    eatpet1, eatpet2 = false, false
    checkAllPet = false
    checkAllPetDone = false
    spawnCheckRequested = false
    spawnCheckAnswered = false
    spawnedPet1Known, spawnedPet2Known = false, false
    lastSpawnCheckMinute = -1
    lastEatMinute = -1
    serverBusyUntil = 0
    awaitDialogUntil = 0
    awaitFeedUntil = 0
    autoSpawnArmed = false
    petMissingWarned = {}
end

-- CEF выбирает охранника ИМЕННО по id (см. selectSecurity во фронтенде),
-- поэтому без сохранённого id призвать конкретного охранника невозможно
function PetSelected(n)
    local pet = (tonumber(n) == 2) and settings.SpPet2 or settings.SpPet1
    if type(pet) ~= 'table' then return false end
    if tonumber(pet.id) == nil then return false end
    return true, pet
end

function PetToSpawn(n)
    if tonumber(n) == 2 then
        return (settings.SOTG and PetSelected(2)) and true or false
    end
    return PetSelected(1) and true or false
end

function PetName(n)
    local ok, pet = PetSelected(n)
    if ok and pet.name and #tostring(pet.name) > 0 then return tostring(pet.name) end
    return '?'
end

function activeGuardId()
    if sppet2 or offpet2 or eatpet2 then
        local ok, pet = PetSelected(2)
        if ok then return tonumber(pet.id) end
        return nil
    end
    local ok, pet = PetSelected(1)
    if ok then return tonumber(pet.id) end
    return nil
end

function CanInteract()
    if not (isSampAvailable() and netConnected and inGame) then return false end
    if sampIsDialogActive() then return false end
    if sampIsChatInputActive() then return false end
    if isPauseMenuActive() then return false end
    return true
end

-- id важнее слота: слоты сдвигаются при покупке/продаже охранников
function selectedSecurityMatches(obj, pet)
    if type(pet) ~= 'table' then return false end
    local id = tonumber(obj:match('"id"%s*:%s*(%-?%d+)'))
    local slot = tonumber(obj:match('"slot"%s*:%s*(%-?%d+)'))
    local petId = tonumber(pet.id)
    local petSlot = tonumber(pet.slot)

    if petId and id then return petId == id end
    if petSlot and slot then return petSlot == slot end
    return false
end

function updateSpawnedStateFromInventory(str)
    local securitiesArray = str:match('"securities"%s*:%s*%[(.-)%]')
    if not securitiesArray then return false end

    local found1, found2 = false, false
    for obj in securitiesArray:gmatch('%b{}') do
        local spawned = tonumber(obj:match('"spawned"%s*:%s*(%d+)')) or 0
        local slot = obj:match('"slot"%s*:%s*(%-?%d+)')
        if selectedSecurityMatches(obj, settings.SpPet1) then
            found1 = true
            spawnedPet1Known = (spawned == 1)
            if slot then settings.SpPet1.slot = slot end
        end
        if selectedSecurityMatches(obj, settings.SpPet2) then
            found2 = true
            spawnedPet2Known = (spawned == 1)
            if slot then settings.SpPet2.slot = slot end
        end
    end

    return true, found1, found2
end

function AnySelectedPetMissing()
    if PetToSpawn(1) and not spawnedPet1Known then return true end
    if PetToSpawn(2) and not spawnedPet2Known then return true end
    return false
end

-- все открытия инвентаря идут через неё, чтобы считать паузу между ними
function OpenInventory()
    lastInventAt = os.clock()
    emul_num({220, 0, 27, 64})
    sampSendChat('/invent')
end

-- дождаться, когда инвентарь снова можно открыть
function ReadyForInventory(runId)
    local guard = 0
    while guard < 240 do
        if runId and runId ~= autoSpawnPetRunId then return false end
        if os.clock() >= serverBusyUntil
            and os.clock() >= lastInventAt + INVENT_COOLDOWN
            and CanInteract() then
            return true
        end
        wait(250)
        guard = guard + 1
    end
    return false
end

function RequestSpawnStateCheck()
    spawnCheckAnswered = false
    spawnCheckRequested = true
    OpenInventory()
end

-- открыть инвентарь и дождаться РЕАЛЬНОГО состояния (поле spawned из пакета)
function WaitInventoryState(runId, timeoutMs)
    if not CanInteract() then return false end
    RequestSpawnStateCheck()

    local waited = 0
    timeoutMs = timeoutMs or 8000
    while waited < timeoutMs do
        wait(200)
        waited = waited + 200
        if runId and runId ~= autoSpawnPetRunId then
            spawnCheckRequested = false
            return false
        end
        if spawnCheckAnswered then return true end
    end

    spawnCheckRequested = false
    return false
end

-- единственная точка автопризыва: сперва проверка инвентаря, потом призыв
-- только отсутствующих охранников, и снова проверка. Слепых повторов нет.
function SpawnMissingPets(reason)
    autoSpawnPetRunId = autoSpawnPetRunId + 1
    local runId = autoSpawnPetRunId

    if not (PetToSpawn(1) or PetToSpawn(2)) then
        sampAddChatMessage(tag..' Охранник не выбран: /allpet, затем выберите его в меню /ais.', base_color)
        return
    end

    local attempts = 6
    for i = 1, attempts do
        if runId ~= autoSpawnPetRunId then return end

        -- ждём снятия "Подождите немного" и паузы между открытиями инвентаря
        if not ReadyForInventory(runId) then return end

        if not WaitInventoryState(runId, 8000) then
            if runId ~= autoSpawnPetRunId then return end
            wait(4000)
        else
            if not AnySelectedPetMissing() then
                if i > 1 then
                    sampAddChatMessage(tag..' Готово: все выбранные охранники призваны.', base_color)
                else
                    sampAddChatMessage(tag..string.format(' Проверка (%s): охранники уже на месте, призыв не нужен.', tostring(reason)), base_color)
                end
                return
            end

            local did = false
            if PetToSpawn(1) and not spawnedPet1Known then
                -- пауза обязательна: проверка состояния уже открывала инвентарь
                if not ReadyForInventory(runId) then return end
                sampAddChatMessage(tag..string.format(' Призываю основного охранника (%s), попытка %d/%d.', PetName(1), i, attempts), base_color)
                SpawnPet(1)
                did = true
                wait(5000)
            end
            if runId ~= autoSpawnPetRunId then return end
            if PetToSpawn(2) and not spawnedPet2Known then
                if not ReadyForInventory(runId) then return end
                sampAddChatMessage(tag..string.format(' Призываю второго охранника (%s), попытка %d/%d.', PetName(2), i, attempts), base_color)
                SpawnPet(2)
                did = true
                wait(5000)
            end
            if not did then return end
        end
    end

    if AnySelectedPetMissing() then
        sampAddChatMessage(tag..' Не удалось призвать охранника за отведённые попытки.', base_color)
    end
end

-- взводится ровно один раз за подключение, поэтому задержка призыва
-- всегда ровно такая, как в настройках, без случайных повторов
function ScheduleAutoSpawn(reason)
    if not settings.AutoSpawnPet then return end
    if autoSpawnArmed then return end

    if not (PetToSpawn(1) or PetToSpawn(2)) then
        if not petMissingWarned.select then
            petMissingWarned.select = true
            sampAddChatMessage(tag..' Автопризыв включён, но охранник не выбран: /allpet, затем выберите его в /ais.', base_color)
        end
        return
    end

    autoSpawnArmed = true
    autoSpawnTimerRunId = autoSpawnTimerRunId + 1
    local runId = autoSpawnTimerRunId
    local delay = tonumber(settings.TimeUsePet) or 0

    sampAddChatMessage(tag..string.format(' Вход в игру (%s): призыв охранника через %d сек.', tostring(reason), delay), base_color)

    lua_thread.create(function()
        local left = delay
        while left > 0 do
            wait(1000)
            left = left - 1
            if runId ~= autoSpawnTimerRunId or not netConnected then return end
        end
        if runId ~= autoSpawnTimerRunId or not netConnected then return end
        SpawnMissingPets('вход в игру')
    end)
end
function main()
    while not isSampAvailable() do wait(0) end

    -- сид на случай перезагрузки скрипта уже в игре (дальше состояние ведут пакеты)
    netConnected = (sampGetGamestate() == 3)
    inGame = netConnected
    connectedAt = os.clock()

    sampAddChatMessage(tag..' Скрипт загружен!', base_color)

    sampRegisterChatCommand('ais', function()
        renderWindow[0] = not renderWindow[0]
    end)

    sampRegisterChatCommand('sppet', SpawnPet)
    sampRegisterChatCommand('allsppet', function ()
        lua_thread.create(AutoSpawnPet)
    end)
    sampRegisterChatCommand('offpet', Offpets)
    sampRegisterChatCommand('fasteat', EatPet)

    sampRegisterChatCommand('allpet', function ()
       lua_thread.create(CheckAllPet)
    end)

    sampRegisterChatCommand('rais', function ()
        thisScript():reload()
    end)

    if netConnected then
        -- подсказки про инвентарь после перезагрузки скрипта не будет
        ScheduleAutoSpawn('скрипт загружен в игре')
    end

    while true do
        wait(1000)

        -- резерв: если ни подсказка, ни RPC спавна не пришли - определяем вход
        -- сами, но только спустя 45 сек после подключения (на входе флаг спавна
        -- может быть ещё старым, и призыв ушёл бы до появления в игре)
        if netConnected and not inGame and sampGetGamestate() == 3
            and sampIsLocalPlayerSpawned() and (os.clock() - connectedAt) > 45 then
            inGame = true
            ScheduleAutoSpawn('резервная проверка спавна')
        end

        -- автопризыв могли включить галочкой уже в игре
        if netConnected and inGame and settings.AutoSpawnPet and not autoSpawnArmed then
            ScheduleAutoSpawn('автопризыв включён')
        end

        local timeMSK = getMSKTime()
        local currentMinute = tonumber(string.sub(timeMSK, 4, 5)) or -1

        if (settings.autoEatPet1 or settings.autoEatPet2) and currentMinute == settings.TimeUseEat
            and lastEatMinute ~= currentMinute and CanInteract() then
            lastEatMinute = currentMinute
            sampAddChatMessage(tag..' Запускаю автокормежку охранника по таймеру - '..timeMSK, base_color)
            AutoEatpet()
        elseif currentMinute ~= settings.TimeUseEat then
            lastEatMinute = -1
        end

        -- проверка 29/59: сначала смотрим инвентарь и только потом призываем
        if settings.PaydaySpawn and (currentMinute == 29 or currentMinute == 59)
            and lastSpawnCheckMinute ~= currentMinute and CanInteract() and os.clock() >= serverBusyUntil then
            lastSpawnCheckMinute = currentMinute
            local minuteLabel = currentMinute
            lua_thread.create(function()
                SpawnMissingPets(minuteLabel..' минута')
            end)
        elseif currentMinute ~= 29 and currentMinute ~= 59 then
            lastSpawnCheckMinute = -1
        end
    end
end

function SpawnPet(arg)
    local n = tonumber(arg)
    if n == 2 then
        if not PetSelected(2) then
            sampAddChatMessage(tag..' Второй охранник не выбран (/allpet, затем /ais).', base_color)
            return
        end
        sppet1, sppet2 = false, true
    else
        if not PetSelected(1) then
            sampAddChatMessage(tag..' Основной охранник не выбран (/allpet, затем /ais).', base_color)
            return
        end
        sppet1, sppet2 = true, false
    end

    awaitDialogUntil = os.clock() + 15
    OpenInventory()
end

function AutoSpawnPet()
    SpawnMissingPets('вручную')
end

function Offpets(arg)
    local n = tonumber(arg)
    if n == 2 then
        if not PetSelected(2) then
            sampAddChatMessage(tag..' Второй охранник не выбран (/allpet, затем /ais).', base_color)
            return
        end
        offpet1, offpet2 = false, true
    else
        if not PetSelected(1) then
            sampAddChatMessage(tag..' Основной охранник не выбран (/allpet, затем /ais).', base_color)
            return
        end
        offpet1, offpet2 = true, false
    end

    cancelAutoSpawnRetries()
    awaitDialogUntil = os.clock() + 15
    OpenInventory()
end

function EatPet(arg)
    local n = tonumber(arg)
    if n == 2 then
        if not PetSelected(2) then
            sampAddChatMessage(tag..' Второй охранник не выбран (/allpet, затем /ais).', base_color)
            return
        end
        eatpet1, eatpet2 = false, true
    else
        if not PetSelected(1) then
            sampAddChatMessage(tag..' Основной охранник не выбран (/allpet, затем /ais).', base_color)
            return
        end
        eatpet1, eatpet2 = true, false
    end

    awaitDialogUntil = os.clock() + 15
    awaitFeedUntil = os.clock() + 20
    OpenInventory()
end

function AutoEatpet()
    if settings.autoEatPet1 or not settings.autoEatPet2 then
        EatPet(1)
    end
    if settings.autoEatPet2 and settings.SOTG then
        wait(3500)
        EatPet(2)
    end
end

function CheckAllPet()
    if not CanInteract() then
        sampAddChatMessage(tag..' Сейчас нельзя открыть инвентарь (диалог/чат/пауза/не в игре).', base_color)
        return
    end

    checkAllPetDone = false
    checkAllPet = true
    OpenInventory()

    -- ждём ответ сервера, а не фиксированные 500 мс, иначе reload убивал сканирование
    local waited = 0
    while not checkAllPetDone and waited < 10000 do
        wait(200)
        waited = waited + 200
    end

    if not checkAllPetDone then
        checkAllPet = false
        sampAddChatMessage(tag..' Сервер не прислал список охранников, попробуйте ещё раз.', base_color)
        return
    end

    wait(300)
    sampAddChatMessage(tag..' Перезагружаю скрипт для подгрузки нового списка!', base_color)
    thisScript():reload()
end

addEventHandler('onReceivePacket', function (id, bs)
    if id == 34 then -- CONNECTION_REQUEST_ACCEPTED: (пере)подключились, в т.ч. после /rec
        netConnected = true
        inGame = false
        connectedAt = os.clock()
        ResetSessionState()
        return
    elseif id == 32 or id == 33 or id == 37 then -- дисконнект / потеря связи / пароль
        netConnected = false
        inGame = false
        ResetSessionState()
        return
    end

    if id == 220 then
        raknetBitStreamIgnoreBits(bs, 8)
        if (raknetBitStreamReadInt8(bs) == 17) then
            raknetBitStreamIgnoreBits(bs, 32)
            local length = raknetBitStreamReadInt16(bs)
            local encoded = raknetBitStreamReadInt8(bs)
            local str = (encoded ~= 0) and raknetBitStreamDecodeString(bs, length + encoded) or raknetBitStreamReadString(bs, length)

            for i = 1,2 do
                local ftypeEat = 'typeEat' .. i
                local fslotEda = 'slotEda' .. i
                local fItemQuantity = 'ItemQuantity' .. i
                local typeEatId = tostring(settings[ftypeEat] or '')

                if #typeEatId > 0 then
                    local slot, quantity = str:match('slot":(%d+),"available":1,"blackout":0,"item":'..typeEatId..',"amount":(%d+)') -- Определение еды

                    -- пишем конфиг только когда данные реально изменились:
                    -- запись на каждый CEF-пакет и роняла конфиг в 0 байт
                    if slot and quantity and (settings[fslotEda] ~= slot or settings[fItemQuantity] ~= quantity) then
                        settings[fslotEda] = slot
                        settings[fItemQuantity] = quantity
                        json(name_file):Save(settings)
                    end
                end
            end

            if str:find('event.setActiveView') and str:find('Inventory') then -- Взаимодействие с инвентарем

                -- страховка от залипших флагов: сценарий живёт ограниченное время,
                -- иначе скрипт перехватил бы инвентарь, открытый самим игроком
                if (sppet1 or sppet2 or offpet1 or offpet2 or eatpet1 or eatpet2)
                    and os.clock() > awaitDialogUntil and os.clock() > awaitFeedUntil then
                    sppet1, sppet2 = false, false
                    offpet1, offpet2 = false, false
                    eatpet1, eatpet2 = false, false
                end

                if not (checkAllPet or spawnCheckRequested or (sppet1 or sppet2) or (offpet1 or offpet2) or (eatpet1 or eatpet2)) then
                    return
                end

                local guardId = activeGuardId()

                sendCEF('requestShowingInventory|28')
                if guardId then
                    -- ГЛАВНОЕ: подставляем id выбранного охранника. Раньше здесь был
                    -- жёсткий 0, поэтому всегда выбирался охранник с id 0
                    sendCEF(string.format('selectSecurity|{"id":%d}', guardId))
                end

                if checkAllPet then
                    sendCEF('inventoryClose')
                end

                if guardId and (sppet1 or sppet2 or offpet1 or offpet2) then
                    sendCEF(string.format('clickOnMenu|{"id": %d}', guardId))
                    sendCEF('inventoryClose')
                elseif guardId and (eatpet1 or eatpet2) then
                    sendCEF(string.format('clickOnMenu|{"id": %d}', guardId))
                    -- флаги снимаем уже в обработчике диалога, иначе пункт
                    -- "Покормить" никто не выбирает
                    awaitFeedUntil = os.clock() + 20
                    sendCEF('inventoryClose')
                end

                return false
            end

            if str:find('event.inventory.playerInventory') and str:find('securities') then -- Взаимодействие с пунктом охранника
                local parsed, found1, found2 = updateSpawnedStateFromInventory(str)

                if spawnCheckRequested then
                    spawnCheckRequested = false

                    if parsed then
                        -- выбранного охранника вообще нет в инвентаре: список настроек
                        -- устарел, иначе скрипт вечно призывал бы несуществующего
                        if PetToSpawn(1) and not found1 then
                            spawnedPet1Known = true
                            if not petMissingWarned[1] then
                                petMissingWarned[1] = true
                                sampAddChatMessage(tag..' Основного охранника нет в инвентаре - обновите список (/allpet).', base_color)
                            end
                        end
                        if PetToSpawn(2) and not found2 then
                            spawnedPet2Known = true
                            if not petMissingWarned[2] then
                                petMissingWarned[2] = true
                                sampAddChatMessage(tag..' Второго охранника нет в инвентаре - обновите список (/allpet).', base_color)
                            end
                        end
                    end

                    spawnCheckAnswered = true
                    sendCEF('inventoryClose')
                    return false
                end

                if checkAllPet then
                    sampAddChatMessage(tag..' Сканирую всех охранников...', base_color)

                    local securitiesArray = str:match('"securities"%s*:%s*%[(.-)%]')
                    if not securitiesArray then return end

                    settings.Security = {}
                    --window.executeEvent('event.inventory.playerInventory', `[{"action":1,"data":{"securities":[{"slot":0,"id":0,"skin":753,"skin_background":-156553217,"name":"Элли Точилкина","health":1715,"damage":7,"defence":12,"satiety":68,"level":4,"exp":8,"max_exp":20,"quality":"Legend","spawned":0,"died":0,"rent":0},{"slot":1,"id":3,"skin":969,"skin_background":-767963905,"name":"мини пекка","health":1535,"damage":6,"defence":10,"satiety":39,"level":8,"exp":14,"max_exp":36,"quality":"Unique","spawned":0,"died":0,"rent":1},{"slot":2,"id":2,"skin":969,"skin_background":-767963905,"name":"Чик-чак","health":1500,"damage":6,"defence":10,"satiety":100,"level":1,"exp":0,"max_exp":8,"quality":"Unique","spawned":0,"died":0,"rent":0},{"slot":3,"id":1,"skin":969,"skin_background":-767963905,"name":"Chiksochka","health":1855,"damage":13,"defence":17,"satiety":100,"level":72,"exp":133,"max_exp":292,"quality":"Unique","spawned":1,"died":0,"rent":0}]}}]`);
                    for obj in securitiesArray:gmatch('%b{}') do
                        local name = obj:match('%"name"%s*:%s*%"([^"]+)"')
                        local id = obj:match('%"id"%s*:%s*(%d+)')
                        local slot = obj:match('%"slot"%s*:%s*(%d+)')

                        -- пропускаем пустые слоты
                        if name and id and slot then
                            sampAddChatMessage(tag..
                                string.format(' Охранник: %s | ID: %s | Slot: %s', name, id, slot),
                                base_color
                            )

                            table.insert(settings.Security, {
                                name = name,
                                id = id,
                                slot = slot
                            })
                        end
                    end

                    json(name_file):Save(settings)
                    checkAllPet = false
                    checkAllPetDone = true
                    sendCEF('inventoryClose')
                end
            end
        end
    end
end)

-- индекс пункта = его номер среди НЕПУСТЫХ строк диалога (0-based)
function dialogLines(text)
    local out = {}
    for line in (tostring(text or '')..'\n'):gmatch('(.-)\n') do
        if not line:match('^%s*$') then
            out[#out + 1] = line
        end
    end
    return out
end

function ev.onShowDialog(id, st, tit, b1, b2, text)
    local title = tostring(tit or '')
    if not (title:find('{BFBBBA}') or title:find('хранник')) then return end

    local ourFlow = sppet1 or sppet2 or offpet1 or offpet2 or (os.clock() < awaitDialogUntil)

    -- список действий с охранником: ищем пункт по тексту, а не по фиксированному индексу
    if sppet1 or sppet2 then
        local spawnIdx, hideIdx
        for i, line in ipairs(dialogLines(text)) do
            if line:find('Заспавнить') then spawnIdx = i - 1 end
            if line:find('Спрятать') then hideIdx = i - 1 end
        end

        if spawnIdx then
            sampSendDialogResponse(id, 1, spawnIdx, '')
            sampCloseCurrentDialogWithButton(0)
            sppet1, sppet2 = false, false
            awaitDialogUntil = os.clock() + 15
            return false
        elseif hideIdx then
            -- есть только "Спрятать" - значит охранник уже призван, ничего не жмём
            if sppet2 then
                spawnedPet2Known = true
            else
                spawnedPet1Known = true
            end
            sppet1, sppet2 = false, false
            sampAddChatMessage(tag..' Ваш охранник уже заспавнен!', base_color)
            sampCloseCurrentDialogWithButton(0)
            return false
        end
    end

    if offpet1 or offpet2 then
        local sendIdx, hideIdx
        for i, line in ipairs(dialogLines(text)) do
            if line:find('Отправить за доставкой') then sendIdx = i - 1 end
            if line:find('Спрятать') then hideIdx = i - 1 end
        end

        if sendIdx then
            sampSendDialogResponse(id, 1, sendIdx, '')
        elseif hideIdx then
            sampSendDialogResponse(id, 1, hideIdx, '')
        else
            sampCloseCurrentDialogWithButton(0)
        end

        if offpet2 then
            spawnedPet2Known = false
        else
            spawnedPet1Known = false
        end
        offpet1, offpet2 = false, false
        awaitDialogUntil = os.clock() + 15
        return false
    end

    if (eatpet1 or eatpet2) and os.clock() < awaitFeedUntil then
        local feedIdx
        for i, line in ipairs(dialogLines(text)) do
            if line:find('окормить') then feedIdx = i - 1 end
        end

        if feedIdx then
            sampSendDialogResponse(id, 1, feedIdx, '')
            eatpet1, eatpet2 = false, false
            awaitFeedUntil = os.clock() + 20
            return false
        end
    end

    -- подтверждения трогаем только внутри своего сценария, чтобы не мешать игроку
    if title:find('Призыв охранника') then
        if ourFlow then
            sampSendDialogResponse(id, 1, nil, '')
            awaitDialogUntil = os.clock() + 10
            return false
        end
        return
    end

    if title:find('Покормить охранника') then
        if eatpet1 or eatpet2 or os.clock() < awaitFeedUntil then
            sampSendDialogResponse(id, 1, nil, '')
            eatpet1, eatpet2 = false, false
            awaitFeedUntil = 0
            return false
        end
        return
    end
end

function ev.onServerMessage(color, text)
    local cleanText = cleanServerMessage(text)
    local _, myId = sampGetPlayerIdByCharHandle(PLAYER_PED)
    local nameplayer = myId and sampGetPlayerNickname(myId) or ''

    -- подсказка приходит уже после спавна персонажа - надёжный признак "мы в игре"
    if text:find('%[Подсказка%]') and text:find('На сервере есть инвентарь') then
        inGame = true
        ScheduleAutoSpawn('подсказка про инвентарь')
    end

    if nameplayer ~= '' and text:find(nameplayer, 1, true) and cleanText:find('накормил') then
        if settings.autoEatPet1 or settings.autoEatPet2 then
            eatpet1, eatpet2 = false, false
            awaitFeedUntil = 0
            sampAddChatMessage(tag.. ' Вы покормили своего друга! Ухожу в КД до следующего применения...', base_color)
        end
    end

    if cleanText:find('охранник голоден') then
        -- wait() нельзя вызывать прямо в обработчике события
        lua_thread.create(AutoEatpet)
    end

    if cleanText:find('одождите немного') or cleanText:find('так быстро открывать инвентарь') then
        sppet1, sppet2 = false, false
        -- сервер сам пишет, сколько ждать ("подождите еще N сек")
        local waitSec = tonumber(cleanText:match('одождите ещ[ёе] (%d+) сек')) or 3
        -- паузу только удлиняем: второе сообщение сервера не должно её укорачивать
        local until_ = os.clock() + waitSec + 1
        if until_ > serverBusyUntil then
            serverBusyUntil = until_
            if settings.AutoSpawnPet then
                sampAddChatMessage(tag..string.format(' Сервер просит подождать %d сек, повторю попытку.', waitSec + 1), base_color)
            end
        end
        -- если сервер всё равно ругается, увеличиваем собственную паузу
        if INVENT_COOLDOWN < 6 then INVENT_COOLDOWN = INVENT_COOLDOWN + 0.5 end
        lastInventAt = os.clock()
        sendCEF('inventoryClose')
    end

    if cleanText:find('уже заспавнен') or cleanText:find('уже призван') then
        if sppet2 then
            spawnedPet2Known = true
        else
            spawnedPet1Known = true
        end
        sppet1, sppet2 = false, false
        sendCEF('inventoryClose')
    end

    if cleanText:find('Призыв личного охранника отменён') then
        sppet1, sppet2 = false, false
        sendCEF('inventoryClose')
        sampAddChatMessage(tag..' Вы отменили призыв...', base_color)
    end

    if cleanText:find('У вас нету охранников') then
        cancelAutoSpawnRetries()
        autoSpawnArmed = true
        sampAddChatMessage(tag..' У вас нет ни одного охранника - автопризыв остановлен до перезахода.', base_color)
    end
end

-- RPC 52 уходит на сервер в момент реального спавна персонажа (в т.ч. после /rec)
function ev.onSendSpawn()
    inGame = true
    ScheduleAutoSpawn('спавн персонажа')
end

sendCEF = function(str)
    local bs = raknetNewBitStream()
    raknetBitStreamWriteInt8(bs, 220)
    raknetBitStreamWriteInt8(bs, 18)
    raknetBitStreamWriteInt16(bs, #str)
    raknetBitStreamWriteString(bs, str)
    raknetBitStreamWriteInt32(bs, 0)
    raknetSendBitStream(bs)
    raknetDeleteBitStream(bs)
end

function emul_num(array)
    local bs = raknetNewBitStream()
    for i, byte in ipairs(array) do
        raknetBitStreamWriteInt8(bs, byte)
    end
    raknetSendBitStream(bs)
    raknetDeleteBitStream(bs)
end

function getMSKTime()
    local utc = os.time(os.date("!*t"))      -- UTC
    local msk = utc + 3 * 3600                -- UTC+3 (МСК)
    return os.date("%H:%M", msk)
end

function theme() -- Стиль mimgui
    imgui.SwitchContext()
    local style = imgui.GetStyle()
    local colors = style.Colors
    local clr = imgui.Col
    local ImVec4 = imgui.ImVec4
    local ImVec2 = imgui.ImVec2

    style.WindowPadding = imgui.ImVec2(8, 8)
    style.WindowRounding = 6
    style.ChildRounding = 5
    style.FramePadding = imgui.ImVec2(5, 3)
    style.FrameRounding = 3.0
    style.ItemSpacing = imgui.ImVec2(5, 4)
    style.ItemInnerSpacing = imgui.ImVec2(4, 4)
    style.IndentSpacing = 21
    style.ScrollbarSize = 10.0
    style.ScrollbarRounding = 13
    style.GrabMinSize = 8
    style.GrabRounding = 1
    style.WindowTitleAlign = imgui.ImVec2(0.5, 0.5)
    style.ButtonTextAlign = imgui.ImVec2(0.5, 0.5)

    colors[clr.Text]                   = ImVec4(0.95, 0.96, 0.98, 1.00);
    colors[clr.TextDisabled]           = ImVec4(0.29, 0.29, 0.29, 1.00);
    colors[clr.WindowBg]               = ImVec4(0.14, 0.14, 0.14, 1.00);
    colors[clr.ChildBg]                = ImVec4(0.12, 0.12, 0.12, 1.00);
    colors[clr.PopupBg]                = ImVec4(0.08, 0.08, 0.08, 0.94);
    colors[clr.Border]                 = ImVec4(0.14, 0.14, 0.14, 1.00);
    colors[clr.BorderShadow]           = ImVec4(1.00, 1.00, 1.00, 0.10);
    colors[clr.FrameBg]                = ImVec4(0.22, 0.22, 0.22, 1.00);
    colors[clr.FrameBgHovered]         = ImVec4(0.18, 0.18, 0.18, 1.00);
    colors[clr.FrameBgActive]          = ImVec4(0.09, 0.12, 0.14, 1.00);
    colors[clr.TitleBg]                = ImVec4(0.14, 0.14, 0.14, 0.81);
    colors[clr.TitleBgActive]          = ImVec4(0.14, 0.14, 0.14, 1.00);
    colors[clr.TitleBgCollapsed]       = ImVec4(0.00, 0.00, 0.00, 0.51);
    colors[clr.MenuBarBg]              = ImVec4(0.20, 0.20, 0.20, 1.00);
    colors[clr.ScrollbarBg]            = ImVec4(0.02, 0.02, 0.02, 0.39);
    colors[clr.ScrollbarGrab]          = ImVec4(0.36, 0.36, 0.36, 1.00);
    colors[clr.ScrollbarGrabHovered]   = ImVec4(0.18, 0.22, 0.25, 1.00);
    colors[clr.ScrollbarGrabActive]    = ImVec4(0.24, 0.24, 0.24, 1.00);
    colors[clr.CheckMark]              = ImVec4(1.00, 0.28, 0.28, 1.00);
    colors[clr.SliderGrab]             = ImVec4(1.00, 0.28, 0.28, 1.00);
    colors[clr.SliderGrabActive]       = ImVec4(1.00, 0.28, 0.28, 1.00);
    colors[clr.Button]                 = ImVec4(0.76, 0.16, 0.16, 1.00);
    colors[clr.ButtonHovered]          = ImVec4(1.00, 0.39, 0.39, 1.00);
    colors[clr.ButtonActive]           = ImVec4(1.00, 0.21, 0.21, 1.00);
    colors[clr.Header]                 = ImVec4(1.00, 0.28, 0.28, 1.00);
    colors[clr.HeaderHovered]          = ImVec4(1.00, 0.39, 0.39, 1.00);
    colors[clr.HeaderActive]           = ImVec4(1.00, 0.21, 0.21, 1.00);
    colors[clr.ResizeGrip]             = ImVec4(1.00, 0.28, 0.28, 1.00);
    colors[clr.ResizeGripHovered]      = ImVec4(1.00, 0.39, 0.39, 1.00);
    colors[clr.ResizeGripActive]       = ImVec4(1.00, 0.19, 0.19, 1.00);
    colors[clr.Tab]                    = ImVec4(0.09, 0.09, 0.09, 1.00);
    colors[clr.TabHovered]             = ImVec4(0.58, 0.23, 0.23, 1.00);
    colors[clr.TabActive]              = ImVec4(0.76, 0.16, 0.16, 1.00);
    colors[clr.Button]                 = ImVec4(0.40, 0.39, 0.38, 0.16);
    colors[clr.ButtonHovered]          = ImVec4(0.40, 0.39, 0.38, 0.39);
    colors[clr.ButtonActive]           = ImVec4(0.40, 0.39, 0.38, 1.00);
    colors[clr.PlotLines]              = ImVec4(0.61, 0.61, 0.61, 1.00);
    colors[clr.PlotLinesHovered]       = ImVec4(1.00, 0.43, 0.35, 1.00);
    colors[clr.PlotHistogram]          = ImVec4(1.00, 0.21, 0.21, 1.00);
    colors[clr.PlotHistogramHovered]   = ImVec4(1.00, 0.18, 0.18, 1.00);
    colors[clr.TextSelectedBg]         = ImVec4(1.00, 0.32, 0.32, 1.00);
    colors[clr.ModalWindowDimBg]   = ImVec4(0.26, 0.26, 0.26, 0.60);
end
