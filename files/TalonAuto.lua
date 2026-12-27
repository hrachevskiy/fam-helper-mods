script_name('Talon Auto')
script_version('1.0-pf1')
-- Правки для Fam Helper: после перезагрузки мода клавиша ALT отпускается, лишнее сообщение убрано.

local sampev = require 'lib.samp.events'

local enabled = false
local next_alt = 0

-- ==============================
-- TURBO НАСТРОЙКИ
-- ==============================

local ALT_INTERVAL = 0.025
local ALT_HOLD = 0.010


function main()

    while not isSampLoaded() or not isSampfuncsLoaded() do
        wait(100)
    end

    sampRegisterChatCommand("talon", toggleTalon)

    while true do
        wait(0)

        if enabled
        and not sampIsDialogActive()
        and not sampIsChatInputActive()
        and os.clock() >= next_alt
        then

            -- ALT
            setVirtualKeyDown(0x12, true)
            wait(ALT_HOLD * 1000)
            setVirtualKeyDown(0x12, false)

            next_alt = os.clock() + ALT_INTERVAL
        end
    end
end


-- ==============================
-- /talon
-- ==============================

function toggleTalon()

    enabled = not enabled

    if enabled then

        next_alt = 0

        sampAddChatMessage(
            "{00FF00}[TalonAuto] TURBO ВКЛЮЧЕН",
            -1
        )

    else

        setVirtualKeyDown(0x12, false)

        sampAddChatMessage(
            "{FF0000}[TalonAuto] ВЫКЛЮЧЕН",
            -1
        )
    end
end


-- ==============================
-- ДИАЛОГИ
-- ==============================

function sampev.onShowDialog(dialogId, style, title, button1, button2, text)

    if not enabled then
        return
    end


    -- ==============================
    -- 1449
    -- ОБМЕН ГРАЖДАНСКИХ ТАЛОНОВ
    -- ==============================

    if dialogId == 1449 then

        -- индекс 4
        sampSendDialogResponse(
            1449,
            1,
            4,
            ""
        )

        -- Следующий ALT можно практически сразу
        next_alt = os.clock() + 0.01

        return false
    end


    -- ==============================
    -- 8672
    -- 10 AZ COINS
    -- ==============================

    if dialogId == 8672 then

        -- индекс 3
        sampSendDialogResponse(
            8672,
            1,
            3,
            ""
        )

        -- Минимальная пауза для сервера
        next_alt = os.clock() + 0.015

        return false
    end


    -- ==============================
    -- 0
    -- УСПЕШНЫЙ ОБМЕН
    -- ==============================

    if dialogId == 0 then

        -- ПРИНЯТЬ
        sampSendDialogResponse(
            0,
            1,
            -1,
            ""
        )

        -- Следующий ALT
        next_alt = os.clock() + 0.015

        return false
    end
end


-- ==============================
-- НЕДОСТАТОК ТАЛОНОВ
-- ==============================

function sampev.onServerMessage(color, text)

    if not enabled then
        return
    end

    if text:find("У тебя недостаточно гражданских талонов") then

        enabled = false

        setVirtualKeyDown(0x12, false)

        sampAddChatMessage(
            "{FF0000}[TalonAuto] ТАЛОНЫ ЗАКОНЧИЛИСЬ — ОСТАНОВЛЕН.",
            -1
        )
    end
end
function onScriptTerminate(scr)
    if scr == thisScript() and enabled then setVirtualKeyDown(0x12, false) end
end
