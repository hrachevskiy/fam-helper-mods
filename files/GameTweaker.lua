


script_author = "Gorskin"
script_name = "[GT]"
script_version = "1.5.2"
script_properties('work-in-pause')

--============================== [ Require Lib ] ==============================
local ffi = require("ffi")

local success, imgui = pcall(require, "mimgui")
if not success then
    print("Отсутствует библиотека: \"mimgui\"")
end

local success, vkeys = pcall(require, "vkeys")
if not success then
    print("Отсутствует библиотека: \"vkeys\"")
end

-- Правки для Fam Helper: не нужны libtcc, lfs, SAMemory и sampapi (список файлов читает сам MoonLoader,
-- режим камеры берётся прямо из памяти). Убрано одно исправление плавания, оно требовало libtcc.
-- Шрифт и логотипы ставит хелпер. Звуки оружия работают, если есть папка moonloader/GameTweaker/GENRL.
local lfs = {}
function lfs.dir(directory)
    local names = {}
    local handle, name = findFirstFile(directory .. '\\*')
    if handle and name then
        while name do
            names[#names + 1] = name
            name = findNextFile(handle)
        end
        findClose(handle)
    end
    local i = 0
    return function() i = i + 1 return names[i] end
end
local PF_DIR = getWorkingDirectory() .. '\\lib\\pride_fam\\mods\\gametweaker'
for _, d in ipairs({ '', '\\IE-presets', '\\timecyc' }) do
    local p = getWorkingDirectory() .. '\\GameTweaker' .. d
    if not doesDirectoryExist(p) then createDirectory(p) end
end

local success, hotkey = pcall(require, "mimgui_hotkeys")
if not success then
    print("Отсутствует библиотека: \"mimgui_hotkeys\" - скачать: https://www.blast.hk/threads/178867/")
end

local success, memory = pcall(require, "memory")
if not success then
    print("Отсутствует библиотека: \"memory\"")
end

local okApi, SCNetGame = pcall(function()
    local sampapi = require("sampapi")
    sampapi.require("CPlayerPool", true)
    return sampapi.require("CNetGame", true)
end)
-- номер режима камеры: CCamera 0xB6F028, камеры с 0x174 по 0x238 байт, режим по смещению 0xC
local function cameraMode(i) return readMemory(0xB6F1A8 + i * 0x238, 2, false) end
local CAM = { AIMING = 0x5, SNIPER = 0x7, ROCKET = 0x8, CAMERA = 0x2E, ROCKET_HS = 0x33, AIMWEAPON = 0x35, ATTACHED = 0x41 }

local encoding = require("encoding")
encoding.default = "CP1251"
local u8 = encoding.UTF8

local wm = require("windows.message")

local success, fa = pcall(require, "fAwesome5")
if not success then
    print("Отсутствует библиотека: \"fAwesome5\"")
end

local inicfg = require("inicfg")

-- [ memory funcs (fix for moonloader v. 0.27)]
function memory_getfloat(adr, prot)
    return representIntAsFloat(readMemory(adr, 4, prot))
end

function memory_setfloat(adr, value, prot)
    return writeMemory(adr, 4, representFloatAsInt(value), prot)
end

--============================== [ ImTypes ] ==============================
local new, str, sizeof = imgui.new, ffi.string, ffi.sizeof
--=========================================================================

local weaponSoundDelayPainAndHit = {[9] = 200, [37] = 900, } -- ugenrl
local weaponSoundDelayGuns = {[38] = 50,}
local soundsDir = "moonloader/GameTweaker/genrl/" -- ugenrl
local sizeX, sizeY = getScreenResolution()

local UI = {
    main = new.bool(false),
    tcyc = new.bool(false),
    tws = new.bool(false),
}

------------------------[ Config ] -------------------
local directIni = "GameTweaker.ini"
local ini = inicfg.load({
    settings = {
        paralandingfix = true,
        sightObjectsFix = false,
        no3dTextPlayers = false,
        no3dTextVehicles = false,
        swingingfix = false,
        aisens = false,
        swimFix = false,
        camera = 0.80,
        aiming = 0.40,
        aimingSniper = 0.22,
        debug_info = false,
        fastquit = false,
        vehCameraTweak = false,
        givemebrightness = false,
        reflections = false,
        currentLogo = 1,
        currentpreset = "Default.json",
        openmenukeys = "[18,74]",
        nickdistance = 8,
        noradio = true,
        shownicks = false,
        showhp = false,
        showchat = false,
        showhud = false,
        nowind = false,
        weather = 1,
        otweather = 0,
        doweather = 10,
        hours = 12,
        min = 0,
        miliseconds = 1000,
        sync_time = false,
        gtatime = false,
        gtaweather = false,
        noRain = false,
        noFog = false,
        noSandstorm = false,
        drawdist = 270.0,
        drawdistair = 1000.0,
        drawdistpara = 500.0,
        drawweapondist = 1.0,
        fog = 20.0,
        lod = 280.0,
        speedinputsmap = 21.0,
        effects_manager = false,
        blockweather = false,
        blocktime = false,
        givemedist = false,
        targetblip = true,
        renderammo = false,
        nocrosshaireditsize = false,
        antiblockedplayer = false,
        chatt = false,
        unlimitfps = false,
        sounds = true,
        intmusic = true,
        helptext = false,
        audiostream = true,
        fixblackroads = false,
        ovalityCorrection = false,
        longarmfix = false,
        pedshadows = false,
        poleshadows = false,
        bestshadows = false,
        vehshadows = false,
        givemedistnames = false,
        playersDist = 90.0,
        waterfixquadro = false,
        intrun = false,
        shadowedit = false,
        mapzoom = false,
        mapzoomvalue = 280.0,
        shadowcp = 0,
        shadowlight = 0,
        animmoney = 2,
        sunfix = false,
        radarfix = false,
        roundedRadarSize = 1.0,
        radarWidth = 94.0,
        radarHeight = 76.0,
        radarPosX = 40.0,
        radarPosY = 104.0,
        radaralpha = 255.0,
        fullmenuheight = 480.0,
        fullmenuwidth = 640.0,
        forceaniso = false,
        mapzoomfixer = false,
        fixloadmap = false,
        dual_monitor_fix = false,
        radar_color_fix = false,
        brightness = 128,
        distobjects_stolb_fonars = 30.0,
        distobjects_musor = 10.0,
        moneyzerofix = false,
        givemedistobj = false,
        fullmenuimage = false,
        smalliconsradar = false,
        vehloddist = 200.0,
        nohealthflick = true,
        treepitching = false,
        fixbloodwood = false,
        aspectratio_status = false,
        aspectratio = 1.25,
        fontmoneyborder = 2,
        refreshratefix = false,
        osnov_icon = 7.0,
        quadro_icon_size = 1.4,
        quadro_icon_border = 1.4,
        trianglev_icon_size = 1.4,
        trianglev_icon_border = 1.4,
        trianglen_icon_size = 1.4,
        trianglen_icon_border = 1.4,
        player_icon_size = 8.0,
        arrowmap_size = 10.0,
        recolorerFuncOn = true,
        recolorer = false,
        patchduck = false,
        FixArrowPassMotoBike = false,
        radrarnorth = false,
        anticrash = false,
        EditPatrons = false,
        posPatronsX = 47.0,
        posPatronsY = 43.0,
        sizePatronsX = 0.3,
        sizePatronsY = 0.7,
        EditHealth = false,
        posHealthX = -141.0,
        posHealthY = 77.0,
        sizeHealthX = 109.0,
        sizeHealthY = 9.0,
        healthborder = true,
        EditMoney = false,
        posMoneyX = -32.0,
        posMoneyY = 89.0,
        sizeMoneyX = 0.550,
        sizeMoneyY = 1.1,
        EditBreath = false,
        posBreathX = -94.0,
        posBreathY = 62.0,
        sizeBreathX = 62.0,
        sizeBreathY = 9.0,
        breathborder = true,
        eternalBreath = false,
        EditArmor = false,
        eternalArmor = false,
        posArmorX = -94.0,
        posArmorY = 48.0,
        sizeArmorX = 62,
        sizeArmorY = 9,
        armorborder = true,
        EditWeapon = false,
        posWeaponX = -32.0,
        posWeaponY = 20.0,
        sizeWeaponX = 47.0,
        sizeWeaponY = 58.0,
        EditWanted = false,
        posWantedX = -29.0,
        posWantedY = 114.0,
        sizeWantedX = 0.60,
        sizeWantedY = 1.21,
        spaceWanted = 18.0,
        eternalwanted = false,
        fontmoneystyle = 3,
        fontammostyle = 0,
        fontmenubasestyle = 2,
        fontmenuheaderstyle = 0,
        fontmenutumblerstyle = 2,
        EditClock = false,
        DrawClock = false,
        posClockX = -32.0,
        posClockY = 22.0,
        sizeClockX = 0.55,
        sizeClockY = 1.10,
        fontstyleclock = 3,
        fontoutlineclock = 2,
        vehiclenames = false,
        areanames = false,
        framelimiter = true,
    },
    effects_manager = {
        noPointLight = false,
        MotionBlur = false,
        MotionBlurIntensity = 24,
        noplaneline = false,
        tiretracks = false,
        nobirds = false,
        nocloudbig = false,
        nocloudsmall = false,
        nocloudhorizont = false,
        postfx = false,
        nosparks = false,
        nowaterfog = false,
        nogunfire = false,
        nogunsmoke = false,
        nofxsystem = false,
        noblood = false,
        noexhaust = false,
        noSmokeCplane = false,
        wheelsand = false,
        wheeldust = false,
        wheelmud = false,
        wheelgravel = false,
        wheelgrass = false,
        wheelspray = false,
        nodust = false,
        gunshell = false,
        teargas = false,
        footprints = false,
        vehsparks = false,
        vehtaxilight = false,
        swim = false,
        vehdust = false,
        footdust = false,
        vehdmgdust = false,
        vehdmgsmoke = false,
        breakobject = false,
        nomorehaze = true,
        reflectionwater = false,
        fireworld = false,
        vehspec = false,
    },
    nop_samp_keys = {
        key_F1 = false,
        key_F4 = false,
        key_F7 = false,
        key_T = false,
        key_ALTENTER = false,
        key_PgUp_PgDn = false,
    },
    smart_fps = {
        pedfps = 300,
        vehfps = 300,
        boatfps = 300,
        motofps = 300,
        bikefps = 300,
        swimfps = 300,
        helifps = 300,
        planefps = 300,
        snipergunfps = 300,
        spraygunfps = 300,
    },
    cleaner = {
        autoclean = false,
        cleaninfo = false,
        limit = 900,
    },
    ugenrl_main = {
        enable = false,
        weapon = true,
        enemyWeapon = true,
        enemyWeaponDist = 70,
        hit = true,
        pain = true,
        kill = true,
        informers = true,
        mode = 0,
    },
    ugenrl_volume = {
        weapon = 1.00,
        hit = 1.00,
        pain = 1.00,
        kill = 1.00,
    },
    custom_nametags = {
        status = false,
        fontName = "Verdana", -- Название шрифта
        fontSize = 8, -- Размер шрифта
        fontFlag = 13,
    },
    ugenrl_sounds = {
        [22] = 'Colt-45.mp3',
        [23] = 'SDPistol.mp3',
        [24] = 'Deagle1.mp3',
        [25] = 'Shotgun.mp3',
        [26] = 'Shotgun.mp3',
        [27] = 'Shotgun.mp3',
        [28] = 'Uzi.mp3',
        [29] = 'MP5.mp3',
        [30] = 'AK.mp3',
        [31] = 'M4.1.mp3',
        [32] = 'TEC-9.mp3',
        [33] = 'Rifle.mp3',
        [34] = 'Rifle.mp3',
        [35] = 'RPG.mp3',
        [36] = 'RPG.mp3',
        [38] = 'Minigun.mp3',
        hit = 'Bell.mp3',
        pain = 'Painmale.mp3',
    },
    fixtimecyc = {
        active = false,
        allambient = 0.800,
        objambient = 0.800,
        worldambientR = 0.800,
        worldambientG = 0.800,
        worldambientB = 0.800,
    },
    commands = {
        openmenu = "/gmenu",
        settime = "/st",
        setweather = "/sw",
        opentimecyccreator = "/cyc",
        blockservertime = "/bt",
        blockserverweather = "/bw",
        givemedist = "/givemedist",
        givemedistnames = "/givemedistnames",
        drawdistance = "/dd",
        drawdistanceair = "/ddair",
        drawdistancepara = "/ddpara",
        fogdistance = "/fd",
        loddistance = "/ld",
        shownicks = "/sname",
        showhp = "/shp",
        showchat = "/showchat",
        showhud = "/showhud",
        fpslock = "/fpslock",
        postfx = "/postfx",
        autocleaner = "/accl",
        cleanmemory = "/ccl",
        cleaninfo = "/cclinfo",
        setmbforautocleaner = "/setccl",
        editcrosshair = "/ech", 
        tws = "/tws",
        ntgs = "/ntgs",
        givemedistobj = "/givemedistobj",
        setfps = "/setfps",
        vehfps = "/vehfps",
        bikefps = "/bikefps",
        motofps = "/motofps",
        boatfps = "/boatfps",
        planefps = "/planefps",
        helifps = "/helifps",
        swimfps = "/swimfps",
        snipergunfps = "/sniperfps",
        spraygunfps = "/sprayfps"
    },
    --=======================[[Кастомная тема, конфиг]]=====================
    borderchild = { draw = false,},
    PLeftUp = { r = 0.133, g = 0.62, b = 1, a = 0.735,},
    PLeftDown = { r = 0.133, g = 0.62, b = 1, a = 0.733,},
    PRightUp = { r = 0, g = 0, b = 0, a = 0,},
    PRightDown = { r = 0, g = 0, b = 0, a = 0,},
    WindowBG = { r = 0, g = 0, b = 0, a = 0.825,},
    BaseColor = { r = 0.183, g = 0.461, b = 0.678, a = 1.00,},
    СolorChildMenu = { r = 0.133, g = 0.62, b = 1, a = 0.733,},
    ColorFoneImg = { r = 0.06, g = 0.06, b = 0.06, a = 0.834,},
    ColorNavi = { r = 0, g = 0, b = 0, a = 0.213,},
    ColorTop = { r = 0, g = 0, b = 0, a = 1.00,},
    ActiveText = { r = 1.00, g = 1.00, b = 1.00, a = 1.00,},
    PassiveText = { r = 1.00, g = 1.00, b = 1.00, a = 1.00,},
    ColorText = { r = 1.00, g = 1.00, b = 1.00, a = 1.00,},
    FrameBg = { r = 0.053, g = 0.08, b = 0.277, a = 1.00,},
    FrameBgHovered = { r = 0.304, g = 0.281, b = 0.945, a = 0.694,},
    FrameBgActive = { r = 0.398, g = 0.329, b = 0.953, a = 0.936,},
    CheckMark = { r = 0.502, g = 0.455, b = 1.00, a = 1.00,},
    SliderGrab = { r = 0.33, g = 0.33, b = 0.33, a = 1.00,},
    SliderGrabActive = { r = 0.347, g = 0.17, b = 1.00, a = 1.00,},
    Button = { r = 0.54, g = 0.396, b = 1.00, a = 1.00,},
    ButtonHovered = { r = 0.562, g = 0.281, b = 1.00, a = 0.635,},
    ButtonActive = { r = 0.386, g = 0.289, b = 1.00, a = 1.00,},
    Header = { r = 0.439, g = 0.264, b = 1.00, a = 1.00,},
    HeaderHovered = { r = 0.389, g = 0.332, b = 1.00, a = 0.477,},
    HeaderActive = { r = 0.376, g = 0.336, b = 1.00, a = 1.00,},
    ScrollbarBg = { r = 0.386, g = 0.268, b = 1.00, a = 0.635,},
    ScrollbarGrab = { r = 0.521, g = 0.349, b = 1.00, a = 1.00,},
    ScrollbarGrabHovered = { r = 0.434, g = 0.345, b = 1.00, a = 1.00,},
    ScrollbarGrabActive = { r = 0.441, g = 0.289, b = 1.00, a = 1.00,},
    logocolor = { r = 0.133, g = 0.62, b = 1, a = 0.733,},
    BeginColor = { r = 1.00, g = 1.00, b = 1.00, a = 1.00,},
    mainBoxColor = { r = 0.133, g = 0.62, b = 1, a = 0.299,},
    mainBoxColorUP = { r = 0.0, g = 0.0, b = 0.0, a = 0.00,},


    --=============================================================================


}, directIni)
inicfg.save(ini, directIni)


function save()
    inicfg.save(ini, directIni)
end

----------------------------------------{Json}-----------------------------------------

function formatterJson(data, options)
    local function pretty(dataStr, spaces)
        local spaces = spaces ~= nil and string.rep(' ', spaces) or '\t' 
        local result = ''
        local level = 0
        local in_string = false
        
        for i = 1, #dataStr do
            local c = dataStr:sub(i, i)
        
            if c == '{' or c == '[' then
                level = level + 1
                result = result .. c .. '\n' .. string.rep(spaces, level)
            elseif c == '}' or c == ']' then
                level = level - 1
                result = result .. '\n' .. string.rep(spaces, level) .. c
            elseif c == ',' then
                result = result .. c
                if not in_string then
                    result = result .. '\n' .. string.rep(spaces, level)
                end
            elseif c == ':' then
                result = result .. ': '
            else
                result = result .. c
                if c == '"' then
                    in_string = not in_string
                end
            end
        end
        
        return result
    end

    local options = options or { }
    local data = type(data) == 'table' and encodeJson(data) or data
    local dataStr = pretty(data, options['spaces'])

    return dataStr
end

local IEPresets = {
    Money = {
        posMoneyX=-32,
        fontmoneyborder=2,
        animmoney=2,
        sizeMoneyY=1.1,
        EditMoney=true,
        moneyzerofix=false,
        fontmoneystyle=3,
        sizeMoneyX=0.55,
        posMoneyY=89,
    },
    Radar = {
        radaralpha=255,
        radarPosX=40,
        radarfix=true,
        smalliconsradar=false,
        roundedRadarSize=1.0,
        radarWidth=76,
        radar_color_fix=false,
        radarPosY=104,
        radarHeight=94,
        trianglev_icon_border=1.4,
        trianglen_icon_size=1.4,
        player_icon_size=7.0,
        smalliconsradar=false,
        quadro_icon_size=1.4,
        trianglen_icon_border=1.4,
        quadro_icon_border=1.4,
        trianglev_icon_size=1.4,
        osnov_icon=7.5,
        arrowmap_size=10,
        radrarnorth=false,
        Type=0,
        radardisc=false,
    },
    Health = {
        nohealthflick=false,
        healthborder=true,
        sizeHealthY=9,
        posHealthY=77,
        posHealthX=-141,
        sizeHealthX=109,
        EditHealth=true,
        oneHundredAndSixtyHPbar=false,
    },
    Armor = {
        EditArmor=true,
        posArmorX=-94,
        posArmorY=48,
        sizeArmorX =62,
        sizeArmorY =9,
        eternalArmor=false,
        armorborder=true,
    },
    Wanted = {
        spaceWanted=18,
        sizeWantedY=1.21,
        sizeWantedX=0.6,
        posWantedX=-29,
        EditWanted=true,
        eternalwanted=false,
        posWantedY=114,
    },
    Crosshair = {
        crosshairSizeX=64.0,
        crosshairSizeY=64.0,
        nocrosshaireditsize=false,
    },
    Patrons = {
        sizePatronsY=0.7,
        posPatronsY=43,
        EditPatrons=true,
        sizePatronsX=0.3,
        posPatronsX=47,
        renderammo=false,
        fontammostyle=1,
        singleclip = false,
        EternalPatrons = false,
    },
    MenuPause = {
        beginmenu=false,
        fullmenuheight=480,
        fontmenubasestyle=2,
        fullmenuwidth=640,
        fontmenutumblerstyle=2,
        fontmenuheaderstyle=0,
        fullmenuimage=false,
        speedinputsmap=21.00,
        mapzoomvalue=300,
        mapzoomfixer=true,
        fixloadmap=true,
        mapzoom=true,
        helptext=false,
        arrowicon_menu=false,
        gxtEntryEditor=false,
        beginText="Меню паузы",
        useMynameInBeginMenu=false,
        resume ="Продолжить",
        start_new_game="Начать новую игру",
        map="Карта",
        stats="Статистика",
        brief="Сводка",
        settings="Настройки",
        quitGame="Выйти из игры",
    },
    Breath = {
        posBreathX=-94,
        EditBreath=true,
        sizeBreathY=9,
        breathborder=true,
        eternalBreath=false,
        sizeBreathX=62,
        posBreathY=62,
    },
    Weapon = {
        sizeWeaponY=58,
        posWeaponX=-32,
        posWeaponY=20,
        sizeWeaponX=47,
        EditWeapon=true,
    },
    Clock = {
        posClockX=-32,
        fontstyleclock=2,
        fontoutlineclock=2,
        sizeClockX=0.55,
        posClockY=22,
        DrawClock=false,
        EditClock=true,
        sizeClockY=1.1,
    },
    Other = {
        showhud=false,
        showchat=false,
        targetblip=true,
    },
    Recolorer = {
        Recolorer = false,
        Health = -6222836,
        Armor = -1,
        Stars = -2851328,
        Patrons = -3543041,
        PlayerHealth = -65536,
        PlayerHealth2 = -15461356,
        PlayerArmor = -1,
        PlayerArmor2 = -15461356,
        Money = -16751862,
    },
    HPHud = {
        Status = false,
        fonts = 3,
        hptext = false,
        posX = 609.70,
        posY = 66.0,
        Color = "0xFFFFFFFF",
        sizeX = 0.250,
        sizeY = 1.000,
    },
    ArmorHud = {
        Status = false,
        fonts = 3,
        armortext = false,
        posX = 609.70,
        posY = 44.30,
        Color = "0xFFFFFFFF",
        sizeX = 0.250,
        sizeY = 1.000,
    },
}

local txtFiles = {}  -- Таблица для хранения названий файлов

function getJson()
    if not doesDirectoryExist(getWorkingDirectory().."\\GameTweaker\\IE-presets") then
        createDirectory(getWorkingDirectory().."\\GameTweaker\\IE-presets")
    end
    if doesFileExist(getWorkingDirectory().."\\GameTweaker\\IE-presets\\"..ini.settings.currentpreset) then
        local jsfile = getWorkingDirectory().."\\GameTweaker\\IE-presets\\"..ini.settings.currentpreset
        local file = io.open(jsfile, "r") -- Открываем файл в режиме чтения
        a = file:read("*a") -- Читаем файл, там у нас таблица
        file:close() -- Закрываем
        preset = decodeJson(a) -- Читаем нашу JSON-Таблицу
        local file = io.open(jsfile, "w")
        file:write(formatterJson(preset))
        file:flush() -- Сохраняем
        file:close() -- Закрываем
    else
        local file = io.open(getWorkingDirectory().."\\GameTweaker\\IE-presets\\"..ini.settings.currentpreset, "a+") -- открываем и создаем файл
        file:close() -- закрываем, это если не будет файла то он создатся. Да да это гениально!
        local file = io.open(getWorkingDirectory().."\\GameTweaker\\IE-presets\\"..ini.settings.currentpreset, "w")
        file:write(formatterJson(IEPresets)) -- Записываем нашу таблицу
        file:flush() -- Сохраняем
        file:close() -- Закрываем
        getJson()
    end
end
getJson()

function jsonExist(table)
    for key, value in pairs(table) do
        for subkey, subvalue in pairs(value) do
            if preset[key][subkey] == nil then
                preset[key][subkey] = subvalue
            end
        end
    end
end
jsonExist(IEPresets)

function saveJson(table)
    if table == "preset" then
        local file = io.open(getWorkingDirectory().."\\GameTweaker\\IE-presets\\"..ini.settings.currentpreset, "w")
        file:write(formatterJson(preset))
        file:flush() -- Сохраняем
        file:close() -- Закрываем
    end
end

local function explode_rgba(argb)-- преобразовать цвет из конфига в виде 0xFF - alpha FFFFFF - white в r,g,b,a для coloredit
    local a = bit.band(bit.rshift(argb, 24), 0xFF) / 255
    local r = bit.band(bit.rshift(argb, 16), 0xFF) / 255
    local g = bit.band(bit.rshift(argb, 8), 0xFF) / 255
    local b = bit.band(argb, 0xFF) / 255
    return r, g, b, a
end

-----------------------------------------------------------------------------------------------
local tbmtext = {
    u8"Быстрая",
    u8"Без анимации",
    u8"Стандартная",
}
local tmtext = imgui.new['const char*'][#tbmtext](tbmtext)

local gmodetext = {
    u8"Only Genrl",
    u8"Game Sounds + Genrl",
    u8"Game Sounds + Bell + Kill",
}
local gmodechar = imgui.new['const char*'][#gmodetext](gmodetext)

local fontmoneybordertext = {
    u8"Без обводки",
    u8"Тонкая",
    u8"Cтандартная",
}
local fontmoneyborderchar = imgui.new['const char*'][#fontmoneybordertext](fontmoneybordertext)

local fontstyletext = {
    u8"FONT_GOTHIC",
    u8"FONT_SUBTITLES",
    u8"FONT_MENU",
    u8"FONT_PRICEDOWN",
}
local fontstylechar = imgui.new['const char*'][#fontstyletext](fontstyletext)
local fontoutlineclockchar = imgui.new['const char*'][#fontmoneybordertext](fontmoneybordertext)

local radarTypeText = {
    u8"Стандартный",
    u8"Круглый",
    u8"Квадратный",
    u8"Definitive Edition (В разработке!)",
}
local radarTypeChar = imgui.new['const char*'][#radarTypeText](radarTypeText)
------------------------------------------------------------------------------------------------

local CNTrenderFont = renderCreateFont(ini.custom_nametags.fontName, ini.custom_nametags.fontSize, ini.custom_nametags.fontFlag)
local sliders = {}
local checkboxes = {}
local buffers = {}
local icolors = {}

function imgui_Data()
    -------------------------- [sliders] --------------------------
    sliders.weather = new.int(tonumber(ini.settings.weather))
    sliders.doweather = new.int(tonumber(ini.settings.doweather))
    sliders.otweather = new.int(tonumber(ini.settings.otweather))
    sliders.miliseconds = new.int(tonumber(ini.settings.miliseconds))
    sliders.hours = new.int(tonumber(ini.settings.hours))
    sliders.min = new.int(tonumber(ini.settings.min))
    sliders.drawdist = new.float(tonumber(ini.settings.drawdist))
    sliders.drawdistair = new.float(tonumber(ini.settings.drawdistair))
    sliders.drawdistpara = new.float(tonumber(ini.settings.drawdistpara))
    sliders.fog = new.float(tonumber(ini.settings.fog))
    sliders.lod = new.float(tonumber(ini.settings.lod))
    sliders.playersDist = new.float(tonumber(ini.settings.playersDist))
    sliders.drawweapondist = new.float(tonumber(ini.settings.drawweapondist))
    sliders.allambient = new.float(tonumber(ini.fixtimecyc.allambient))
    sliders.objambient = new.float(tonumber(ini.fixtimecyc.objambient))
    sliders.shadowcp = new.int(tonumber(ini.settings.shadowcp))
    sliders.shadowlight = new.int(tonumber(ini.settings.shadowlight))
    sliders.aspectratio = new.float(tonumber(ini.settings.aspectratio))
    sliders.limitmem = new.int(tonumber(ini.cleaner.limit))
    sliders.MotionBlurIntensity = new.int(tonumber(ini.effects_manager.MotionBlurIntensity))
    sliders.mapzoomvalue = new.float(tonumber(preset["MenuPause"]["mapzoomvalue"]))
    sliders.roundedRadarSize = new.float(tonumber(preset["Radar"]["roundedRadarSize"]))
    
    sliders.radaralpha = new.float(tonumber(preset["Radar"]["radaralpha"]))
    sliders.radarw = new.float(tonumber(preset["Radar"]["radarWidth"]))
    sliders.radarh = new.float(tonumber(preset["Radar"]["radarHeight"]))
    sliders.radarposx = new.float(tonumber(preset["Radar"]["radarPosX"]))
    sliders.radarposy = new.float(tonumber(preset["Radar"]["radarPosY"]))
    sliders.brightness = new.int(tonumber(ini.settings.brightness))
    
    sliders.hpposX = new.float(tonumber(preset["HPHud"]["posX"]))
    sliders.hpposY = new.float(tonumber(preset["HPHud"]["posY"]))
    sliders.hpSizeX = new.float(tonumber(preset["HPHud"]["sizeX"]))
    sliders.hpSizeY = new.float(tonumber(preset["HPHud"]["sizeY"]))
    
    sliders.armorhudPosX = new.float(tonumber(preset["ArmorHud"]["posX"]))
    sliders.armorhudPosY = new.float(tonumber(preset["ArmorHud"]["posY"]))
    sliders.armorhudSizeX = new.float(tonumber(preset["ArmorHud"]["sizeX"]))
    sliders.armorhudSizeY = new.float(tonumber(preset["ArmorHud"]["sizeY"]))

    sliders.distobjects_stolb_fonars = new.float(tonumber(ini.settings.distobjects_stolb_fonars))
    sliders.distobjects_musor = new.float(tonumber(ini.settings.distobjects_musor))
    sliders.nickdistance = new.float(tonumber(ini.settings.nickdistance))
    sliders.custom_nametags_fontSize = new.int(tonumber(ini.custom_nametags.fontSize))
    sliders.custom_nametags_fontFlag = new.int(tonumber(ini.custom_nametags.fontFlag))
    sliders.vehloddist = new.float(tonumber(ini.settings.vehloddist))
    sliders.speedinputsmap = new.float(tonumber(preset["MenuPause"]["speedinputsmap"]))

    sliders.osnov_icon = new.float(tonumber(preset["Radar"]["osnov_icon"]))
    sliders.quadro_icon_size = new.float(tonumber(preset["Radar"]["quadro_icon_size"]))
    sliders.quadro_icon_border = new.float(tonumber(preset["Radar"]["quadro_icon_border"]))
    sliders.trianglev_icon_size = new.float(tonumber(preset["Radar"]["trianglev_icon_size"]))
    sliders.trianglev_icon_border = new.float(tonumber(preset["Radar"]["trianglev_icon_border"]))
    sliders.trianglen_icon_size = new.float(tonumber(preset["Radar"]["trianglen_icon_size"]))
    sliders.trianglen_icon_border = new.float(tonumber(preset["Radar"]["trianglen_icon_border"]))
    sliders.player_icon_size = new.float(tonumber(preset["Radar"]["player_icon_size"]))
    sliders.arrowmap_size = new.float(tonumber(preset["Radar"]["arrowmap_size"]))


    ----------------------------------------------------------
    sliders.pedfps = new.int(tonumber(ini.smart_fps.pedfps))
    sliders.vehfps = new.int(tonumber(ini.smart_fps.vehfps))
    sliders.boatfps = new.int(tonumber(ini.smart_fps.boatfps))
    sliders.motofps = new.int(tonumber(ini.smart_fps.motofps))
    sliders.bikefps = new.int(tonumber(ini.smart_fps.bikefps))
    sliders.swimfps = new.int(tonumber(ini.smart_fps.swimfps))
    sliders.helifps = new.int(tonumber(ini.smart_fps.helifps))
    sliders.planefps = new.int(tonumber(ini.smart_fps.planefps))
    sliders.snipergunfps = new.int(tonumber(ini.smart_fps.snipergunfps))
    sliders.spraygunfps = new.int(tonumber(ini.smart_fps.spraygunfps))
    -------------------------------------------------------


    sliders.camera = new.float(ini.settings.camera)
    sliders.aiming = new.float(ini.settings.aiming)
    sliders.aimingSniper = new.float(ini.settings.aimingSniper)


    ------------------------- [ugenrl] ---------------------------------
    sliders.weapon_volume_slider = new.float(tonumber(ini.ugenrl_volume.weapon))
    sliders.hit_volume_slider = new.float(tonumber(ini.ugenrl_volume.hit))
    sliders.pain_volume_slider = new.float(tonumber(ini.ugenrl_volume.pain))
    sliders.kill_volume_slider = new.float(tonumber(ini.ugenrl_volume.kill))
    sliders.enemyweapon_dist = new.int(tonumber(ini.ugenrl_main.enemyWeaponDist))
    --------------------------------------------------------------------

    ---------------------- [ редактор элементов интерфейса] --------
    sliders.posPatronsX = new.float(tonumber(preset["Patrons"]["posPatronsX"]))
    sliders.posPatronsY = new.float(tonumber(preset["Patrons"]["posPatronsY"]))
    sliders.sizePatronsX = new.float(tonumber(preset["Patrons"]["sizePatronsX"]))
    sliders.sizePatronsY = new.float(tonumber(preset["Patrons"]["sizePatronsY"]))

    sliders.posHealthX = new.float(tonumber(preset["Health"]["posHealthX"]))
    sliders.posHealthY = new.float(tonumber(preset["Health"]["posHealthY"]))
    sliders.sizeHealthX = new.float(tonumber(preset["Health"]["sizeHealthX"]))
    sliders.sizeHealthY = new.float(tonumber(preset["Health"]["sizeHealthY"]))

    sliders.posMoneyX = new.float(tonumber(preset["Money"]["posMoneyX"]))
    sliders.posMoneyY = new.float(tonumber(preset["Money"]["posMoneyY"]))
    sliders.sizeMoneyX = new.float(tonumber(preset["Money"]["sizeMoneyX"]))
    sliders.sizeMoneyY = new.float(tonumber(preset["Money"]["sizeMoneyY"]))

    sliders.posBreathX = new.float(tonumber(preset["Breath"]["posBreathX"]))
    sliders.posBreathY = new.float(tonumber(preset["Breath"]["posBreathY"]))
    sliders.sizeBreathX = new.float(tonumber(preset["Breath"]["sizeBreathX"]))
    sliders.sizeBreathY = new.float(tonumber(preset["Breath"]["sizeBreathY"]))

    sliders.posArmorX = new.float(tonumber(preset["Armor"]["posArmorX"]))
    sliders.posArmorY = new.float(tonumber(preset["Armor"]["posArmorY"]))
    sliders.sizeArmorX = new.float(tonumber(preset["Armor"]["sizeArmorX"]))
    sliders.sizeArmorY = new.float(tonumber(preset["Armor"]["sizeArmorY"]))

    sliders.posWeaponX = new.float(tonumber(preset["Weapon"]["posWeaponX"]))
    sliders.posWeaponY = new.float(tonumber(preset["Weapon"]["posWeaponY"]))
    sliders.sizeWeaponX = new.float(tonumber(preset["Weapon"]["sizeWeaponX"]))
    sliders.sizeWeaponY = new.float(tonumber(preset["Weapon"]["sizeWeaponY"]))

    sliders.posWantedX = new.float(tonumber(preset["Wanted"]["posWantedX"]))
    sliders.posWantedY = new.float(tonumber(preset["Wanted"]["posWantedY"]))
    sliders.sizeWantedX = new.float(tonumber(preset["Wanted"]["sizeWantedX"]))
    sliders.sizeWantedY = new.float(tonumber(preset["Wanted"]["sizeWantedY"]))
    sliders.spaceWanted = new.float(tonumber(preset["Wanted"]["spaceWanted"]))

    sliders.posClockX = new.float(tonumber(preset["Clock"]["posClockX"]))
    sliders.posClockY = new.float(tonumber(preset["Clock"]["posClockY"]))
    sliders.sizeClockX = new.float(tonumber(preset["Clock"]["sizeClockX"]))
    sliders.sizeClockY = new.float(tonumber(preset["Clock"]["sizeClockY"]))


    --------------------------- [checkboxes] ---------------------------
    checkboxes.paralandingfix = new.bool(ini.settings.paralandingfix)
    checkboxes.sightObjectsFix = new.bool(ini.settings.sightObjectsFix)
    checkboxes.swingingfix = new.bool(ini.settings.swingingfix)
    checkboxes.aisens = new.bool(ini.settings.aisens)
    checkboxes.aspectratio_status = new.bool(ini.settings.aspectratio_status)
    checkboxes.fastquit = new.bool(ini.settings.fastquit)
    checkboxes.vehCameraTweak = new.bool(ini.settings.vehCameraTweak)
    checkboxes.givemebrightness = new.bool(ini.settings.givemebrightness)
    checkboxes.swimFix = new.bool(ini.settings.swimFix)
    checkboxes.ovalityCorrection = new.bool(ini.settings.ovalityCorrection)
    checkboxes.borderchild_draw = new.bool(ini.borderchild.draw)
    checkboxes.anticrash = new.bool(ini.settings.anticrash)
    checkboxes.blockweather = new.bool(ini.settings.blockweather)
    checkboxes.blocktime = new.bool(ini.settings.blocktime)
    checkboxes.sync_time = new.bool(ini.settings.sync_time)
    checkboxes.gtatime = new.bool(ini.settings.gtatime)
    checkboxes.gtaweather = new.bool(ini.settings.gtaweather)
    checkboxes.noRain = new.bool(ini.settings.noRain)
    checkboxes.noFog = new.bool(ini.settings.noFog)
    checkboxes.noSandstorm = new.bool(ini.settings.noSandstorm)
    checkboxes.antiblockedplayer = new.bool(ini.settings.antiblockedplayer)
    checkboxes.chatt = new.bool(ini.settings.chatt)
    checkboxes.fixblackroads = new.bool(ini.settings.fixblackroads)
    checkboxes.longarmfix = new.bool(ini.settings.longarmfix)
    checkboxes.waterfixquadro = new.bool(ini.settings.waterfixquadro)
    checkboxes.intrun = new.bool(ini.settings.intrun)
    checkboxes.cleaninfo = new.bool(ini.cleaner.cleaninfo)
    checkboxes.mapzoom = new.bool(preset["MenuPause"]["mapzoom"])
    checkboxes.sunfix = new.bool(ini.settings.sunfix)
    checkboxes.radarfix = new.bool(preset["Radar"]["radarfix"])
    checkboxes.radardisc = new.bool(preset["Radar"]["radardisc"])
    checkboxes.vehtaxilight = new.bool(ini.effects_manager.vehtaxilight)
    checkboxes.forceaniso = new.bool(ini.settings.forceaniso)
    checkboxes.mapzoomfixer = new.bool(ini.settings.mapzoomfixer)
    checkboxes.dual_monitor_fix = new.bool(ini.settings.dual_monitor_fix)
    checkboxes.radar_color_fix = new.bool(preset["Radar"]["radar_color_fix"])
    checkboxes.nop_samp_keys_F1 = new.bool(ini.nop_samp_keys.key_F1)
    checkboxes.nop_samp_keys_F4 = new.bool(ini.nop_samp_keys.key_F4)
    checkboxes.nop_samp_keys_F7 = new.bool(ini.nop_samp_keys.key_F7)
    checkboxes.nop_samp_keys_T = new.bool(ini.nop_samp_keys.key_T)
    checkboxes.nop_samp_keys_ALTENTER = new.bool(ini.nop_samp_keys.key_ALTENTER)
    checkboxes.nop_samp_keys_PgUp_PgDn = new.bool(ini.nop_samp_keys.key_PgUp_PgDn)
    checkboxes.hphud = new.bool(preset["HPHud"]["Status"])
    checkboxes.oneHundredAndSixtyHPbar = new.bool(preset["Health"]["oneHundredAndSixtyHPbar"])
    checkboxes.hpt = new.bool(preset["HPHud"]["hptext"])
    checkboxes.armorhud = new.bool(preset["ArmorHud"]["Status"])
    checkboxes.armortext = new.bool(preset["ArmorHud"]["armortext"])
    checkboxes.fixtimecyc = new.bool(ini.fixtimecyc.active)
    checkboxes.givemedist = new.bool(ini.settings.givemedist)
    checkboxes.shadowedit = new.bool(ini.settings.shadowedit)
    checkboxes.givemedistnames = new.bool(ini.settings.givemedistnames)
    checkboxes.autoclean = new.bool(ini.cleaner.autoclean)
    checkboxes.sounds = new.bool(ini.settings.sounds)
    checkboxes.noradio = new.bool(ini.settings.noradio)
    checkboxes.intmusic = new.bool(ini.settings.intmusic)
    checkboxes.audiostream = new.bool(ini.settings.audiostream)
    checkboxes.targetblip = new.bool(preset["Other"]["targetblip"])
    checkboxes.fixloadmap = new.bool(preset["MenuPause"]["fixloadmap"])
    checkboxes.helptext = new.bool(preset["MenuPause"]["helptext"])
    checkboxes.beginmenu = new.bool(preset["MenuPause"]["beginmenu"])
    checkboxes.treepitching = new.bool(ini.settings.treepitching)
    checkboxes.fixbloodwood = new.bool(ini.settings.fixbloodwood)
    checkboxes.refreshratefix = new.bool(ini.settings.refreshratefix)
    checkboxes.framelimiter = new.bool(ini.settings.framelimiter)
    checkboxes.recolorer = new.bool(preset["Recolorer"]["Recolorer"])
    checkboxes.patchduck = new.bool(ini.settings.patchduck)
    checkboxes.FixArrowPassMotoBike = new.bool(ini.settings.FixArrowPassMotoBike)
    checkboxes.nocrosshaireditsize = new.bool(preset["Crosshair"]["nocrosshaireditsize"])
    checkboxes.renderammo = new.bool(preset["Patrons"]["renderammo"])
    checkboxes.singleclip = new.bool(preset["Patrons"]["singleclip"])
    checkboxes.EternalPatrons = new.bool(preset["Patrons"]["EternalPatrons"])
    ----------------- [ugenrl] ----------------------------
    checkboxes.ugenrl_enable = new.bool(ini.ugenrl_main.enable)
    checkboxes.weapon_checkbox = new.bool(ini.ugenrl_main.weapon)
    checkboxes.enemyweapon_checkbox = new.bool(ini.ugenrl_main.enemyWeapon)
    checkboxes.hit_checkbox = new.bool(ini.ugenrl_main.hit)
    checkboxes.pain_checkbox = new.bool(ini.ugenrl_main.pain)
    checkboxes.kill_checkbox = new.bool(ini.ugenrl_main.kill)
    ---------------------------------------------------------
    checkboxes.showchat = new.bool(preset["Other"]["showchat"])
    checkboxes.shownicks = new.bool(ini.settings.shownicks)
    checkboxes.showhp = new.bool(ini.settings.showhp)
    checkboxes.showhud = new.bool(preset["Other"]["showhud"])
    checkboxes.unlimitfps = new.bool(ini.settings.unlimitfps)
    checkboxes.postfx = new.bool(ini.effects_manager.postfx)
    checkboxes.nocloudsmall = new.bool(ini.effects_manager.nocloudsmall)
    checkboxes.nocloudbig = new.bool(ini.effects_manager.nocloudbig)
    checkboxes.nocloudhorizont = new.bool(ini.effects_manager.nocloudhorizont)
    checkboxes.nobirds = new.bool(ini.effects_manager.nobirds)
    checkboxes.pedshadows = new.bool(ini.settings.pedshadows)
    checkboxes.vehshadows = new.bool(ini.settings.vehshadows)
    checkboxes.poleshadows = new.bool(ini.settings.poleshadows)
    checkboxes.bestshadows = new.bool(ini.settings.bestshadows)
    checkboxes.nowind = new.bool(ini.settings.nowind)
    checkboxes.noplaneline = new.bool(ini.effects_manager.noplaneline)
    checkboxes.tiretracks = new.bool(ini.effects_manager.tiretracks)
    checkboxes.custom_nametags = new.bool(ini.custom_nametags.status)
    checkboxes.moneyzerofix = new.bool(preset["Money"]["moneyzerofix"])
    checkboxes.givemedistobj = new.bool(ini.settings.givemedistobj)
    checkboxes.fullmenuimage = new.bool(preset["MenuPause"]["fullmenuimage"])
    checkboxes.smalliconsradar = new.bool( preset["Radar"]["smalliconsradar"])
    checkboxes.radrarnorth = new.bool(preset["Radar"]["radrarnorth"])
    checkboxes.arrowicon_menu = new.bool(preset["MenuPause"]["arrowicon_menu"])
    checkboxes.vehspec = new.bool(ini.effects_manager.vehspec)
    checkboxes.nosparks = new.bool(ini.effects_manager.nosparks)
    checkboxes.nowaterfog = new.bool(ini.effects_manager.nowaterfog)
    checkboxes.nogunfire = new.bool(ini.effects_manager.nogunfire)
    checkboxes.nogunsmoke = new.bool(ini.effects_manager.nogunsmoke)
    checkboxes.nofxsystem = new.bool(ini.effects_manager.nofxsystem)
    checkboxes.noblood = new.bool(ini.effects_manager.noblood)
    checkboxes.noexhaust = new.bool(ini.effects_manager.noexhaust)
    checkboxes.noSmokeCplane = new.bool(ini.effects_manager.noSmokeCplane)
    checkboxes.wheelsand = new.bool(ini.effects_manager.wheelsand)
    checkboxes.wheeldust = new.bool(ini.effects_manager.wheeldust)
    checkboxes.wheelmud = new.bool(ini.effects_manager.wheelmud)
    checkboxes.wheelgravel = new.bool(ini.effects_manager.wheelgravel)
    checkboxes.wheelgrass = new.bool(ini.effects_manager.wheelgrass)
    checkboxes.wheelspray = new.bool(ini.effects_manager.wheelspray)
    checkboxes.vehsparks = new.bool(ini.effects_manager.vehsparks)
    checkboxes.nodust =  new.bool(ini.effects_manager.nodust)
    checkboxes.gunshell = new.bool(ini.effects_manager.gunshell)
    checkboxes.teargas = new.bool(ini.effects_manager.teargas)
    checkboxes.footprints = new.bool(ini.effects_manager.footprints)
    checkboxes.nohealthflick = new.bool(ini.settings.nohealthflick)
    checkboxes.swim = new.bool(ini.effects_manager.swim)
    checkboxes.vehdust = new.bool(ini.effects_manager.vehdust)
    checkboxes.vehdmgdust = new.bool(ini.effects_manager.vehdmgdust)
    checkboxes.footdust = new.bool(ini.effects_manager.footdust)
    checkboxes.vehdmgsmoke = new.bool(ini.effects_manager.vehdmgsmoke)
    checkboxes.breakobject = new.bool(ini.effects_manager.breakobject)
    checkboxes.nomorehaze = new.bool(ini.effects_manager.nomorehaze)
    checkboxes.reflectionwater = new.bool(ini.effects_manager.reflectionwater)
    checkboxes.fireworld  = new.bool(ini.effects_manager.fireworld)

    checkboxes.timecyc_creator = new.bool(false)

    ----------------------[ Редактор элементов интерфейса ]---------------------------
    checkboxes.EditPatrons = new.bool(preset["Patrons"]["EditPatrons"])
    checkboxes.EditHealth =  new.bool(preset["Health"]["EditHealth"])
    checkboxes.healthborder = new.bool(preset["Health"]["healthborder"])
    checkboxes.EditMoney = new.bool(preset["Money"]["EditMoney"])
    checkboxes.EditBreath = new.bool(preset["Breath"]["EditBreath"])
    checkboxes.breathborder = new.bool(preset["Breath"]["breathborder"])
    checkboxes.eternalBreath = new.bool(preset["Breath"]["eternalBreath"])
    checkboxes.EditArmor = new.bool(preset["Armor"]["EditArmor"])
    checkboxes.armorborder = new.bool(preset["Armor"]["armorborder"])
    checkboxes.eternalArmor = new.bool(preset["Armor"]["eternalArmor"])
    checkboxes.EditWeapon = new.bool(preset["Weapon"]["EditWeapon"])
    checkboxes.EditWanted = new.bool(preset["Wanted"]["EditWanted"])
    checkboxes.eternalwanted = new.bool(preset["Wanted"]["eternalwanted"])
    checkboxes.EditClock = new.bool(preset["Clock"]["EditClock"])
    checkboxes.DrawClock = new.bool(preset["Clock"]["DrawClock"])

    ---------------------------------------------------------

    checkboxes.MotionBlur = new.bool(ini.effects_manager.MotionBlur)
    checkboxes.noPointLight = new.bool(ini.effects_manager.noPointLight)
    checkboxes.vehiclenames = new.bool(ini.settings.vehiclenames)
    checkboxes.areanames = new.bool(ini.settings.areanames)
    checkboxes.reflections = new.bool(ini.settings.reflections)

    checkboxes.no3dTextPlayers = new.bool(ini.settings.no3dTextPlayers)
    checkboxes.no3dTextVehicles = new.bool(ini.settings.no3dTextVehicles)

    checkboxes.gxtEntryEditor = new.bool(preset["MenuPause"]["gxtEntryEditor"])

    checkboxes.useMynameInBeginMenu = new.bool(preset["MenuPause"]["useMynameInBeginMenu"])

    ------------------- [buffers] --------------------------
    buffers.crosshairX = new.float(tonumber(preset["Crosshair"]["crosshairSizeX"]))
    buffers.crosshairY = new.float(tonumber(preset["Crosshair"]["crosshairSizeY"]))
    buffers.fullmenuheight = new.float(tonumber(preset["MenuPause"]["fullmenuheight"]))
    buffers.fullmenuwidth = new.float(tonumber(preset["MenuPause"]["fullmenuwidth"]))

    buffers.beginText = new.char[64](u8(preset["MenuPause"]["beginText"]))
    buffers.resume = new.char[64](u8(preset["MenuPause"]["resume"]))
    buffers.start_new_game = new.char[64](u8(preset["MenuPause"]["start_new_game"]))
    buffers.map = new.char[64](u8(preset["MenuPause"]["map"]))
    buffers.stats = new.char[64](u8(preset["MenuPause"]["stats"]))
    buffers.brief = new.char[64](u8(preset["MenuPause"]["brief"]))
    buffers.settings = new.char[64](u8(preset["MenuPause"]["settings"]))
    buffers.quitGame = new.char[64](u8(preset["MenuPause"]["quitGame"]))

    buffers.cnt_fontname = new.char[64](ini.custom_nametags.fontName)
    buffers.cmd_openmenu = new.char[64](ini.commands.openmenu)
    buffers.cmd_settime = new.char[64](ini.commands.settime)
    buffers.cmd_setweather = new.char[64](ini.commands.setweather)
    buffers.cmd_blockservertime = new.char[64](ini.commands.blockservertime)
    buffers.cmd_blockserverweather = new.char[64](ini.commands.blockserverweather)
    buffers.cmd_givemedist = new.char[64](ini.commands.givemedist)
    buffers.cmd_givemedistnames = new.char[64](ini.commands.givemedistnames)
    buffers.cmd_drawdistance = new.char[64](ini.commands.drawdistance)
    buffers.cmd_drawdistanceair = new.char[64](ini.commands.drawdistanceair)
    buffers.cmd_drawdistancepara = new.char[64](ini.commands.drawdistancepara)
    buffers.cmd_fogdistance = new.char[64](ini.commands.fogdistance)
    buffers.cmd_loddistance = new.char[64](ini.commands.loddistance)
    buffers.cmd_shownicks = new.char[64](ini.commands.shownicks)
    buffers.cmd_showhp = new.char[64](ini.commands.showhp)
    buffers.cmd_showchat = new.char[64](ini.commands.showchat)
    buffers.cmd_showhud = new.char[64](ini.commands.showhud)
    buffers.cmd_fpslock = new.char[64](ini.commands.fpslock)
    buffers.cmd_postfx = new.char[64](ini.commands.postfx)
    buffers.cmd_ntgs = new.char[64](ini.commands.ntgs)
    buffers.cmd_autocleaner = new.char[64](ini.commands.autocleaner)
    buffers.cmd_cleanmemory = new.char[64](ini.commands.cleanmemory)
    buffers.cmd_cleaninfo = new.char[64](ini.commands.cleaninfo)
    buffers.cmd_setmbforautocleaner = new.char[64](ini.commands.setmbforautocleaner)
    buffers.cmd_opentimecyccreator = new.char[64](ini.commands.opentimecyccreator)
    buffers.cmd_editcrosshair = new.char[64](ini.commands.editcrosshair)
    buffers.cmd_givemedistobj = new.char[64](ini.commands.givemedistobj)
    buffers.cmd_tws = new.char[64](ini.commands.tws)
    buffers.cmd_setfps = new.char[64](ini.commands.setfps)
    buffers.cmd_vehfps = new.char[64](ini.commands.vehfps)
    buffers.cmd_bikefps = new.char[64](ini.commands.bikefps)
    buffers.cmd_motofps =  new.char[64](ini.commands.motofps)
    buffers.cmd_boatfps = new.char[64](ini.commands.boatfps)
    buffers.cmd_planefps = new.char[64](ini.commands.planefps)
    buffers.cmd_helifps = new.char[64](ini.commands.helifps)
    buffers.cmd_swimfps = new.char[64](ini.commands.swimfps)
    buffers.cmd_snipergunfps = new.char[64](ini.commands.snipergunfps)
    buffers.cmd_spraygunfps = new.char[64](ini.commands.spraygunfps)



    ------------------- [icolors] ----------------------------
    icolors.wamb = new.float[3](ini.fixtimecyc.worldambientR, ini.fixtimecyc.worldambientG, ini.fixtimecyc.worldambientB)
    icolors.PLeftUp = new.float[4](ini.PLeftUp.r, ini.PLeftUp.g, ini.PLeftUp.b, ini.PLeftUp.a)
    icolors.PLeftDown = new.float[4](ini.PLeftDown.r, ini.PLeftDown.g, ini.PLeftDown.b, ini.PLeftDown.a)
    icolors.PRightUp = new.float[4](ini.PRightUp.r, ini.PRightUp.g, ini.PRightUp.b, ini.PRightUp.a)
    icolors.PRightDown = new.float[4](ini.PRightDown.r, ini.PRightDown.g, ini.PRightDown.b, ini.PRightDown.a)
    icolors.WindowBG = new.float[4](ini.WindowBG.r, ini.WindowBG.g, ini.WindowBG.b, ini.WindowBG.a)
    icolors.BaseColor = new.float[4](ini.BaseColor.r, ini.BaseColor.g, ini.BaseColor.b, ini.BaseColor.a)
    icolors.СolorChildMenu = new.float[4](ini.СolorChildMenu.r, ini.СolorChildMenu.g, ini.СolorChildMenu.b, ini.СolorChildMenu.a)
    --  icolors.СolorFoneImg = new.float[4](ini.СolorFoneImg.r, ini.СolorFoneImg.g, ini.СolorFoneImg.b, ini.СolorFoneImg.a)

    icolors.ColorNavi = new.float[4](ini.ColorNavi.r, ini.ColorNavi.g, ini.ColorNavi.b, ini.ColorNavi.a)
    icolors.ColorTop = new.float[4](ini.ColorTop.r, ini.ColorTop.g, ini.ColorTop.b, ini.ColorTop.a)
    icolors.ActiveText = new.float[4](ini.ActiveText.r, ini.ActiveText.g, ini.ActiveText.b, ini.ActiveText.a)
    icolors.PassiveText = new.float[4](ini.PassiveText.r, ini.PassiveText.g, ini.PassiveText.b, ini.PassiveText.a)
    icolors.ColorText = new.float[4](ini.ColorText.r, ini.ColorText.g, ini.ColorText.b, ini.ColorText.a)
    icolors.FrameBg = new.float[4](ini.FrameBg.r, ini.FrameBg.g, ini.FrameBg.b, ini.FrameBg.a)
    icolors.FrameBgHovered = new.float[4](ini.FrameBgHovered.r, ini.FrameBgHovered.g, ini.FrameBgHovered.b, ini.FrameBgHovered.a)
    icolors.FrameBgActive = new.float[4](ini.FrameBgActive.r, ini.FrameBgActive.g, ini.FrameBgActive.b, ini.FrameBgActive.a)
    icolors.CheckMark = new.float[4](ini.CheckMark.r, ini.CheckMark.g, ini.CheckMark.b, ini.CheckMark.a)
    icolors.SliderGrab = new.float[4](ini.SliderGrab.r, ini.SliderGrab.g, ini.SliderGrab.b, ini.SliderGrab.a)
    icolors.SliderGrabActive = new.float[4](ini.SliderGrabActive.r, ini.SliderGrabActive.g, ini.SliderGrabActive.b, ini.SliderGrabActive.a)
    icolors.Button = new.float[4](ini.Button.r, ini.Button.g, ini.Button.b, ini.Button.a)
    icolors.ButtonHovered = new.float[4](ini.ButtonHovered.r, ini.ButtonHovered.g, ini.ButtonHovered.b, ini.ButtonHovered.a)
    icolors.ButtonActive = new.float[4](ini.ButtonActive.r, ini.ButtonActive.g, ini.ButtonActive.b, ini.ButtonActive.a)
    icolors.Header = new.float[4](ini.Header.r, ini.Header.g, ini.Header.b, ini.Header.a)
    icolors.HeaderHovered = new.float[4](ini.HeaderHovered.r, ini.HeaderHovered.g, ini.HeaderHovered.b, ini.HeaderHovered.a)
    icolors.HeaderActive = new.float[4](ini.HeaderActive.r, ini.HeaderActive.g, ini.HeaderActive.b, ini.HeaderActive.a)
    icolors.ScrollbarBg = new.float[4](ini.ScrollbarBg.r, ini.ScrollbarBg.g, ini.ScrollbarBg.b, ini.ScrollbarBg.a)
    icolors.ScrollbarGrab = new.float[4](ini.ScrollbarGrab.r, ini.ScrollbarGrab.g, ini.ScrollbarGrab.b, ini.ScrollbarGrab.a)
    icolors.ScrollbarGrabHovered = new.float[4](ini.ScrollbarGrabHovered.r, ini.ScrollbarGrabHovered.g, ini.ScrollbarGrabHovered.b, ini.ScrollbarGrabHovered.a)
    icolors.ScrollbarGrabActive = new.float[4](ini.ScrollbarGrabActive.r, ini.ScrollbarGrabActive.g, ini.ScrollbarGrabActive.b, ini.ScrollbarGrabActive.a)
    icolors.LogoColor = new.float[4](ini.logocolor.r, ini.logocolor.g, ini.logocolor.b, ini.logocolor.a)
    icolors.BeginColor = new.float[4](ini.BeginColor.r, ini.BeginColor.g, ini.BeginColor.b, ini.BeginColor.a)

    icolors.mainBoxColor = new.float[4](ini.mainBoxColor.r, ini.mainBoxColor.g, ini.mainBoxColor.b, ini.mainBoxColor.a)

    icolors.mainBoxColorUP = new.float[4](ini.mainBoxColorUP.r, ini.mainBoxColorUP.g, ini.mainBoxColorUP.b, ini.mainBoxColorUP.a)

    --------------------------------------------
    icolors.RECOLORER_HEALTH = new.float[4](explode_rgba(preset["Recolorer"]["Health"]))
    icolors.RECOLORER_ARMOUR = new.float[4](explode_rgba(preset["Recolorer"]["Armor"]))
    icolors.RECOLORER_PLAYERHEALTH = new.float[4](explode_rgba(preset["Recolorer"]["PlayerHealth"]))
    icolors.RECOLORER_PLAYERHEALTH2 = new.float[4](explode_rgba(preset["Recolorer"]["PlayerHealth2"]))
    icolors.RECOLORER_PLAYERARMOR = new.float[4](explode_rgba(preset["Recolorer"]["PlayerArmor"]))
    icolors.RECOLORER_PLAYERARMOR2 = new.float[4](explode_rgba(preset["Recolorer"]["PlayerArmor2"]))
    icolors.RECOLORER_MONEY = new.float[4](explode_rgba(preset["Recolorer"]["Money"]))
    icolors.RECOLORER_STARS = new.float[4](explode_rgba(preset["Recolorer"]["Stars"]))
    icolors.RECOLORER_PATRONS = new.float[4](explode_rgba(preset["Recolorer"]["Patrons"]))

    icolors.IndicatorHP_color = new.float[4](explode_rgba(preset["HPHud"]["Color"]))
    icolors.IndicatorARMOR_color = new.float[4](explode_rgba(preset["ArmorHud"]["Color"]))

    ---------------------------- [ other ] -----------------------------
    ivar = new.int(tonumber(preset["Money"]["animmoney"]))
    gmodevar = new.int(tonumber(ini.ugenrl_main.mode))
    fontmoneybordervar = new.int(tonumber(preset["Money"]["fontmoneyborder"]))
    fontoutlineclockvar = new.int(tonumber(preset["Clock"]["fontoutlineclock"])) 
    fontmoneystylevar = new.int(tonumber(preset["Money"]["fontmoneystyle"]))
    fontammostylevar = new.int(tonumber(preset["Patrons"]["fontammostyle"]))
    fontstyleclockvar = new.int(tonumber(preset["Clock"]["fontstyleclock"]))
    fontmenubasestylevar = new.int(tonumber(preset["MenuPause"]["fontmenubasestyle"]))
    fontmenuheaderstylevar = new.int(tonumber(preset["MenuPause"]["fontmenuheaderstyle"]))
    fontmenutumblerstylevar = new.int(tonumber(preset["MenuPause"]["fontmenutumblerstyle"]))
    fontstylehpvar = new.int(tonumber(preset["HPHud"]["fonts"]))
    fontstylearmvar = new.int(tonumber(preset["ArmorHud"]["fonts"]))
    radarTypeVar = new.int(tonumber(preset["Radar"]["Type"]))
    ---------------------------------------------------------------------

    

end
imgui_Data()

-- const data
buffers.multilineText = new.char[14000]()
buffers.search_cmd = new.char[64]()
buffers.IEpresetName = new.char[128]()
---------------------------------------------------------------



local imguiInputsCmdEditor = {
    [u8"Открыть меню скрипта"] = {var = buffers.cmd_openmenu, cfg = "openmenu"},
    [u8"Открыть меню редактора погоды и времени"] = {var = buffers.cmd_tws, cfg = "tws"},
    [u8"Изменить время"] = {var = buffers.cmd_settime, cfg = "settime"},
    [u8"Изменить погоду"] = {var = buffers.cmd_setweather, cfg = "setweather"},
    [u8"Блокировать изменение времени сервером"] = {var = buffers.cmd_blockservertime, cfg = "blockservertime"},
    [u8"Блокировать изменение погоды сервером"] = {var = buffers.cmd_blockserverweather, cfg = "blockserverweather"},
    [u8"[ON | OFF] возможность менять прорисовку"] = {var = buffers.cmd_givemedist, cfg = "givemedist"},
    [u8"Изменить дальность прорисовки"] = {var = buffers.cmd_drawdistance, cfg = "drawdistance"},
    [u8"Изменить дальность прорисовки для воздушного транспорта"] = {var = buffers.cmd_drawdistanceair, cfg = "drawdistanceair"},
    [u8"Изменить дальность прорисовки при использовании парашюта"] = {var = buffers.cmd_drawdistancepara, cfg = "drawdistancepara"},
    [u8"Изменить дальность тумана"] = {var = buffers.cmd_fogdistance, cfg = "fogdistance"},
    [u8"Изменить дальность лодов"] = {var = buffers.cmd_loddistance, cfg = "loddistance"},
    [u8"Скрыть чат"] = {var = buffers.cmd_showchat, cfg = "showchat"},
    [u8"Скрыть HUD"] = {var = buffers.cmd_showhud, cfg = "showhud"},
    [u8"Показать / Скрыть ники игроков"] = {var = buffers.cmd_shownicks, cfg = "shownicks"},
    [u8"Показать / Скрыть ХП игроков"] = {var = buffers.cmd_showhp, cfg = "showhp"},
    [u8"[ON | OFF] ограничитель фпс"] = {var = buffers.cmd_fpslock, cfg = "fpslock"},
    [u8"[ON | OFF] пост-обработку"] = {var = buffers.cmd_postfx, cfg = "postfx"},
    [u8"[ON | OFF] авто-очистку памяти"] = {var = buffers.cmd_autocleaner, cfg = "autocleaner"},
    [u8"Очистить память"] = {var = buffers.cmd_cleanmemory, cfg = "cleanmemory"},
    [u8"[ON | OFF] сообщение об очистке памяти"] = {var = buffers.cmd_cleaninfo, cfg = "cleaninfo"},
    [u8"Установить лимит в мегабайтах для авто-очистки памяти"] = {var = buffers.cmd_setmbforautocleaner, cfg = "setmbforautocleaner"},
    [u8"Открыть меню редактора таймцикла"] = {var = buffers.cmd_opentimecyccreator, cfg = "opentimecyccreator"},
    [u8"Изменить размер прицела"] = {var = buffers.cmd_editcrosshair, cfg = "editcrosshair"},
    [u8"Изменить дистанцию прорисовки никнеймов"] = {var = buffers.cmd_ntgs, cfg = "ntgs"},
    [u8"[ON | OFF] возможность менять дальность видимости объектов"] = {var = buffers.cmd_givemedistobj, cfg = "givemedistobj"},
    [u8"[ON | OFF] возможность менять прорисовку никнеймов"] = {var = buffers.cmd_givemedistnames, cfg = "givemedistnames"},
    [u8"Изменить фпс с ног"] = {var = buffers.cmd_setfps, cfg = "setfps"},
    [u8"Изменить фпс в авто"] = {var = buffers.cmd_vehfps, cfg = "vehfps"},
    [u8"Изменить фпс в велосипедах"] = {var = buffers.cmd_bikefps, cfg = "bikefps"},
    [u8"Изменить фпс в мотоциклах"] = {var = buffers.cmd_motofps, cfg = "motofps"},
    [u8"Изменить фпс в лодках"] = {var = buffers.cmd_boatfps, cfg = "boatfps"},
    [u8"Изменить фпс в самолетах"] = {var = buffers.cmd_planefps, cfg = "planefps"},
    [u8"Изменить фпс в вертолетах"] = {var = buffers.cmd_helifps, cfg = "helifps"},
    [u8"Изменить фпс во время плавания"] = {var = buffers.cmd_swimfps, cfg = "swimfps"},
    [u8"Изменить фпс снайперки"] = {var = buffers.cmd_snipergunfps, cfg = "snipergunfps"},
    [u8"Изменить фпс Spray Can"] = {var = buffers.cmd_spraygunfps, cfg = "cmd_spraygunfps"},
}

local imguiCheckboxesPatches = {
    [u8"Открывать чат на Е (Для этой функции не работает блокировка клавиши T)"] = {var = checkboxes.chatt, cfg = "chatt", fnc = "_"},
    [u8"Вернуть солнце"] = {var = checkboxes.sunfix, cfg = "sunfix", fnc = "SunFix"},
    [u8"Отключить покачивание деревьев в ветренную погоду"] = {var = checkboxes.treepitching, cfg = "treepitching", fnc = "TreePitching"},
    [u8"Патч анимации приседа с оружием, можно сесть с любым оружием"] = {var = checkboxes.patchduck, cfg = "patchduck", fnc = "PatchDuck"},
    [u8"Патч бага со стрелочкой, можно разгоняться на 2-х колесном т/c с пассажиром"] = {var = checkboxes.FixArrowPassMotoBike, cfg = "FixArrowPassMotoBike", fnc = "FixArrowPassMotoBike"},
    [u8"AntiCrash - защита от случайных крашей которые могут возникнуть в процессе игры"] = {var = checkboxes.anticrash, cfg = "anticrash", fnc = "AntiCrash"},
    [u8"Вернуть отображение названия транспорта при посадке"] = {var = checkboxes.vehiclenames, cfg = "vehiclenames", fnc = "VehicleNames"},
    [u8"Вернуть отображение названия районов"] = {var = checkboxes.areanames, cfg = "areanames", fnc = "AreaNames"},
    [u8"Отключить зеркала"] = {var = checkboxes.reflections, cfg = "reflections", fnc = "Reflections"},
    [u8"Быстрый выход из игры при /q"] = {var = checkboxes.fastquit, cfg = "fastquit", fnc = "_"},
    [u8"Отключить аксессуары при прицеливании (sniper, cam, rpg)"] = {var = checkboxes.sightObjectsFix, cfg = "sightObjectsFix", fnc = "_"},
    [u8"Возможность бегать в интерьерах"] = {var = checkboxes.intrun, cfg = "intrun", fnc = "InteriorRun"},
    [u8"Отключить выход мышки на второй монитор"] = {var = checkboxes.dual_monitor_fix, cfg = "dual_monitor_fix", fnc = "_"},
    [u8"Поддержка 75 + гц"] = {var = checkboxes.refreshratefix, cfg = "refreshratefix", fnc = "_"},
    [u8"Не застревать в других игроках при спавне"] = {var = checkboxes.antiblockedplayer, cfg = "antiblockedplayer", fnc = "_"},
}

local imguiCheckboxesFixes = {
    [u8"Исправление черных дорог"] = {var = checkboxes.fixblackroads, cfg = "fixblackroads", fnc = "FixBlackRoads"},
    [u8"Исправление длинных рук при езде на 2-х колесном т/с"] = {var = checkboxes.longarmfix, cfg = "longarmfix", fnc = "FixLongArm"},
    [u8"Исправление квадратной воды"] = {var = checkboxes.waterfixquadro, cfg = "waterfixquadro", fnc = "FixWaterQuadro"},
    [u8"Исправление ряби на текстурах [Анизотропная фильтрация]"] = {var = checkboxes.forceaniso, cfg = "forceaniso", fnc = "ForceAniso"},
    [u8"Исправление слабой чувствительности при зуме карты"] = {var = checkboxes.mapzoomfixer, cfg = "mapzoomfixer", fnc = "_"},
    [u8"Исправление долгой загрузки карты в меню ESC"] = {var = checkboxes.fixloadmap, cfg = "fixloadmap", fnc = "FixLoadMap"},
    [u8"Исправление крови при повреждении деревьев"] = {var = checkboxes.fixbloodwood, cfg = "fixbloodwood", fnc = "FixBloodWood"},
    [u8"Исправление растянутых элементов игры"] = {var = checkboxes.ovalityCorrection, cfg = "ovalityCorrection", fnc = "OvalityCorrection"},
    [u8"Исправление тряски кузова автомобилей"] = {var = checkboxes.swingingfix, cfg = "swingingfix", fnc = "SwingingFix"},
    [u8"Исправление анимации приземления с парашютом"] = {var = checkboxes.paralandingfix, cfg = "paralandingfix", fnc = "_"},
}


local imguiCheckboxesBoostFPS = {
    [u8"Включить FPS unlock"] = {var = checkboxes.unlimitfps, cfg = "unlimitfps", fnc = "FPSUnlock"},
    [u8"Скрыть ники игроков"] = {var = checkboxes.shownicks, cfg = "shownicks", fnc = "ShowNICKS"},
    [u8"Скрыть хп игроков"] = {var = checkboxes.showhp, cfg = "showhp", fnc = "ShowHP"},
    [u8"Скрыть 3D Text прикрепленный к игрокам"] = {var = checkboxes.no3dTextPlayers, cfg = "no3dTextPlayers", fnc = "_"},
    [u8"Скрыть 3D Text прикрепленный к машинам"] = {var = checkboxes.no3dTextVehicles, cfg = "no3dTextVehicles", fnc = "_"},
}

local imguiCheckboxesEffectsManagerSky = {
    [u8"Отключить низкие облака"] = {var = checkboxes.nocloudsmall, cfg = "nocloudsmall", fnc = "EffectsManager"},
    [u8"Отключить высокие облака"] = {var = checkboxes.nocloudbig, cfg = "nocloudbig", fnc = "EffectsManager"},
    [u8"Отключить облака на горизонте"] = {var = checkboxes.nocloudhorizont, cfg = "nocloudhorizont", fnc = "EffectsManager"},
    [u8"Отключить птиц"] = {var = checkboxes.nobirds, cfg = "nobirds", fnc = "EffectsManager"},
}

local imguiCheckboxesEffectsManagerOther = {
    [u8"Отключить пост-обработку"] = {var = checkboxes.postfx, cfg = "postfx", fnc = "EffectsManager"},
    [u8"Отключить дым из труб"] = {var = checkboxes.nofxsystem, cfg = "nofxsystem", fnc = "EffectsManager"},
    [u8"Отключить кровь"] = {var = checkboxes.noblood, cfg = "noblood", fnc = "EffectsManager"},
    [u8"Отключить следы ног на песке"] = {var = checkboxes.footprints, cfg = "footprints", fnc = "EffectsManager"},
    [u8"Отключить эффекты воды"] = {var = checkboxes.swim, cfg = "swim", fnc = "EffectsManager"},
    [u8"Отключить туман над водой"] = {var = checkboxes.nowaterfog, cfg = "nowaterfog", fnc = "EffectsManager"},
    [u8"Отключить пыль при ходьбе"] = {var = checkboxes.footdust, cfg = "footdust", fnc = "EffectsManager"},
    [u8"Отключить пыль при поломке объектов"] = {var = checkboxes.breakobject, cfg = "breakobject", fnc = "EffectsManager"},
    [u8"Отключить эффект жары"] = {var = checkboxes.nomorehaze, cfg = "nomorehaze", fnc = "EffectsManager"},
    [u8"Отключить блики на воде"] = {var = checkboxes.reflectionwater, cfg = "reflectionwater", fnc = "EffectsManager"},
    [u8"Отключить огонь"] = {var = checkboxes.fireworld, cfg = "fireworld", fnc = "EffectsManager"},
    [u8"Отключить точечный свет"] = {var = checkboxes.noPointLight, cfg = "noPointLight", fnc = "EffectsManager"},
    
}

local imguiCheckboxesVehicleEffectsManager = {
    [u8"Отключить песок из под колес"] = {var = checkboxes.wheelsand, cfg = "wheelsand", fnc = "EffectsManager"},
    [u8"Отключить пыль из под колес"] = {var = checkboxes.wheeldust, cfg = "wheeldust", fnc = "EffectsManager"},
    [u8"Отключить грязь из под колес"] = {var = checkboxes.wheelmud, cfg = "wheelmud", fnc = "EffectsManager"},
    [u8"Отключить гравий из под колес"] = {var = checkboxes.wheelgravel, cfg = "wheelgravel", fnc = "EffectsManager"},
    [u8"Отключить траву из под колес"] = {var = checkboxes.wheelgrass, cfg = "wheelgrass", fnc = "EffectsManager"},
    [u8"Отключить дым из под колес"] = {var = checkboxes.wheelspray, cfg = "wheelspray", fnc = "EffectsManager"},
    [u8"Отключить искры при царапании"] = {var = checkboxes.vehsparks, cfg = "vehsparks", fnc = "EffectsManager"},
    [u8"Отключить следы шин"] = {var = checkboxes.tiretracks, cfg = "tiretracks", fnc = "EffectsManager"},
    [u8"Отключить дым из труб транспорта"] = {var = checkboxes.noexhaust, cfg = "noexhaust", fnc = "EffectsManager"},
    [u8"Отключить дым от повреждения самолетов"] = {var = checkboxes.noSmokeCplane, cfg = "noSmokeCplane", fnc = "EffectsManager"},
    [u8"Отключить полосы от самолетов на небе"] = {var = checkboxes.noplaneline, cfg = "noplaneline", fnc = "EffectsManager"},
    [u8"Отключить свечение шашки такси"] = {var = checkboxes.vehtaxilight, cfg = "vehtaxilight", fnc = "EffectsManager"},
    [u8"Отключить пыль от воздушного транспорта"] = {var = checkboxes.vehdust, cfg = "vehdust", fnc = "EffectsManager"},
    [u8"Отключить пыль при столкновении"] = {var = checkboxes.vehdmgdust, cfg = "vehdmgdust", fnc = "EffectsManager"},
    [u8"Отключить дым от поврежденного траспорта"] = {var = checkboxes.vehdmgsmoke, cfg = "vehdmgsmoke", fnc = "EffectsManager"},
    [u8"Отключить отражения"] = {var = checkboxes.vehspec, cfg = "vehspec", fnc = "EffectsManager"},
}

local imguiCheckboxesWeaponEffectsManager = {
    [u8"Отключить искры"] = {var = checkboxes.nosparks, cfg = "nosparks", fnc = "EffectsManager"},
    [u8"Отключить огонь из оружия"] = {var = checkboxes.nogunfire, cfg = "nogunfire", fnc = "EffectsManager"},
    [u8"Отключить дым из оружия"] = {var = checkboxes.nogunsmoke, cfg = "nogunsmoke", fnc = "EffectsManager"},
    [u8"Отключить пыль при стрельбе в землю, песок"] = {var = checkboxes.nodust, cfg = "nodust", fnc = "EffectsManager"},
    [u8"Отключить создание гильз при выстрелах"] = {var = checkboxes.gunshell, cfg = "gunshell", fnc = "EffectsManager"},
    [u8"Отключить создание дыма от дымовой шашки"] = {var = checkboxes.teargas, cfg = "teargas", fnc = "EffectsManager"},
}


-------------------
function __genOrderedIndex( t )
    local orderedIndex = {}
    for key in pairs(t) do
        table.insert( orderedIndex, key )
    end
    table.sort( orderedIndex )
    return orderedIndex
end

function orderedNext(t, state)
    local key = nil
    if state == nil then
        t.__orderedIndex = __genOrderedIndex( t )
        key = t.__orderedIndex[1]
    else
        for i = 1,table.getn(t.__orderedIndex) do
            if t.__orderedIndex[i] == state then
                key = t.__orderedIndex[i+1]
            end
        end
    end
    if key then
        return key, t[key]
    end
    t.__orderedIndex = nil
    return
end
function orderedPairs(t)
    return orderedNext, t, nil
end
------------------


function LoadPatch()
    writeMemory(0x5B8E55, 4, 90000, true)--flickr
    writeMemory(0x5B8EB0, 4, 90000, true)--flickr

    local fVol = readMemory(0xEEFCEA, 4, true)
    writeMemory(0xB5FCC8, 4, fVol, true)

    writeMemory(0x5EFFE7, 1, 0xEB, true)-- disable talking
    -------------------------------------------------------------
    writeMemory(0x5557CF, 4, 0x90909090, true)-- binthesky by DK
    writeMemory(0x5557CF+3, 4, 0x90909090, true)


    writeMemory(0x53E94C, 1, 0, true) --del fps delay 14 ms
    writeMemory(0x745BC9, 2, 0x9090, true) --SADisplayResolutions(1920x1080// 16:9)

    writeMemory(0xC2B9CC, 4, 0x3EB3B675, true)--car speed fps fix

    writeMemory(0x57733B, 4, 0x90909090, true)--Отключает действие на кнопку "Начать новую игру" в меню паузы
    writeMemory(0x57733B+4, 1, 0x90, true)
    

    ---disable input in framelimiter menu (пока не нужно)
    --writeMemory(0xBA6748+0x4C, 1, 0, true)
    --writeMemory(0x57CEC7,4, 0x0008C2, true)
    ------------------------------------------
    
end

function onSystemInitialized()
    writeMemory(0xFDEAC5, 4, representFloatAsInt(readMemory(0xB6EC1C, 4, true)), true)--curr sens
    
    ffi.C.SetPriorityClass(ffi.C.GetCurrentProcess(), 0x00008000)

    local originalVol = representIntAsFloat(readMemory(0xB5FCC8, 4, true))
    writeMemory(0xEEFCEA, 4, representFloatAsInt(originalVol), true)
    if originalVol < 0.0625 then
        writeMemory(0xB5FCC8, 4, representFloatAsInt(0.1000), true)
    end
    LoadPatch()
end

--====================================== | Timecyc Editor | ============================
local weather = {
	[0]  = u8"ЭKCТPACOЛНEЧНAЯ LA",
	[1]  = u8"COЛНEЧНAЯ LA",
	[2]  = u8"ЭKCТPACOЛНEЧНAЯ CМOГ LA",
	[3]  = u8"COЛНEЧНAЯ и CМOГ LA",
	[4]  = u8"ВEТPEННAЯ LA",
	[5]  = u8"COЛНEЧНAЯ SF",
	[6]  = u8"ЭKCТPACOЛНEЧНAЯ SF",
	[7]  = u8"OБЛAЧНAЯ SF",
	[8]  = u8"ДOЖДЛИВAЯ SF",
	[9]  = u8"ТYМAННAЯ SF",
	[10] = u8"COЛНEЧНAЯ VEGAS",
	[11] = u8"ЭKCТPACOЛНEЧНAЯ VEGAS",
	[12] = u8"OБЛAЧНAЯ VEGAS",
	[13] = u8"ЭKCТPACOЛНEЧНAЯ ЗAГOPOДНAЯ",
	[14] = u8"COЛНEЧНAЯ ЗAГOPOДНAЯ",
	[15] = u8"ВEТPEННAЯ ЗAГOPOДНAЯ",
	[16] = u8"ДOЖДЛИВAЯ ЗAГOPOДНAЯ",
	[17] = u8"ЭKCТPA COЛНEЧНAЯ ПYCТЫНЯ",
	[18] = u8"COЛНEЧНAЯ ПYCТЫНЯ",
	[19] = u8"БYPЯ в ПYCТЫНЕ",
	[20] = u8"ПOД ВOДOЙ",
	[21] = u8"ДOП. ЦВEТA 1",
	[22] = u8"ДOП. ЦВEТA 2"
}
local weatherchar = imgui.new['const char*'][#weather+1](weather)

local CTimeCycle = {}

local function getuint32(adr)
    return readMemory(adr, 4, true)
end

function CTimeCycle_DATA()
	CTimeCycle.m_nAmbientRed 				= ffi.cast("unsigned char*", getuint32(0x560C61))
	CTimeCycle.m_nAmbientGreen 			    = ffi.cast("unsigned char*", getuint32(0x55F4D6))
	CTimeCycle.m_nAmbientBlue 				= ffi.cast("unsigned char*", getuint32(0x55F4E8))
	CTimeCycle.m_nAmbientRed_Obj 			= ffi.cast("unsigned char*", getuint32(0x55F4FA))
	CTimeCycle.m_nAmbientGreen_Obj 		    = ffi.cast("unsigned char*", getuint32(0x55F50C))
	CTimeCycle.m_nAmbientBlue_Obj 			= ffi.cast("unsigned char*", getuint32(0x55F51E))
	CTimeCycle.m_nSkyTopRed 				= ffi.cast("unsigned char*", getuint32(0x55F531))
	CTimeCycle.m_nSkyTopGreen 				= ffi.cast("unsigned char*", getuint32(0x55F53D))
	CTimeCycle.m_nSkyTopBlue 				= ffi.cast("unsigned char*", getuint32(0x55F549))
	CTimeCycle.m_nSkyBottomRed				= ffi.cast("unsigned char*", getuint32(0x55F555))
	CTimeCycle.m_nSkyBottomGreen 			= ffi.cast("unsigned char*", getuint32(0x55F561))
	CTimeCycle.m_nSkyBottomBlue 			= ffi.cast("unsigned char*", getuint32(0x55F56D))
	CTimeCycle.m_nSunCoreRed 				= ffi.cast("unsigned char*", getuint32(0x55F579))
	CTimeCycle.m_nSunCoreGreen 			    = ffi.cast("unsigned char*", getuint32(0x55F585))
	CTimeCycle.m_nSunCoreBlue 				= ffi.cast("unsigned char*", getuint32(0x55F591))
	CTimeCycle.m_nSunCoronaRed 			    = ffi.cast("unsigned char*", getuint32(0x55F59D))
	CTimeCycle.m_nSunCoronaGreen 			= ffi.cast("unsigned char*", getuint32(0x55F5A9))
	CTimeCycle.m_nSunCoronaBlue 			= ffi.cast("unsigned char*", getuint32(0x55F5B5))
	CTimeCycle.m_fSunSize 					= ffi.cast("unsigned char*", getuint32(0x55F5C0))
	CTimeCycle.m_fSpriteSize 				= ffi.cast("unsigned char*", getuint32(0x55F5D2))
	CTimeCycle.m_fSpriteBrightness 		    = ffi.cast("unsigned char*", getuint32(0x55F5E4))
	CTimeCycle.m_nShadowStrength 			= ffi.cast("unsigned char*", getuint32(0x55F5F7))
	CTimeCycle.m_nLightShadowStrength		= ffi.cast("unsigned char*", getuint32(0x55F603))
	CTimeCycle.m_nPoleShadowStrength 		= ffi.cast("unsigned char*", getuint32(0x55F60F))
	CTimeCycle.m_fFarClip 					= ffi.cast("short*", getuint32(0x55F61B))
	CTimeCycle.m_fFogStart 				    = ffi.cast("short*", getuint32(0x55F62E))
	CTimeCycle.m_fLightsOnGroundBrightness  = ffi.cast("unsigned char*", getuint32(0x55F640))
	CTimeCycle.m_nLowCloudsRed 			    = ffi.cast("unsigned char*", getuint32(0x55F653))
	CTimeCycle.m_nLowCloudsGreen 			= ffi.cast("unsigned char*", getuint32(0x55F65F))
	CTimeCycle.m_nLowCloudsBlue 			= ffi.cast("unsigned char*", getuint32(0x55F66B))
	CTimeCycle.m_nFluffyCloudsBottomRed 	= ffi.cast("unsigned char*", getuint32(0x55F677))
	CTimeCycle.m_nFluffyCloudsBottomGreen 	= ffi.cast("unsigned char*", getuint32(0x55F683))
	CTimeCycle.m_nFluffyCloudsBottomBlue 	= ffi.cast("unsigned char*", getuint32(0x55F690))
	CTimeCycle.m_fWaterRed 				    = ffi.cast("unsigned char*", getuint32(0x55F69C))
	CTimeCycle.m_fWaterGreen 				= ffi.cast("unsigned char*", getuint32(0x55F6B0))
	CTimeCycle.m_fWaterBlue 				= ffi.cast("unsigned char*", getuint32(0x55F6C3))
	CTimeCycle.m_fWaterAlpha 				= ffi.cast("unsigned char*", getuint32(0x55F6D6))
	CTimeCycle.m_fPostFx1Red 				= ffi.cast("unsigned char*", getuint32(0x55F6E9))
	CTimeCycle.m_fPostFx1Green 			    = ffi.cast("unsigned char*", getuint32(0x55F6FC))
	CTimeCycle.m_fPostFx1Blue 				= ffi.cast("unsigned char*", getuint32(0x55F70F))
	CTimeCycle.m_fPostFx1Alpha 			    = ffi.cast("unsigned char*", getuint32(0x55F725))
	CTimeCycle.m_fPostFx2Red 				= ffi.cast("unsigned char*", getuint32(0x55F73B))
	CTimeCycle.m_fPostFx2Green 			    = ffi.cast("unsigned char*", getuint32(0x55F751))
	CTimeCycle.m_fPostFx2Blue 				= ffi.cast("unsigned char*", getuint32(0x55F767))
	CTimeCycle.m_fPostFx2Alpha 			    = ffi.cast("unsigned char*", getuint32(0x55F77D))
	CTimeCycle.m_fCloudAlpha 				= ffi.cast("unsigned char*", getuint32(0x55F793))
	CTimeCycle.m_nHighLightMinIntensity 	= ffi.cast("unsigned char*", getuint32(0x55F7A9))
	CTimeCycle.m_nWaterFogAlpha 			= ffi.cast("unsigned char*", getuint32(0x55F7B8))
	CTimeCycle.m_nDirectionalMult 			= ffi.cast("unsigned char*", getuint32(0x55F7C7))

	CTimeCycle.Initialise 					= ffi.cast("void (__cdecl*)(void)", 0x5BBAC0)
end
CTimeCycle_DATA()
CTimeCycle.Initialise()

local CurrWeather 	= ffi.cast("short*", 0xC81320)
local NextWeather 	= ffi.cast("short*", 0xC8131C)
local Hours 		= ffi.cast("unsigned char*", 0xB70153)
local Minutes 		= ffi.cast("unsigned char*", 0xB70152)
local Seconds 		= ffi.cast("unsigned short*", 0xB70150)
local TimeScale 	= ffi.cast("unsigned int*", 0xB7015C)
local NUMWEATHERS 	= 23

local Im = {
	CurrWeather 		= new.int(CurrWeather[0]),
	NextWeather 		= new.int(NextWeather[0]),
}

--=========================================| END | =====================================
local fonts = {}

local imagesLogo = {}

local jpgFiles = {}

function getJpgFilesInDirectory(directory)
    for filename in lfs.dir(directory) do  -- Перебор файлов в директории
        if filename:match("logo.*.jpg$") then  -- Проверка, соответствует ли файл нужному расширению
            table.insert(jpgFiles, filename)  -- Добавление названия файла в таблицу
        end
    end
    return jpgFiles
end

imgui.OnInitialize(function()
    imgui.GetIO().IniFilename = nil
    SwitchTheStyle()

    local config = imgui.ImFontConfig()
    config.MergeMode = true
    local glyph_ranges = imgui.GetIO().Fonts:GetGlyphRangesCyrillic()

    local path = getFolderPath(0x14) .. '\\arialbd.TTF'


    local iconRanges = new.ImWchar[3](fa.min_range, fa.max_range, 0)

    fonts[22] = imgui.GetIO().Fonts:AddFontFromFileTTF(path, 22, nil, glyph_ranges)
    
    logofont = imgui.GetIO().Fonts:AddFontFromFileTTF(PF_DIR .. '\\fa-solid-900.ttf', 18, config, iconRanges)
    fonts[18] = imgui.GetIO().Fonts:AddFontFromFileTTF(path, 17, nil, glyph_ranges)
    fonts[15] = imgui.GetIO().Fonts:AddFontFromFileTTF(path, 15, nil, glyph_ranges)
    fonts[17] = imgui.GetIO().Fonts:AddFontFromFileTTF(path, 17, nil, glyph_ranges)

    
    iconFont = imgui.GetIO().Fonts:AddFontFromFileTTF(PF_DIR .. '\\fa-solid-900.ttf', 18, config, iconRanges)
    --fone = imgui.CreateTextureFromFile(getGameDirectory() .. '\\moonloader\\GameTweaker\\fone.png')

    for i, filename in pairs(getJpgFilesInDirectory(PF_DIR)) do
        imagesLogo[i] = imgui.CreateTextureFromFile(PF_DIR .. '\\' .. filename)

    end
    fonts[35] = imgui.GetIO().Fonts:AddFontFromFileTTF(path, 35, nil, glyph_ranges)
    fonts[50] = imgui.GetIO().Fonts:AddFontFromFileTTF(path, 50, nil, glyph_ranges)
    fonts[25] = imgui.GetIO().Fonts:AddFontFromFileTTF(path, 25, nil, glyph_ranges)
    fonts[28] = imgui.GetIO().Fonts:AddFontFromFileTTF(path, 28, nil, glyph_ranges)
    CTimeCycle_DATA()
end)



------------------------------------------ [FFI cdef] ---------------------------
ffi.cdef [[   
    int VirtualProtect(void* lpAddress, unsigned long dwSize, unsigned long flNewProtect, unsigned long* lpflOldProtect);
    void* VirtualAlloc(void* lpAddress, unsigned long dwSize, unsigned long  flAllocationType, unsigned long flProtect);
    int VirtualFree(void* lpAddress, unsigned long dwSize, unsigned long dwFreeType);

    int SetPriorityClass(void* hProcess, int dwPriorityClass);
    void* GetCurrentProcess();

	typedef unsigned long HANDLE;
	typedef HANDLE HWND;
	typedef struct _RECT {
		long left;
		long top;
		long right;
		long bottom;
	} RECT, *PRECT;

	HWND GetActiveWindow(void);

	bool GetWindowRect(
		HWND   hWnd,
		PRECT lpRect
	);

	bool ClipCursor(const RECT *lpRect);

	bool GetClipCursor(PRECT lpRect);
    
    //----------------------
    typedef unsigned int UINT;
    typedef unsigned long DWORD;
    typedef void* HANDLE;
    
    typedef DWORD HRESULT;
    typedef long LONG;
    typedef int BOOL;
    typedef enum _D3DFORMAT { __D3DFORMAT } D3DFORMAT; 
    typedef enum _D3DMULTISAMPLE_TYPE { __D3DMULTISAMPLE_TYPE } D3DMULTISAMPLE_TYPE;
    typedef enum _D3DSWAPEFFECT { __D3DSWAPEFFECT } D3DSWAPEFFECT;
    typedef struct _HWND* HWND;

    typedef struct _IDirect3DDevice9 IDirect3DDevice9;

    void Sleep(unsigned long dwMilliseconds);

    typedef struct _RGNDATAHEADER {
        DWORD dwSize;
        DWORD iType;
        DWORD nCount;
        DWORD nRgnSize;
        RECT  rcBound;
    } RGNDATAHEADER;

    typedef struct _RGNDATA {
        RGNDATAHEADER rdh;
        char          Buffer[1];
    } RGNDATA;

    typedef struct _D3DPRESENT_PARAMETERS {
        UINT                BackBufferWidth;
        UINT                BackBufferHeight;
        D3DFORMAT           BackBufferFormat;
        UINT                BackBufferCount;
        D3DMULTISAMPLE_TYPE MultiSampleType;
        DWORD               MultiSampleQuality;
        D3DSWAPEFFECT       SwapEffect;
        HWND                hDeviceWindow;
        BOOL                Windowed;
        BOOL                EnableAutoDepthStencil;
        D3DFORMAT           AutoDepthStencilFormat;
        DWORD               Flags;
        UINT                FullScreen_RefreshRateInHz;
        UINT                PresentationInterval;
    } D3DPRESENT_PARAMETERS;

    typedef union _LARGE_INTEGER {
        struct {
        long LowPart;
        long HighPart;
        };
        long long QuadPart;
    } LARGE_INTEGER;

    //kernel32
    int __stdcall QueryPerformanceCounter(LARGE_INTEGER* performanceCount);
    int __stdcall QueryPerformanceFrequency(LARGE_INTEGER* frequency);

    //winmm
    DWORD __stdcall timeGetTime(void);

    typedef unsigned int uint16;
    typedef unsigned int uint8;
]]


-------------------------------------------------------------------
local kernel32 = ffi.load("Kernel32.dll")
local TARGET_FRAMERATE = 500


-------------------------------------------------------------------
local rcClip, rcOldClip = ffi.new('RECT'), ffi.new('RECT')
----------------------------------------------------------------------------------------
------------------------------------ [cleaner] --------------------------------------------
local function round(num, idp)
    local mult = 10 ^ (idp or 0)
    return math.floor(num * mult + 0.5) / mult
end

function get_memory()
    return round(readMemory(0x8E4CB4, 4, true) / 1048576, 1)
end
-------------------------------------------------------------------------------------------------


local CWeather__ReleaseWeather = ffi.cast("void (__cdecl*)()", 0x72A510)

local objdists = {}

function isCharInAnyMotoBike(handle)
    local modelid = getCarModel(storeCarCharIsInNoSave(handle))
    return modelid == 461 or modelid == 462 or modelid == 463 or modelid == 468 or modelid == 521 or modelid == 522 or modelid == 523 or modelid == 581 or modelid == 586
end

function isCharInAnyBike(handle)
    local modelid = getCarModel(storeCarCharIsInNoSave(handle))
    return modelid == 481 or modelid == 509 or modelid == 510
end



------------
local rkeys = {}
function rkeys.getKeysName(keys)
    if type(keys) ~= "table" then
        print("[RKeys | getKeysName]: Bad argument #1. Value \"", tostring(keys), "\" is not table.")
        return false
    else
        local tKeysName = {}
        for k, v in ipairs(keys) do
            tKeysName[k] = vkeys.id_to_name(v)
        end
        return tKeysName
    end
end



local nameTags = {
    getState = function()
        return readMemory(sampGetServerSettingsPtr() + 56, 1, true)
    end,
    setState = function(state)
        writeMemory(sampGetServerSettingsPtr() + 56, 1, state, true)
    end
}

local renderCustomTags = function()
    if ini.custom_nametags.status then
        if nameTags.getState() then
            nameTags.setState(false)
        end
        for i = 0, sampGetMaxPlayerId(true) do
            if sampIsPlayerConnected(i) then
                local getted, remotePlayer = sampGetCharHandleBySampPlayerId(i)
                if getted then
                    if isCharOnScreen(remotePlayer) then
                        local remotePlayerX, remotePlayerY, remotePlayerZ = getBodyPartCoordinates(8, remotePlayer);
                        local myPosX, myPosY, myPosZ = getCharCoordinates(playerPed)
                        local dist = getDistanceBetweenCoords3d(remotePlayerX, remotePlayerY, remotePlayerZ, myPosX, myPosY, myPosZ)
                        if dist <= representIntAsFloat(readMemory(0xFFFC90, 4, true)) and not isGamePaused() then
                            if ini.settings.givemedistnames then
                                if dist <= tonumber(ini.settings.nickdistance) then

                                    local camX, camY, camZ = getActiveCameraCoordinates()
                                    local wposX, wposY = convert3DCoordsToScreen(remotePlayerX, remotePlayerY, remotePlayerZ + 0.4 + (dist * 0.05))
                                    local result, colPoint = processLineOfSight(camX, camY, camZ, remotePlayerX, remotePlayerY, remotePlayerZ, true, false, false, true, false, false, false, true) 
                                    if not result then
                                        local color = sampGetPlayerColor(i)
                                        local aa, rr, gg, bb = explode_argb(color)
                                        color = join_argb(255, rr, gg, bb)
                                        local text = string.format("%s (%d)", sampGetPlayerNickname(i), i)
                                        local afkState = sampIsPlayerPaused(i)
                                        if afkState then 
                                            text = "[AFK] " .. text;
                                        end
                                        if not ini.settings.shownicks then renderFontDrawText(CNTrenderFont, text, wposX - renderGetFontDrawTextLength(CNTrenderFont, text) / 2, wposY, color) end
                                        if not ini.settings.showhp then
                                            renderDrawBoxWithBorder(wposX - 24, wposY + renderGetFontDrawHeight(CNTrenderFont) + 9, 100 / 2, 7, preset["Recolorer"]["Recolorer"] and preset["Recolorer"]["PlayerHealth2"] or 0xFF000000, 1, 0xFF000000)
                                            renderDrawBoxWithBorder(wposX - 24, wposY + renderGetFontDrawHeight(CNTrenderFont) + 9, math.clamp(sampGetPlayerHealth(i), 0, 100) * 1 / 2, 7, preset["Recolorer"]["Recolorer"] and preset["Recolorer"]["PlayerHealth"] or 0xFFFF0000, 1, 0x00000000)
                                            if sampGetPlayerArmor(i) > 1 then
                                                renderDrawBoxWithBorder(wposX - 24, wposY + renderGetFontDrawHeight(CNTrenderFont) + 4, 100 / 2, 7, preset["Recolorer"]["Recolorer"] and preset["Recolorer"]["PlayerArmor2"] or 0xFF000000, 1, 0xFF000000)
                                                renderDrawBoxWithBorder(wposX - 24, wposY + renderGetFontDrawHeight(CNTrenderFont) + 4, sampGetPlayerArmor(i) / 2, 7, preset["Recolorer"]["Recolorer"] and preset["Recolorer"]["PlayerArmor"] or 0xFFFFFFFF, 1, 0x00000000)
                                            end
                                        end
                                    end
                                end
                            else
                                local camX, camY, camZ = getActiveCameraCoordinates()
                                local wposX, wposY = convert3DCoordsToScreen(remotePlayerX, remotePlayerY, remotePlayerZ + 0.4 + (dist * 0.05))
                                local result, colPoint = processLineOfSight(camX, camY, camZ, remotePlayerX, remotePlayerY, remotePlayerZ, true, false, false, true, false, false, false, true) 
                                if not result then
                                    local color = sampGetPlayerColor(i)
                                    local aa, rr, gg, bb = explode_argb(color)
                                    color = join_argb(255, rr, gg, bb)
                                    local text = string.format("%s (%d)", sampGetPlayerNickname(i), i)
                                    local afkState = sampIsPlayerPaused(i)
                                    if afkState then 
                                        text = "[AFK] " .. text;
                                    end
                                    if not ini.settings.shownicks then renderFontDrawText(CNTrenderFont, text, wposX - renderGetFontDrawTextLength(CNTrenderFont, text) / 2, wposY, color) end
                                    if not ini.settings.showhp then
                                        renderDrawBoxWithBorder(wposX - 24, wposY + renderGetFontDrawHeight(CNTrenderFont) + 9, 100 / 2, 7, preset["Recolorer"]["Recolorer"] and preset["Recolorer"]["PlayerHealth2"] or 0xFF000000, 1, 0xFF000000)
                                        renderDrawBoxWithBorder(wposX - 24, wposY + renderGetFontDrawHeight(CNTrenderFont) + 9, math.clamp(sampGetPlayerHealth(i), 0, 100) * 1 / 2, 7, preset["Recolorer"]["Recolorer"] and preset["Recolorer"]["PlayerHealth"] or 0xFFFF0000, 1, 0x00000000)
                                        if sampGetPlayerArmor(i) > 1 then
                                            renderDrawBoxWithBorder(wposX - 24, wposY + renderGetFontDrawHeight(CNTrenderFont) + 4, 100 / 2, 7, preset["Recolorer"]["Recolorer"] and preset["Recolorer"]["PlayerArmor2"] or 0xFF000000, 1, 0xFF000000)
                                            renderDrawBoxWithBorder(wposX - 24, wposY + renderGetFontDrawHeight(CNTrenderFont) + 4, sampGetPlayerArmor(i) / 2, 7, preset["Recolorer"]["Recolorer"] and preset["Recolorer"]["PlayerArmor"] or 0xFFFFFFFF, 1, 0x00000000)
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end

        

        for k, v in pairs(chatBubbles) do
            if os.time() > v["time"] then
                table.remove(chatBubbles, i);
            else
                local getted, remotePlayer = sampGetCharHandleBySampPlayerId(v["playerid"])
                if getted then
                    if isCharOnScreen(remotePlayer) then
                        local remotePlayerX, remotePlayerY, remotePlayerZ = getBodyPartCoordinates(8, remotePlayer);
                        local myPosX, myPosY, myPosZ = getCharCoordinates(playerPed)
                        local dist = getDistanceBetweenCoords3d(remotePlayerX, remotePlayerY, remotePlayerZ, myPosX, myPosY, myPosZ)
                        if dist <= v["dist"] and not isGamePaused() then
                            if isCharOnScreen(remotePlayer) then
                                local camX, camY, camZ = getActiveCameraCoordinates()
                                local wposX, wposY = convert3DCoordsToScreen(remotePlayerX, remotePlayerY, remotePlayerZ + 0.450 + (dist * 0.05))
                                local result, colPoint = processLineOfSight(camX, camY, camZ, remotePlayerX, remotePlayerY, remotePlayerZ, true, false, false, true, false, false, false, true) 
                                if not result then
                                    local rr, gg, bb, aa = explode_argb(v["color"])
                                    v["color"] = join_argb(255, rr, gg, bb)
                                    renderFontDrawText(CNTrenderFont, v["text"], wposX - renderGetFontDrawTextLength(CNTrenderFont, v["text"]) / 2, wposY - renderGetFontDrawHeight(CNTrenderFont) - 2, v["color"])
                                end
                            end
                        end
                    end
                end
            end
        end
    end
end


local gameTextUsedServer = false

local hideAcs = false

local hiding_accessories = (function()
	local mod = {}

	local LocalPed = SCNetGame:RefNetGame():GetPlayerPool():GetLocalPlayer():GetPed()
	local ActiveCam = ffi.cast("uint8_t*", 0xB6F028 + 0x59)

	local function hideAccessories(BOOL)
		if LocalPed:HasAccessory() then
			local t = LocalPed.m_accessories
			for i = 0, 9 do
				if t.m_bNotEmpty[i] == 1 then
					local ent = ffi.cast("SCEntity*", t.m_pObject[i]).m_pGameEntity
					ent.bIsVisible = BOOL
				end
			end
		end
	end

	function mod.process()
		local mode = cameraMode(ActiveCam[0])
		if mode == CAM.CAMERA or mode == CAM.SNIPER then
			if not hideAcs then
				hideAccessories(false)
				hideAcs = true
			end
		elseif hideAcs then
			hideAccessories(true)
			hideAcs = false
		end
	end

	return mod
end)


local changed = false

local mouse_accel = (function()

	local nActiveCam = ffi.cast("uint8_t*", 0xB6F028 + 0x59)
	local pMenuData = 0xBA6748
	local uMenuOpened = ffi.cast("uint8_t*", pMenuData + 0x15C)
	local uMenuSelect = ffi.cast("uint8_t*", pMenuData + 0x15D)


	local fMouseAccel = {
		ptr = {
			vertical = ffi.cast("float*", 0xB6EC1C),
			horzntle = ffi.cast("float*", 0xB6EC1C)
		},
		org = {
			vertical = ffi.cast("float*", 0xB6EC1C)[0],
			horzntle = ffi.cast("float*", 0xB6EC1C)[0]
		}
	}
	local mod = {
        status = ini.settings.aisens, 
        camera = ini.settings.camera,
		aiming = ini.settings.aiming,
		sniper = ini.settings.aimingSniper,
	}

	function mod:process()
		if mod.status then
           
			if uMenuOpened[0] == 1 and uMenuSelect[0] == 39 then
				if not changed then
					mod:uninit()
					changed = true
				end
			else
				if changed then
					changed = false
					mod:init()
				end

				local mode = cameraMode(nActiveCam[0])
				local boost = representIntAsFloat(readMemory(0xFDEAC5, 4, true))

				if mode == CAM.SNIPER or mode == CAM.ROCKET or mode == CAM.ROCKET_HS or mode == CAM.CAMERA then
					boost = mod.sniper
				elseif mode == CAM.AIMING or mode == CAM.AIMWEAPON or mode == CAM.ATTACHED then
					boost = mod.aiming
				else
				    boost = mod.camera
				end

				fMouseAccel.ptr.vertical[0] = boost / 1000
				fMouseAccel.ptr.horzntle[0] = boost / 1000
			end
		end
	end

	function mod:init()
		fMouseAccel.org.vertical = fMouseAccel.ptr.vertical[0]
		fMouseAccel.org.horzntle = fMouseAccel.ptr.horzntle[0]
	end

	function mod:uninit()
		fMouseAccel.ptr.vertical[0] = representIntAsFloat(readMemory(0xFDEAC5, 4, true))
		fMouseAccel.ptr.horzntle[0] = representIntAsFloat(readMemory(0xFDEAC5, 4, true))
        ini.settings.aisens = false save() checkboxes.aisens[0] = ini.settings.aisens
        imgui.Notify(script_name.."{FFFFFF} Функция {88aa62}Ai-Sens {dc4747}отключена {FFFFFF}т.к вы изменили чувствительность мыши через меню игры.", 5000, 520)
	end
    return mod
end)

function main()
    --------------------- [ dual monitor fix] --------------
    ffi.C.GetWindowRect(ffi.C.GetActiveWindow(), rcClip);
    ffi.C.ClipCursor(rcClip);
    --------------------------------------------------------
    while not isSampAvailable() do wait(0) end

    CTimeCycle_DATA()
    getobjdists()
    if ffi.string(buffers.multilineText) == "" then
        buffers.multilineText = new.char[10000](u8(table.concat(objdists, "\n")))
    end

    openMenuKeys = hotkey.RegisterHotKey('openMenu', false, decodeJson(ini.settings.openmenukeys), function() if not sampIsCursorActive() then UI.main[0] = not UI.main[0] end end)
    --sampAddChatMessage(script_name.."{FFFFFF} Меню: {dc4747}"..ini.commands.openmenu.." {FFFFFF}или {dc4747}"..table.concat(rkeys.getKeysName(openMenuKeys:GetHotKey()), " + ")..". {FFFFFF}Версия: {dc4747}"..script_version.." {FFFFFF}Автор: {dc4747}"..script_author, 3000)
    imgui.Notify(script_name.."{FFFFFF} Меню: {dc4747}"..ini.commands.openmenu.." {FFFFFF}или {dc4747}"..table.concat(rkeys.getKeysName(openMenuKeys:GetHotKey()), " + ")..". {FFFFFF}Версия: {dc4747}"..script_version.." {FFFFFF}Автор: {dc4747}"..script_author, 5000, 520)
    loadSounds()--ugenrl
    pcall(playSound, ini.ugenrl_sounds[24], 0.0) --init func__
    gotofunc("all")--load all func
    
    if getModuleHandle("timecycle24.asi") ~= 0 or getModuleHandle("timecycle24") ~= 0 then
        NUMHOURS = 24
        bTimecyc24h = true
    else
        NUMHOURS = 8
        bTimecyc24h = false
    end
    
    
    cntfont()

    lua_thread.create(Ugenrl)

    while true do wait(0)

        if okApi and ini.settings.sightObjectsFix then
            hiding_accessories():process()
        end

        if ini.settings.paralandingfix and isCharPlayingAnim(PLAYER_PED, "FALL_front") and getCurrentCharWeapon(PLAYER_PED) == 46 then
            taskPlayAnimNonInterruptable(PLAYER_PED, "PARA_LAND", "PARACHUTE", 10.0, 0, 0, 0, 0, -2)
            wait(1680)
            clearCharTasksImmediately(PLAYER_PED)
        end

        if sampGetGamestate() == 2 then -- функции которые нуждаются в вызове после подключения на сервер
            while sampGetGamestate() ~= 3 do wait(0) end
    
            if representIntAsFloat(readMemory(0xFFFC90, 4, true)) ~= representIntAsFloat(readMemory(sampGetServerSettingsPtr() + 39, 4, true)) then
                memory_setfloat(0xFFFC90, representIntAsFloat(readMemory(sampGetServerSettingsPtr() + 39, 4, true)), true)

                gotofunc("SetDistNickNames")
                gotofunc("GTATime")
                gotofunc("GTAWeather")
                
            end
        end



        if not sampIsCursorActive() then
            if ini.settings.chatt and isKeyJustPressed(84) then
                sampSetChatInputEnabled(true)
            end
        end

        if isKeyJustPressed(72) and isCharInAnyPoliceVehicle(PLAYER_PED) then
            if isCarSirenOn(storeCarCharIsInNoSave(PLAYER_PED)) then
                switchCarSiren(storeCarCharIsInNoSave(PLAYER_PED), false)
            else
                switchCarSiren(storeCarCharIsInNoSave(PLAYER_PED), true)
            end
        end


        
        
        -----
        if ini.settings.aisens then
            mouse_accel():process()
        end
        

        if ini.settings.vehCameraTweak then
            if isCharInAnyCar(PLAYER_PED) then
                local car = storeCarCharIsInNoSave(PLAYER_PED)
                local modelId = getCarModel(car)
                setVehicleCameraTweak(modelId, 1.0, 1.0, 0.09)
            end
        end
        


        if ini.cleaner.autoclean then
            if tonumber(get_memory()) > tonumber(ini.cleaner.limit) then
                gotofunc("CleanMemory")
            end
        end
        
        
        if ini.settings.sync_time and not ini.settings.gtatime then
            
            if readMemory(0xB70153, 1, true) ~= os.date("%H") then
                ini.settings.hours = os.date("%H")
                gotofunc("SetTime")
            end
           
            if readMemory(0xB70152, 1, true) ~= os.date("%M") then
                ini.settings.min = os.date("%M")
                gotofunc("SetTime")
            end
        end

       

        if not ini.settings.sync_time and not ini.settings.gtatime and not ini.settings.gtaweather then
            if ini.settings.blockweather == true and readMemory(0xC81320, 2, true) ~= ini.settings.weather then gotofunc("SetWeather") end
            if ini.settings.blocktime == true and readMemory(0xB70153, 1, true) ~= ini.settings.hours then gotofunc("SetTime") end
        end
        
        

        if ini.settings.antiblockedplayer and not isCharInAnyCar(PLAYER_PED) then
            for i = 0, sampGetMaxPlayerId(true) do
                if sampIsPlayerConnected(i) then
                    local result, id = sampGetCharHandleBySampPlayerId(i)
                    if result then
                        if doesCharExist(id) then
                            local x, y, z = getCharCoordinates(id)
                            local mX, mY, mZ = getCharCoordinates(PLAYER_PED)
                            if 0.70 > getDistanceBetweenCoords3d(x, y, z, mX, mY, mZ) then
                                setCharCollision(id, false)
                            end
                        end
                    end
                end
            end
        end

        


        if ini.settings.givemedist then
            if isCharInAnyPlane(PLAYER_PED) or isCharInAnyHeli(PLAYER_PED) then --airveh dist 


                if memory_getfloat(0xB7C7F0, true) ~= ini.settings.drawdistair then 
                    memory_setfloat(0xB7C7F0, ini.settings.drawdistair, true) 
                    memory_setfloat(0xC992F0, ini.settings.fog, true) 
                end 
            else 
                if memory_getfloat(0xB7C7F0, true) ~= ini.settings.drawdist and getCurrentCharWeapon(PLAYER_PED) ~= 46 then 
                    memory_setfloat(0xB7C7F0, ini.settings.drawdist, true) 
                    memory_setfloat(0xC992F0, ini.settings.fog, true) 
                end 
                if tonumber(("%.1f"):format(memory_getfloat(0xB7C7F0, true))) ~= ini.settings.drawdistpara and getCurrentCharWeapon(PLAYER_PED) == 46 then 
                    memory_setfloat(0xB7C7F0, ini.settings.drawdistpara, true) 
                end 
            end 

            if memory_getfloat(0xC992F0, true) >= memory_getfloat(0xB7C7F0, true) then --fix bug dist 
                memory_setfloat(0xC992F0, ini.settings.drawdist - 1.0, true) 
                ini.settings.fog = ini.settings.drawdist - 1.0 
                save() 
            end 
        end

        


        --------------------------
        if ini.settings.framelimiter then
            if isPauseMenuActive() then
                TARGET_FRAMERATE = 999
            else
                if isCharOnFoot(PLAYER_PED) and TARGET_FRAMERATE ~= ini.smart_fps.pedfps and not isCharSwimming(PLAYER_PED) and getCurrentCharWeapon(PLAYER_PED) ~= 34 and getCurrentCharWeapon(PLAYER_PED) ~= 41 then
                    TARGET_FRAMERATE = ini.smart_fps.pedfps
                elseif isCharOnFoot(PLAYER_PED) and TARGET_FRAMERATE ~= ini.smart_fps.snipergunfps and not isCharSwimming(PLAYER_PED) and getCurrentCharWeapon(PLAYER_PED) == 34 then
                    TARGET_FRAMERATE = ini.smart_fps.snipergunfps
                elseif isCharOnFoot(PLAYER_PED) and TARGET_FRAMERATE ~= ini.smart_fps.spraygunfps and not isCharSwimming(PLAYER_PED) and getCurrentCharWeapon(PLAYER_PED) == 41 then
                    TARGET_FRAMERATE = ini.smart_fps.spraygunfps
                end
                if isCharInAnyHeli(PLAYER_PED) and TARGET_FRAMERATE ~= ini.smart_fps.helifps then
                    TARGET_FRAMERATE = ini.smart_fps.helifps
                elseif isCharInAnyPlane(PLAYER_PED) and TARGET_FRAMERATE ~= ini.smart_fps.planefps then
                    TARGET_FRAMERATE = ini.smart_fps.planefps
                elseif isCharInAnyCar(PLAYER_PED) and not isCharInAnyPlane(PLAYER_PED) and not isCharInAnyHeli(PLAYER_PED) and not isCharInAnyBoat(PLAYER_PED) then
                    if isCharInAnyMotoBike(PLAYER_PED) and TARGET_FRAMERATE ~= ini.smart_fps.motofps then
                        TARGET_FRAMERATE = ini.smart_fps.motofps
                    end
                    if isCharInAnyBike(PLAYER_PED) and TARGET_FRAMERATE ~= ini.smart_fps.bikefps then
                        TARGET_FRAMERATE = ini.smart_fps.bikefps
                    end
                    if isCharSittingInAnyCar(PLAYER_PED) and not isCharInAnyPlane(PLAYER_PED) and not isCharInAnyHeli(PLAYER_PED) and not isCharInAnyMotoBike(PLAYER_PED) and not isCharInAnyBike(PLAYER_PED) and TARGET_FRAMERATE ~= ini.smart_fps.vehfps then
                        TARGET_FRAMERATE = ini.smart_fps.vehfps
                    end
                elseif isCharInAnyBoat(PLAYER_PED) and TARGET_FRAMERATE ~= ini.smart_fps.boatfps then
                    TARGET_FRAMERATE = ini.smart_fps.boatfps
                elseif isCharSwimming(PLAYER_PED) and TARGET_FRAMERATE ~= ini.smart_fps.swimfps then
                    TARGET_FRAMERATE = ini.smart_fps.swimfps
                end
            end
        end
        -----------------------------

        


        


        
        --fix bug photograph
        if getCurrentCharWeapon(PLAYER_PED) == 43 and readMemory(0x70476E, 4, true) == 2866 and readMemory(0x53E227, 1, true) ~= 233 then
            writeMemory(0x53E227, 1, 0xE9, true)
        elseif getCurrentCharWeapon(PLAYER_PED) ~= 43 and readMemory(0x53E227, 1, true) ~= 195 and readMemory(0x70476E, 4, true) == 2866 then
            writeMemory(0x53E227, 1, 0xC3, true)
        end
        --fix bug photograph
        
        if isLookingAtPlayer() and not gameTextUsedServer then
            DrawIndicators()
        end
        renderCustomTags()


        -----
    end
end

local frequency_large = ffi.new("LARGE_INTEGER")
kernel32.QueryPerformanceFrequency(frequency_large)
local performance_frequency = tonumber(frequency_large.QuadPart)

local function get_current_ms()
    local ticks_large = ffi.new("LARGE_INTEGER")
    kernel32.QueryPerformanceCounter(ticks_large)
    return tonumber(ticks_large.QuadPart) * (1000 / performance_frequency)
end

local winmm = ffi.load("winmm.dll")

local _last_frame_time = 0

perfect_sleep = function(ms)
    local target = get_current_ms() + ms

    while get_current_ms() < target do end
end


function onD3DPresent()
    
    if ini.settings.framelimiter then
        if TARGET_FRAMERATE >= 4 and TARGET_FRAMERATE <= 299 then
            
            if _last_frame_time ~= 0 then
                local time_lost_to_swap =  (winmm.timeGetTime() - _last_frame_time)
                local time_to_swap = (1000 / TARGET_FRAMERATE )
                
                if time_lost_to_swap < time_to_swap then
                    perfect_sleep(time_to_swap - time_lost_to_swap)
                end
            end

            _last_frame_time = winmm.timeGetTime()
        end
    end

    if ini.settings.fastquit and readMemory(0xC17040+0x10, 1, true) == 1 then
        sampSetGamestate(5)
        os.exit(0)
    end


end


function Ugenrl()
    while true do wait(0)
    
        if ini.ugenrl_main.enable and sampGetGamestate() == 3 then
            if ini.ugenrl_main.mode == 0 or ini.ugenrl_main.mode == 1 then
                if ini.ugenrl_main.weapon then
                    if isCharShooting(PLAYER_PED) then
                        playSound(ini.ugenrl_sounds[getCurrentCharWeapon(PLAYER_PED)], ini.ugenrl_volume.weapon)
                    
                        if weaponSoundDelayGuns[getCurrentCharWeapon(PLAYER_PED)] then wait(weaponSoundDelayGuns[getCurrentCharWeapon(PLAYER_PED)]) end
                    end
                    if ini.ugenrl_main.enemyWeapon then
                        local myX, myY, myZ = getCharCoordinates(PLAYER_PED)
                        repeat
                            local hasFoundChars, randomCharHandle = findAllRandomCharsInSphere(myX, myY, myZ, ini.ugenrl_main.enemyWeaponDist, true, true)			
                            if hasFoundChars and hasFoundChars ~= nil and isCharShooting(randomCharHandle) then
    
                                playSound(ini.ugenrl_sounds[getCurrentCharWeapon(randomCharHandle)], ini.ugenrl_volume.weapon + 0.20, randomCharHandle)
                                if weaponSoundDelayGuns[getCurrentCharWeapon(randomCharHandle)] then wait(weaponSoundDelayGuns[getCurrentCharWeapon(randomCharHandle)]) end
                            end
                        until not hasFoundChars
                    end
                end
                if playPain then
                    playSound(ini.ugenrl_sounds.pain, ini.ugenrl_volume.pain)
                    playPain = false
                    if weaponSoundDelayPainAndHit[dmgWeaponId] then wait(weaponSoundDelayPainAndHit[dmgWeaponId]) end
                end
            end
            if playHit then
                playSound(ini.ugenrl_sounds.hit, ini.ugenrl_volume.hit)
                playHit = false
                if weaponSoundDelayPainAndHit[dmgWeaponId] then wait(weaponSoundDelayPainAndHit[dmgWeaponId]) end
            end
            if playKill then
                playSound(ini.ugenrl_sounds.kill, ini.ugenrl_volume.kill)
                playKill = false
            end
        end
    
    
       
    end
end

function onExitScript(quitGame)
    if quitGame and ini.settings.fastquit then
        sampSetGamestate(5)
        os.exit(0)
    end
end


function onWindowMessage(msg, wparam, lparam)
    if wparam == 27 then
        
        if UI.main[0] or UI.tws[0] or UI.tcyc[0] then
            if msg == wm.WM_KEYDOWN then
                consumeWindowMessage(true, false)
            elseif msg == wm.WM_KEYUP then
                if UI.main[0] then
                    UI.main[0] = false
                elseif UI.tws[0] then
                    UI.tws[0] = not UI.tws[0]
                elseif UI.tcyc[0] then
                    UI.tcyc[0] = false
                end
            end
        end
    end

    if ini.settings.mapzoomfixer and msg == 522 and readMemory(0xBA68A5, 1, true) == 5 then
        local zoomLevel = memory_getfloat(0xBA67AC, true)
        if wparam == 7864320 and zoomLevel < 1000.0 then
            memory_setfloat(0xBA67AC, zoomLevel + 42.0, false)
        elseif wparam == 4287102976 and zoomLevel > 300.0 then
            memory_setfloat(0xBA67AC, zoomLevel - 42.0, false)
        end
    end

    if ini.settings.dual_monitor_fix then
        if msg == wm.WM_KILLFOCUS then
            ffi.C.GetClipCursor(rcOldClip)
            ffi.C.ClipCursor(rcOldClip)
        elseif msg == wm.WM_SETFOCUS then
            ffi.C.GetWindowRect(ffi.C.GetActiveWindow(), rcClip)
            ffi.C.ClipCursor(rcClip)
        end
    end

    if ini.nop_samp_keys.key_ALTENTER and msg == 261 and wparam == 13 then
        consumeWindowMessage(true, true)
    end
end

function displayCustomText(entryName, text, x, y, width, height, style, alignment, color)
    -- Установка выравнивания текста
    if alignment == 1 then
        setTextJustify(true) -- Левое выравнивание.
    elseif alignment == 2 then
        setTextCentre(true) -- Центральное выравнивание.
    elseif alignment == 3 then
        setTextRightJustify(true) -- Правое выравнивание.
    end

    local function explode_argb(argb)
        local a = bit.band(bit.rshift(argb, 24), 0xFF)
        local r = bit.band(bit.rshift(argb, 16), 0xFF)
        local g = bit.band(bit.rshift(argb, 8), 0xFF)
        local b = bit.band(argb, 0xFF)
        return r, g, b, a
    end

    -- Установка текста и параметров отображения
    setGxtEntry(entryName, text) -- entryName (Может быть любое название при вызове), текст.
    setTextScale(width, height) -- Ширина, высота.
    
    setTextColour(explode_argb(color)) -- Цвет в формате rgba.
    setTextEdge(1.0, 0, 0, 0, 255) -- Ширина обводки, цвет обводки.
    setTextFont(style) -- Стиль 0-3.
    setTextProportional(true)
    displayText(x, y, entryName) -- Позиция по оси x и y, и уже наш текст.
end

function isLookingAtPlayer()
    return readMemory(0xB6F028+0x2B, 1, true) == 1
end

function DrawIndicators()
    local health = getCharHealth(PLAYER_PED)

    if preset["HPHud"]["Status"] and not sampIsScoreboardOpen() and readMemory(0xBA6769, 1, false) ~= 0 and readMemory(0xBA676C, 1, true) == 0 and health > 0 then
        if health > 999 then health = "999" end
        displayCustomText("hp", health.. (preset["HPHud"]["hptext"] and "_hp" or ""), preset["HPHud"]["posX"], preset["HPHud"]["posY"], preset["HPHud"]["sizeX"], preset["HPHud"]["sizeY"], preset["HPHud"]["fonts"], 1, preset["HPHud"]["Color"])
    end

    local armour = getCharArmour(PLAYER_PED)

    if preset["ArmorHud"]["Status"] and not sampIsScoreboardOpen() and readMemory(0xBA6769, 1, false) ~= 0 and readMemory(0xBA676C, 1, true) == 0 and armour > 0 then
        if armour > 999 then armour = "999" end
        displayCustomText("ar", armour.. (preset["ArmorHud"]["armortext"] and "_ar" or ""), preset["ArmorHud"]["posX"], preset["ArmorHud"]["posY"], preset["ArmorHud"]["sizeX"], preset["ArmorHud"]["sizeY"], preset["ArmorHud"]["fonts"], 1, preset["ArmorHud"]["Color"])
    end
    
end


function math.clamp(x, min, max)
    return math.max(math.min(x, max), min)
end


function getobjdists()
    local file = io.open("moonloader\\GameTweaker\\Objects_Dist.txt", "a+") -- открываем и создаем файл
    file:close() -- закрываем, это если не будет файла то он создатся. Да да это гениально!
    local file = io.open("moonloader\\GameTweaker\\Objects_Dist.txt", "a+") -- открываем
    for line in file:lines() do -- читаем его построчно
        objdists[#objdists+1] = line -- записываем строки в массив
    end
    file:close() -- закрываем файл
end



-- Функция для получения списка файлов с определенным расширением в указанной директории
function getTxtFilesInDirectory(directory)
    for filename in lfs.dir(directory) do  -- Перебор файлов в директории
        if filename:match("%.json$") then  -- Проверка, соответствует ли файл нужному расширению
            table.insert(txtFiles, filename)  -- Добавление названия файла в таблицу txtFiles
        end
    end
    return txtFiles
end


local txtFilesInCurrentDirectory = getTxtFilesInDirectory(getGameDirectory().."\\moonloader\\GameTweaker\\IE-presets")  -- Получение списка файлов

local selectedFile = 1  -- По умолчанию выбран первый файл

function getSelect(id, name)
    for i, v in ipairs(name) do
        if v == id then
            n = i
        end
    end
    return n
end

local tempName
local tempIter

function drawFileSelection()
    imgui.MainBox("Пресеты", imgui.ImVec2(120,180), 0)
       local col1 = imgui.ImVec4(ini.BeginColor.r, ini.BeginColor.g, ini.BeginColor.b, ini.BeginColor.a)
        local col2 = imgui.ImVec4(ini.ColorText.r, ini.ColorText.g, ini.ColorText.b, ini.ColorText.a)
        imgui.PushFont(fonts[22])
        imgui.PushStyleColor(imgui.Col.Text, col1)
        imgui.Text(u8"Пресеты")
        imgui.PopStyleColor()
        imgui.PopFont()
        imgui.Spacing()
        imgui.PushStyleColor(imgui.Col.Text, col2)
            for i, filename in pairs(txtFilesInCurrentDirectory) do
                imgui.PushFont(iconFont)
                if imgui.Button(fa.ICON_FA_TRASH.."##" .. i) and filename ~= "Default.json" then
                    tempName = filename
                    tempIter = i
                    imgui.OpenPopup(u8'Удаление пресета')
                end
                
                
                imgui.PopFont()
            
                imgui.SameLine()
                if selectedFile ~= getSelect(ini.settings.currentpreset, txtFilesInCurrentDirectory) then
                    selectedFile = getSelect(ini.settings.currentpreset, txtFilesInCurrentDirectory)
                end
                if imgui.Selectable((string.gsub(u8(filename), ".json", "")), selectedFile == i) then 
                    selectedFile = i  -- Обновление выбранного файла 
                    ini.settings.currentpreset = filename
                    save()
                    getJson()
                    jsonExist(IEPresets)
                    gotofunc("InterfaceElementEditor") 
                    gotofunc("Recolorer")
                    imgui_Data()
                end
            
            end
        
            if imgui.BeginPopupModal(u8'Удаление пресета', nil, imgui.WindowFlags.NoResize) then
                imgui.Text(u8"Вы действительно хотите удалить "..u8:encode(tempName).." ?")
                imgui.SetCursorPosX(imgui.GetCursorPos().x + 60)
                if imgui.Button(u8"Удалить", imgui.ImVec2(90, 24)) and tempName ~= "Default.json" then
                    table.remove(txtFilesInCurrentDirectory, tempIter)  -- Удаляем пресет из списка
                    selectedFile = 0  -- Сбрасываем выбранный файл, так как он уже удален
                    os.remove(getGameDirectory().."\\moonloader\\GameTweaker\\IE-presets\\"..tempName)
                    imgui.CloseCurrentPopup()
                end
                imgui.SameLine()
                imgui.SetCursorPosX(imgui.GetCursorPos().x + 10)
                if imgui.Button(u8"Отмена", imgui.ImVec2(80, 24)) then
                    imgui.CloseCurrentPopup()
                end
                imgui.EndPopup()
            end
            

        imgui.PopStyleColor()
    imgui.EndChild()
end




local navigations = {
    --====[[какая вкладка активна?]]====--
    activeTab = {
        home = new.int(1),
        fixesandpatches = new.int(1),
        graphics = new.int(1),
        optimization = new.int(1),
        gameinterface = new.int(1),
    },
    
    --===================================--
    home = {
        fa.ICON_FA_HOME..u8'\tHome',
        fa.ICON_FA_WRENCH..u8'\tFixes & Patches',
        fa.ICON_FA_DESKTOP..u8'\tGraphics',
        fa.ICON_FA_CHART_AREA..u8'\tOptimization',
        fa.ICON_FA_VOLUME_UP..u8'\tSounds',
        fa.ICON_FA_EDIT..u8'\tInterface',
        fa.ICON_FA_ALIGN_LEFT..u8'\tCommands',
        fa.ICON_FA_PAINT_ROLLER..u8'\tDesign',
        --fa.ICON_FA_COG..u8"\tSettings",
    },
    fixesandpatches = {
        u8"Исправления",
        u8"Патчи",
    },
    current_fixesandpatches = 1,
    graphics = {
        u8'Погода и время',
        u8'Прорисовка',
        u8'Тени',
        u8'Эффекты',
        u8'Таймцикл',
        u8'Параметры экрана',
    },
    current_graphics = 1,
    optimization = {
        u8'Очистка памяти',
        u8'Кастомные неймтеги',
        u8'Ограничитель кадров',
        u8'Прочее',
    },
    current_optimization = 1,
    gameinterface = {
        u8'Патроны',
        u8'Здоровье',
        u8'Деньги',
        u8'Радар',
        u8'Меню игры',
        u8'Прицел',
        u8'Кислород',
        u8'Броня',
        u8'Оружие',
        u8'Розыск',
        u8'Часы',
    },
    sounds = {
        u8'Ultimate Genrl',
        u8'Game Sounds',
    },
    current_sounds = 1,
    interface_elemets = {
        u8"Элементы интерфейса",
        u8"Цвета элементов",
        u8"Индикаторы",
        u8"Пресеты",
        u8"Прочее",
    },
    current_elemets = 1,
}



local twsrender = imgui.OnFrame(
    function() return UI.tws[0] end,
    function(self)
        self.HideCursor = not UI.tws[0]
        if isKeyDown(32) and self.HideCursor == false then
            self.HideCursor = true
        elseif not isKeyDown(32) and self.HideCursor == true and UI.tws[0] then
            self.HideCursor = false
        end
        imgui.SetNextWindowPos(imgui.ImVec2(sizeX / 2, sizeY / 2), imgui.Cond.FirstUseEver, imgui.ImVec2(0.5, 0.5))
        imgui.SetNextWindowSize(imgui.ImVec2(350, -1), imgui.Cond.FirstUseEver)
        imgui.PushStyleColor(imgui.Col.WindowBg, imgui.ImVec4(0.0, 0.0, 0.0, 1.0))
        imgui.Begin(u8"Редактор погоды и времени", UI.tws, imgui.WindowFlags.NoCollapse + imgui.WindowFlags.NoTitleBar + imgui.WindowFlags.NoResize)
            imgui.Text(u8"Погода:")
            imgui.SameLine()
            imgui.SetCursorPosX(80)
            if imgui.CustomSlider(u8"##Weather", sliders.weather, 0, 45, u8"", 230) then
                ini.settings.weather = sliders.weather[0]
                save()
                gotofunc("SetWeather")
            end
            imgui.SameLine()
            imgui.PushItemWidth(25)
            if imgui.InputInt(u8"##Weather_input", sliders.weather, 0, 45) then
                -- Проверка минимального значения
                if sliders.weather[0] < 0 then
                    sliders.weather[0] = 0
                end
                -- Проверка максимального значения
                if sliders.weather[0] > 45 then
                    sliders.weather[0] = 45
                end
                ini.settings.weather = sliders.weather[0]
                save()
                gotofunc("SetWeather")
            end
            imgui.PopItemWidth()

            imgui.Text(u8"Часы:")
            imgui.SameLine()
            imgui.SetCursorPosX(80)
            if imgui.CustomSlider(u8"##hours", sliders.hours, 0, 23, u8"", 230) then
                ini.settings.hours = sliders.hours[0]
                save()
                gotofunc("SetTime")
            end
            imgui.SameLine()
            imgui.PushItemWidth(25)
            if imgui.InputInt(u8"##hours_input", sliders.hours, 0, 23) then
                -- Проверка минимального значения
                if sliders.hours[0] < 0 then
                    sliders.hours[0] = 0
                end
                -- Проверка максимального значения
                if sliders.hours[0] > 23 then
                    sliders.hours[0] = 23
                end
                ini.settings.hours = sliders.hours[0]
                save()
                gotofunc("SetTime")
            end
            imgui.PopItemWidth()

            imgui.Text(u8"Минуты:")
            imgui.SameLine()
            imgui.SetCursorPosX(80)
            if imgui.CustomSlider(u8"##min", sliders.min, 0, 59, u8"", 230) then
                ini.settings.min = sliders.min[0]
                save()
                gotofunc("SetTime")
            end
            imgui.SameLine()
            imgui.PushItemWidth(25)
            if imgui.InputInt(u8"##min_input", sliders.min, 0, 59) then
                -- Проверка минимального значения
                if sliders.min[0] < 0 then
                    sliders.min[0] = 0
                end
                -- Проверка максимального значения
                if sliders.min[0] > 59 then
                    sliders.min[0] = 59
                end
                ini.settings.min = sliders.min[0]
                save()
                gotofunc("SetTime")
            end
            imgui.PopItemWidth()

            if imgui.Checkbox(u8"Блокировать изменение погоды сервером", checkboxes.blockweather) then
                ini.settings.blockweather = checkboxes.blockweather[0]
                save()
                gotofunc("BlockWeather")
                gotofunc("SetWeather")
            end
            if imgui.Checkbox(u8"Блокировать изменение времени сервером", checkboxes.blocktime) then
                ini.settings.blocktime = checkboxes.blocktime[0]
                save()
                gotofunc("BlockTime")
                gotofunc("SetTime")
            end
            

        imgui.PopStyleColor()
        imgui.End()
    end
)


local timecyc_creator_render = imgui.OnFrame(
    function() return UI.tcyc[0] end,
    function(tself)
        tself.HideCursor = not UI.tcyc[0]
        if isKeyDown(32) and tself.HideCursor == false then
            tself.HideCursor = true
        elseif not isKeyDown(32) and tself.HideCursor == true and UI.tcyc[0] then
            tself.HideCursor = false
        end
    
        imgui.SetNextWindowPos(imgui.ImVec2(sizeX / 2, sizeY / 2), imgui.Cond.FirstUseEver, imgui.ImVec2(0.5, 0.5))
        imgui.SetNextWindowSize(imgui.ImVec2(660, 700), imgui.Cond.FirstUseEver)
        imgui.PushStyleColor(imgui.Col.WindowBg, imgui.ImVec4(0.0, 0.0, 0.0, 1.0))
        imgui.Begin(u8"Редактор таймцикла", UI.tcyc)
        imgui.PushFont(fonts[18])
        if not ini.settings.blocktime or not ini.settings.blockweather then
            imgui.Text(u8"Функция не доступна на данный момент.\nВключите блокировку погоды и времени.")
        else

            if ini.settings.gtatime or ini.settings.sync_time or ini.settings.gtaweather then
                imgui.Text(u8"Функция не доступна на данный момент.\nОтключите цикл времени и погоды, синхронизацию игрового времени с ПК.")
            else
                if imgui.Button(u8"Сбросить таймцикл") then
                    CTimeCycle.Initialise()
                end
                imgui.NewLine()
                Im_Update()
                if ini.fixtimecyc.active then
                    imgui.Text(u8"У вас включено исправление таймцикла для выключенной пост-обработки.\nИспользуйте: "..u8:encode(ini.commands.fixtimecyc)..u8" для отключения.")
                end
                
                
                imgui.PushItemWidth(400)
                local i = NUMWEATHERS * CTimeCycle.GetCurrentHourTimeId() + CurrWeather[0]
            
                CurrWeather[0] = Im.CurrWeather[0]
                NextWeather[0] = Im.NextWeather[0]


                if imgui.Combo(u8"Текущая погода", Im.CurrWeather, weatherchar, #weather) then
                    CurrWeather[0] = Im.CurrWeather[0]
                    ini.settings.weather = Im.CurrWeather[0]
                    save()
                end

                if imgui.Combo(u8"Следующая погода", Im.NextWeather, weatherchar, #weather) then
                    NextWeather[0] = Im.NextWeather[0]
                end

                if imgui.SliderInt(u8"Часы", sliders.hours, 0, 23, "%.0f") then ini.settings.hours = sliders.hours[0] save() gotofunc("SetTime") end

                if imgui.SliderInt(u8"Минуты", sliders.min, 0, 59, "%.0f") then ini.settings.min = sliders.min[0] save() gotofunc("SetTime") end

                if imgui.ColorEdit3(u8"Окружение", Im.AmbRGB) then
                    CTimeCycle.m_nAmbientRed[i], CTimeCycle.m_nAmbientGreen[i], CTimeCycle.m_nAmbientBlue[i] = Im.AmbRGB[0] * 255, Im.AmbRGB[1] * 255, Im.AmbRGB[2] * 255
                end
                
                if imgui.ColorEdit3(u8"Освещение динам. объектов", Im.AmbObjRGB) then
                    CTimeCycle.m_nAmbientRed_Obj[i], CTimeCycle.m_nAmbientGreen_Obj[i], CTimeCycle.m_nAmbientBlue_Obj[i] = Im.AmbObjRGB[0] * 255, Im.AmbObjRGB[1] * 255, Im.AmbObjRGB[2] * 255
                end
        
                if imgui.ColorEdit3(u8"Небо верх", Im.SkyTopRGB) then
                    CTimeCycle.m_nSkyTopRed[i], CTimeCycle.m_nSkyTopGreen[i], CTimeCycle.m_nSkyTopBlue[i] = Im.SkyTopRGB[0] * 255, Im.SkyTopRGB[1] * 255, Im.SkyTopRGB[2] * 255
                end
        
                if imgui.ColorEdit3(u8"Небо низ", Im.SkyBottomRGB) then
                    CTimeCycle.m_nSkyBottomRed[i], CTimeCycle.m_nSkyBottomGreen[i], CTimeCycle.m_nSkyBottomBlue[i] = Im.SkyBottomRGB[0] * 255, Im.SkyBottomRGB[1] * 255, Im.SkyBottomRGB[2] * 255
                end
        
                if imgui.ColorEdit3(u8"Солнечный диск", Im.SunCoreRGB) then
                    CTimeCycle.m_nSunCoreRed[i], CTimeCycle.m_nSunCoreGreen[i], CTimeCycle.m_nSunCoreBlue[i] = Im.SunCoreRGB[0] * 255, Im.SunCoreRGB[1] * 255, Im.SunCoreRGB[2] * 255
                end
        
                if imgui.ColorEdit3(u8"Солнечная корона", Im.SunCoronaRGB) then
                    CTimeCycle.m_nSunCoronaRed[i], CTimeCycle.m_nSunCoronaGreen[i], CTimeCycle.m_nSunCoronaBlue[i] = Im.SunCoronaRGB[0] * 255, Im.SunCoronaRGB[1] * 255, Im.SunCoronaRGB[2] * 255
                end

                if imgui.SliderInt(u8"Размер солнца", Im.SunSz, 0, 127) then
                    CTimeCycle.m_fSunSize[i] = Im.SunSz[0]
                end
        
                if imgui.SliderInt(u8"Размер спрайта", Im.SpriteSz, 0, 127) then
                    CTimeCycle.m_fSpriteSize[i] = Im.SpriteSz[0]
                end
        
                if imgui.InputInt(u8"Яркость спрайта", Im.SpriteBrght, 1, 10) then
                    CTimeCycle.m_fSpriteBrightness[i] = Im.SpriteBrght[0]
                end
        
                if imgui.SliderInt(u8"Настройки теней", Im.ShadowStr, 0, 255) then
                    CTimeCycle.m_nShadowStrength[i] = Im.ShadowStr[0]
                end
        
                if imgui.SliderInt(u8"Четкость краев теней", Im.PoleShadowStr, 0, 255) then
                    CTimeCycle.m_nPoleShadowStrength[i] = Im.PoleShadowStr[0]
                end
        
                if imgui.SliderInt(u8"Сила освещения от объектов", Im.LightShadowStrength, 0, 255) then
                    CTimeCycle.m_nLightShadowStrength[i] = Im.LightShadowStrength[0]
                end
        
                if imgui.InputInt(u8"Расстояние до объектов", Im.FarClip, 1, 10) then
                    CTimeCycle.m_fFarClip[i] = Im.FarClip[0]
                end
        
                if imgui.InputInt(u8"Расстояние до тумана", Im.FogStart, 1, 10) then
                    CTimeCycle.m_fFogStart[i] = Im.FogStart[0]
                end
        
                if imgui.SliderInt(u8"Яркость света на земле", Im.LightsOnGroundBrightness, 0, 255) then
                    CTimeCycle.m_fLightsOnGroundBrightness[i] = Im.LightsOnGroundBrightness[0]
                end
        
                if imgui.ColorEdit3(u8"Нижние облака", Im.LowCloudsRGB) then
                    CTimeCycle.m_nLowCloudsRed[i], CTimeCycle.m_nLowCloudsGreen[i], CTimeCycle.m_nLowCloudsBlue[i] = Im.LowCloudsRGB[0] * 255, Im.LowCloudsRGB[1] * 255, Im.LowCloudsRGB[2] * 255
                end
                if imgui.ColorEdit3(u8"Верхние облака", Im.FluffyCloudsBotttomRGB) then
                    CTimeCycle.m_nFluffyCloudsBottomRed[i], CTimeCycle.m_nFluffyCloudsBottomGreen[i], CTimeCycle.m_nFluffyCloudsBottomBlue[i] = Im.FluffyCloudsBotttomRGB[0] * 255, Im.FluffyCloudsBotttomRGB[1] * 255, Im.FluffyCloudsBotttomRGB[2] * 255
                end
        
                if imgui.ColorEdit4(u8"Вода", Im.WaterRGBA, imgui.ColorEditFlags.AlphaBar) then
                    CTimeCycle.m_fWaterRed[i], CTimeCycle.m_fWaterGreen[i], CTimeCycle.m_fWaterBlue[i], CTimeCycle.m_fWaterAlpha[i] = Im.WaterRGBA[0] * 255, Im.WaterRGBA[1] * 255, Im.WaterRGBA[2] * 255, Im.WaterRGBA[3] * 255
                end
        
                if imgui.ColorEdit4("PostFx1", Im.PostFx1RGBA, imgui.ColorEditFlags.AlphaBar) then
                    CTimeCycle.m_fPostFx1Red[i], CTimeCycle.m_fPostFx1Green[i], CTimeCycle.m_fPostFx1Blue[i], CTimeCycle.m_fPostFx1Alpha[i] = Im.PostFx1RGBA[0] * 255, Im.PostFx1RGBA[1] * 255, Im.PostFx1RGBA[2] * 255, Im.PostFx1RGBA[3] * 255
                end
        
                if imgui.ColorEdit4("PostFx2", Im.PostFx2RGBA, imgui.ColorEditFlags.AlphaBar) then
                    CTimeCycle.m_fPostFx2Red[i], CTimeCycle.m_fPostFx2Green[i], CTimeCycle.m_fPostFx2Blue[i], CTimeCycle.m_fPostFx2Alpha[i] = Im.PostFx2RGBA[0] * 255, Im.PostFx2RGBA[1] * 255, Im.PostFx2RGBA[2] * 255, Im.PostFx2RGBA[3] * 255
                end
        
                if imgui.SliderInt(u8"Прозрачность облаков", Im.CloudAlpha, 0, 255) then
                    CTimeCycle.m_fCloudAlpha[i] = Im.CloudAlpha[0]
                end
        
                if imgui.SliderInt(u8"Мин. интенсивность освещения", Im.HighLightMinIntensity, 0 ,255) then
                    CTimeCycle.m_nHighLightMinIntensity[i] = Im.HighLightMinIntensity[0]
                end
        
                if imgui.SliderInt(u8"Прозрачность тумана на воде", Im.WaterFogAlpha, 0, 255) then
                    CTimeCycle.m_nWaterFogAlpha[i] = Im.WaterFogAlpha[0]
                end

                if imgui.SliderInt(u8"Сила освещения", Im.DirectionalMult, 0, 255) then
                    CTimeCycle.m_nDirectionalMult[i] = Im.DirectionalMult[0]
                end
        
                if imgui.Button(u8"Сохранить таймцикл") then
                    CTimeCycle.SaveToFile("timecyc")
                    printStringNow("Timecyc created!", 1000)
                end
        
                
               
                imgui.PopItemWidth()
            end
        end
        imgui.PopStyleColor()
        imgui.PopFont()
        imgui.End()
    end
)

function imgui.AddTextColoredHex(DL, pos, text, defaultColor, out, outcol, fontsize, font, alpha)
    local function explode_hex(hex)
        local r = tonumber(hex:sub(1, 2), 16)
        local g = tonumber(hex:sub(3, 4), 16)
        local b = tonumber(hex:sub(5, 6), 16)
        return r, g, b
    end

    local charIndex, lastColorCharIndex, lastColor = 0, -100, defaultColor

    imgui.PushFont(font)
    local text_without_colors = text:gsub('{%x%x%x%x%x%x}', '')
    for Char in text:gmatch('.') do
        charIndex = charIndex + 1
        if Char == '{' and text:sub(charIndex + 7, charIndex + 7) == '}' then
            local hexColor = text:sub(charIndex + 1, charIndex + 6)
            lastColorCharIndex = charIndex
            lastColor = hexColor
        end
        if charIndex < lastColorCharIndex or charIndex > lastColorCharIndex + 7 then
            local r, g, b = explode_hex(type(lastColor) == 'string' and lastColor or defaultColor)
            if out > 0 then
                DL:AddTextFontPtr(font, fontsize, imgui.ImVec2(pos.x + out, pos.y + out), imgui.GetColorU32Vec4(outcol), u8(Char))
                DL:AddTextFontPtr(font, fontsize, imgui.ImVec2(pos.x - out, pos.y - out), imgui.GetColorU32Vec4(outcol), u8(Char))
                DL:AddTextFontPtr(font, fontsize, imgui.ImVec2(pos.x + out, pos.y - out), imgui.GetColorU32Vec4(outcol), u8(Char))
                DL:AddTextFontPtr(font, fontsize, imgui.ImVec2(pos.x - out, pos.y + out), imgui.GetColorU32Vec4(outcol), u8(Char))
            end
            DL:AddTextFontPtr(font, fontsize, pos, imgui.GetColorU32Vec4(imgui.ImVec4(r / 255, g / 255, b / 255, alpha)), u8(Char))          
            pos.x = pos.x + imgui.CalcTextSize(u8(Char)).x + (Char == ' ' and 2 or 0)
        end
    end

    imgui.PopFont()

end

function imgui.Notify(text, displayTime, width)
    --if ini.settings.notify then
        
    --else
        sampAddChatMessage(text, 0x88aa62)
   -- end
end


-------------------------------- [ system info] --------------------------------
ffi.cdef[[
    typedef unsigned long DWORD_PTR;
    typedef unsigned short WORD;
    typedef void *LPVOID;

    typedef struct _SYSTEM_INFO {
        union {
            DWORD  dwOemId;
            struct {
                WORD wProcessorArchitecture;
                WORD wReserved;
            };
        };
        DWORD     dwPageSize;
        LPVOID    lpMinimumApplicationAddress;
        LPVOID    lpMaximumApplicationAddress;
        DWORD_PTR dwActiveProcessorMask;
        DWORD     dwNumberOfProcessors;
        DWORD     dwProcessorType;
        DWORD     dwAllocationGranularity;
        WORD      wProcessorLevel;
        WORD      wProcessorRevision;
    } SYSTEM_INFO;

    void GetSystemInfo(SYSTEM_INFO *lpSystemInfo);
    typedef unsigned long DWORD_PTR;

    typedef struct _MEMORYSTATUSEX {
        DWORD dwLength;
        DWORD dwMemoryLoad;
        unsigned long long ullTotalPhys;
        unsigned long long ullAvailPhys;
        unsigned long long ullTotalPageFile;
        unsigned long long ullAvailPageFile;
        unsigned long long ullTotalVirtual;
        unsigned long long ullAvailVirtual;
        unsigned long long ullAvailExtendedVirtual;
    } MEMORYSTATUSEX;

    int GlobalMemoryStatusEx(MEMORYSTATUSEX* lpBuffer);

    typedef wchar_t WCHAR;

    typedef struct {
        DWORD cb;
        WCHAR DeviceName[32];
        WCHAR DeviceString[128];
        DWORD StateFlags;
        WCHAR DeviceID[128];
        WCHAR DeviceKey[128];
    } DISPLAY_DEVICEW;

    bool EnumDisplayDevicesW(const WCHAR*, DWORD, DISPLAY_DEVICEW*, DWORD);
]]

local mySystem_Info = {
    processor_Name = "",
}

-- Определяем название CPU
local function getProcessorName()
    local function getProcessorName_code(n)
        local qwords = ffi.typeof("uint64_t[?]")
        local dwords = ffi.typeof("uint32_t *")
        local cpuid_EAX_EDX = ffi.cast("__cdecl uint64_t (*)(uint32_t)", "\x53\x0F\xA2\x5B\xC3")
        local cpuid_EBX_ECX = ffi.cast("__cdecl uint64_t (*)(uint32_t)", "\x53\x0F\xA2\x91\x92\x93\x5B\xC3")
      
        local arr = ffi.cast(dwords, qwords(2, cpuid_EAX_EDX(n), cpuid_EBX_ECX(n)))
        return ffi.string(arr, 4), ffi.string(arr + 2, 4), ffi.string(arr + 3, 4), ffi.string(arr + 1, 4)
    end

    local s1 = ""
    for n = 0x80000002, 0x80000004 do
        local eax, ebx, ecx, edx = getProcessorName_code(n)
        s1 = s1..eax..ebx..ecx..edx
    end
    s1 = s1:gsub("^%s+", ""):gsub("%z+$", "")
    return s1
end

-- Определяем кол-во ядер CPU
local function getProcessorCores()
    local sysInfo = ffi.new("SYSTEM_INFO")
    ffi.C.GetSystemInfo(sysInfo)
    return tonumber(sysInfo.dwNumberOfProcessors)
end

-- Определяем кол-во ОЗУ
local function getSystemMemory()
    local memStatus = ffi.new("MEMORYSTATUSEX")
    memStatus.dwLength = ffi.sizeof("MEMORYSTATUSEX")
    ffi.C.GlobalMemoryStatusEx(memStatus)
    return tonumber(memStatus.ullTotalPhys)
end

-- Определяем доступную ОЗУ
local function getFreeMemory()
    local memStatus = ffi.new("MEMORYSTATUSEX")
    memStatus.dwLength = ffi.sizeof("MEMORYSTATUSEX")
    ffi.C.GlobalMemoryStatusEx(memStatus)
    return tonumber(memStatus.ullAvailPhys)
end

-- Преобразование wchar_t в строку Lua
local function wcharToString(wstr)
    local str = {}
    local i = 0
    while wstr[i] ~= 0 do
        str[i+1] = string.char(wstr[i])
        i = i + 1
    end
    return table.concat(str)
end

-- Получаем название графического адаптера
local function getGraphicsCardName()
    local user32 = ffi.load("user32")

    local iDevNum = 0
    local dd = ffi.new("DISPLAY_DEVICEW")
    dd.cb = ffi.sizeof(dd)
    dd.DeviceName = ffi.new("WCHAR[32]")
    dd.DeviceString = ffi.new("WCHAR[128]")
    dd.DeviceID = ffi.new("WCHAR[128]")
    dd.DeviceKey = ffi.new("WCHAR[128]")

    while user32.EnumDisplayDevicesW(nil, iDevNum, dd, 0) ~= 0 do
        if bit.band(dd.StateFlags, 0x00000001) ~= 0 then
            return wcharToString(dd.DeviceString)
        end
        iDevNum = iDevNum + 1
    end

    return nil
end

local ProcessorName, ProcessorCores, GraphicsCardName = getProcessorName(), getProcessorCores(), getGraphicsCardName()

-- Получаем информацию о системе
function getSystemInfo()
    mySystem_Info.processor_Name = ProcessorName
    mySystem_Info.processor_Cores = ProcessorCores
    mySystem_Info.total_Memory = getSystemMemory() / (1024 * 1024 * 1024)
    mySystem_Info.free_Memory = getFreeMemory() / (1024 * 1024 * 1024)
    mySystem_Info.graphics_Card = GraphicsCardName
    return mySystem_Info
end

----------------------------------------------------------------------------------------


local newFrame = imgui.OnFrame(
    function() return UI.main[0] end,
    function(self)
        self.HideCursor = not UI.main[0]
        if isKeyDown(32) and self.HideCursor == false then
            self.HideCursor = true
        elseif not isKeyDown(32) and self.HideCursor == true and UI.main[0] then
            self.HideCursor = false
        end
        imgui.SetNextWindowPos(imgui.ImVec2(sizeX / 2, sizeY / 2), imgui.Cond.FirstUseEver, imgui.ImVec2(0.5, 0.5))
        imgui.SetNextWindowSize(imgui.ImVec2(940, 610), imgui.Cond.FirstUseEver)
        imgui.PushStyleVarVec2(imgui.StyleVar.WindowPadding, imgui.ImVec2(0, 0))
        imgui.Begin("##GameTweaker", UI.main, imgui.WindowFlags.NoCollapse + imgui.WindowFlags.NoTitleBar + imgui.WindowFlags.NoResize + imgui.WindowFlags.NoBackground)
       
        imgui.PushStyleColor(imgui.Col.ChildBg, imgui.ImVec4(0.0, 0.0, 0.0, 0.0))
        local eColor = imgui.GetStyle().Colors[imgui.Col.PlotLinesHovered]
        --imgui.Image(fone, imgui.ImVec2(imgui.GetWindowSize().x, imgui.GetWindowSize().y), nil, nil, imgui.ImVec4(ini.ColorTop.r, ini.ColorTop.g, ini.ColorTop.b, ini.ColorTop.a))
        imgui.SetCursorPos(imgui.ImVec2(175, 0))
        imgui.SetCursorPos(imgui.ImVec2(0, 0))
        local draw_list = imgui.GetWindowDrawList()
        local p = imgui.GetCursorScreenPos()
        local eColor = imgui.GetStyle().Colors[imgui.Col.WindowBg]
        local col_box = imgui.GetColorU32Vec4(imgui.ImVec4(ini.ColorTop.r, ini.ColorTop.g, ini.ColorTop.b, ini.ColorTop.a))
        
        local p = imgui.GetCursorScreenPos()
        
        imgui.GetWindowDrawList():AddRectFilledMultiColor(imgui.ImVec2(p.x, p.y), imgui.ImVec2(p.x + imgui.GetWindowWidth(), p.y + imgui.GetWindowHeight()), imgui.GetColorU32Vec4(imgui.ImVec4(ini.ColorTop.r, ini.ColorTop.g, ini.ColorTop.b, ini.ColorTop.a)), imgui.GetColorU32Vec4(imgui.ImVec4(ini.ColorTop.r, ini.ColorTop.g, ini.ColorTop.b, ini.ColorTop.a)), imgui.GetColorU32Vec4(imgui.ImVec4(ini.WindowBG.r, ini.WindowBG.g, ini.WindowBG.b, eColor.w)), imgui.GetColorU32Vec4(imgui.ImVec4(ini.WindowBG.r, ini.WindowBG.g, ini.WindowBG.b, eColor.w)))
        imgui.GetWindowDrawList():AddRectFilledMultiColor(imgui.ImVec2(p.x, p.y), imgui.ImVec2(p.x+190, p.y + 1400), imgui.GetColorU32Vec4(imgui.ImVec4(ini.ColorNavi.r, ini.ColorNavi.g, ini.ColorNavi.b, ini.ColorNavi.a)), imgui.GetColorU32Vec4(imgui.ImVec4(ini.ColorNavi.r, ini.ColorNavi.g, ini.ColorNavi.b, ini.ColorNavi.a)), imgui.GetColorU32Vec4(imgui.ImVec4(ini.ColorNavi.r, ini.ColorNavi.g, ini.ColorNavi.b, ini.ColorNavi.a)), imgui.GetColorU32Vec4(imgui.ImVec4(ini.ColorNavi.r, ini.ColorNavi.g, ini.ColorNavi.b, ini.ColorNavi.a)))

                imgui.BeginChild("##LeftMenu", imgui.ImVec2(190, 430), false)
                
                    imgui.SetCursorPos(imgui.ImVec2(0, 10))
                    imgui.PushFont(fonts[22])
                    imgui.PushFont(logofont)
    
                    imgui.PushStyleColor(imgui.Col.Text, imgui.ImVec4(ini.logocolor.r, ini.logocolor.g, ini.logocolor.b, ini.logocolor.a))


                    imgui.Image(imagesLogo[ini.settings.currentLogo], imgui.ImVec2(190, 55), nil,nil, imgui.ImVec4(ini.logocolor.r, ini.logocolor.g, ini.logocolor.b, ini.logocolor.a))
                    if imgui.IsItemHovered() and imgui.IsMouseClicked(1,true) then   
                        imgui.SetCursorPos(imgui.ImVec2(8, 20))
                        imgui.OpenPopup("popup")
                    end
                    
                    if imgui.BeginPopup('popup') then
                        imgui.PushFont(fonts[15])
                        imgui.Text(u8"Выберите логотип")
                        imgui.PopFont()
                        for i =1, #imagesLogo do
                            if imgui.ImageButton(imagesLogo[i], imgui.ImVec2(201/1.2, 60/1.2)) then
                                ini.settings.currentLogo = i
                                save()
                                imgui.CloseCurrentPopup()
                            end
                        end
                        imgui.EndPopup()
                    end


                    --imgui.SameLine()
                    --imgui.SetCursorPosY(imgui.GetCursorPosY() + 10)
                    --imgui.Text("GAMETWEAKER")
                    imgui.PopStyleColor(1)
                    imgui.PopFont()
                    imgui.PopFont()

                    imgui.SetCursorPos(imgui.ImVec2(0, 70))
                    imgui.PushFont(fonts[22])
                    imgui.PushFont(iconFont)
                    imgui.CustomMenu(navigations.home, navigations.activeTab.home, imgui.ImVec2(180, 37))
                    imgui.PopFont()
                    imgui.PopFont()
                   
                imgui.EndChild()
                imgui.SetCursorPos(imgui.ImVec2(20, imgui.GetWindowSize().y - 30))
                imgui.Text(u8"Author:")
                imgui.SameLine()
                imgui.Link("https://vk.com/gorskinscripts", "Gorskin")
                
                
                imgui.PopStyleColor(1)
                imgui.SameLine()
                imgui.PushStyleVarVec2(imgui.StyleVar.WindowPadding, imgui.ImVec2(10, 10))
                
                imgui.PushStyleVarFloat(imgui.StyleVar.ChildRounding, 0)
                
                imgui.SetCursorPos(imgui.ImVec2(170, 0))
                    imgui.PushStyleVarFloat(imgui.StyleVar.ChildBorderSize, 0)
                    imgui.BeginChild("##MainMenu", imgui.ImVec2(imgui.GetWindowSize().x - 10, imgui.GetWindowSize().y), true)
                
                    if CloseButton(u8"", new.bool(true), imgui.ImVec2(imgui.GetWindowSize().x - 190, 10)) then
                        UI.main[0] = false
                    end
                    imgui.Hint(u8"ESC - закрыть меню", 0.1)
                    imgui.SetCursorPos(imgui.ImVec2(27, 35))
                    imgui.PopStyleVar()
                    imgui.PushStyleColor(imgui.Col.Border, imgui.ImVec4(0.0, 0.0, 0.0, 0.0))
                    imgui.PushStyleColor(imgui.Col.ChildBg, imgui.ImVec4(0.0, 0.0, 0.0, 0.0))
                    imgui.BeginChild("##MainMenuVnutri", imgui.ImVec2(imgui.GetWindowSize().x - 175, imgui.GetWindowSize().y - 50), true)
                    
                    imgui.PopStyleColor(2)
                    imgui.PushFont(fonts[18])
                    if navigations.activeTab.home[0] == 1 then
                        imgui.SetCursorPos(imgui.ImVec2(imgui.GetWindowSize().x / 90, imgui.GetCursorPosY() + 8))
                        imgui.PushFont(fonts[50])
                        imgui.TextColored(imgui.ImVec4(ini.BeginColor.r, ini.BeginColor.g, ini.BeginColor.b, ini.BeginColor.a), u8"HOME")
                        imgui.PopFont()
                        imgui.PushStyleColor(imgui.Col.Border, ini.borderchild.draw and imgui.GetStyle().Colors[imgui.Col.PlotHistogram] or imgui.ImVec4(0,0,0,0)) -- сюда
                        --imgui.SetCursorPos(imgui.ImVec2(imgui.GetCursorPosX() - 1, imgui.GetCursorPosY() - 8))
                        imgui.BeginChild("##rightmenugg", imgui.ImVec2(imgui.GetWindowSize().x - 45, imgui.GetWindowSize().y - 90), true)
                        imgui.PopStyleColor(1)


                            imgui.MainBox("infoofscr", imgui.ImVec2(670,310), 0)
                                local col1 = imgui.ImVec4(ini.BeginColor.r, ini.BeginColor.g, ini.BeginColor.b, ini.BeginColor.a)
                                local col2 = imgui.ImVec4(ini.ColorText.r, ini.ColorText.g, ini.ColorText.b, ini.ColorText.a)
                                imgui.PushFont(fonts[28])
                                imgui.PushStyleColor(imgui.Col.Text, col1)
                                imgui.Text(u8"Информация о скрипте")
                                imgui.PopStyleColor()
                                imgui.PopFont()
                                imgui.Spacing()
                                imgui.PushStyleColor(imgui.Col.Text, col2)
                                imgui.PushFont(fonts[17])
                                imgui.Text(u8"GAMETWEAKER - Настрой игру под себя")
                                imgui.NewLine()
                                imgui.Text(u8"С GAMETWEAKER вы сможете сделать вашу игру именно такой,\nкакой хотите её видеть.\nОт исправления багов и патчей функций до полного контроля над погодой,\nвременем и интерфейсом.")
                                imgui.Text(u8"Оптимизируйте графику и настройте даже то, что ранее было недоступно.")
                                imgui.Text(u8"GAMETWEAKER - максимальная персонализация и улучшение производительности\nв одном скрипте.")
                                imgui.NewLine()
    
                                imgui.Text(u8"Версия:") imgui.SameLine()
                                imgui.TextColored(imgui.ImVec4(imgui.GetStyle().Colors[imgui.Col.CheckMark]), script_version)
                                imgui.PushItemWidth(335)
                                imgui.Text(u8"Открыть меню:")
                                imgui.SameLine()
                                if openMenuKeys:ShowHotKey() then
                                    local hotkeyTable = openMenuKeys:GetHotKey()
                                    local hotkeyString = "[" .. table.concat(hotkeyTable, ", ") .. "]"
                                    ini.settings.openmenukeys = hotkeyString
                                    save()
                                    imgui.Notify(script_name.."{FFFFFF} Теперь меню открывается на: {dc4747}"..table.concat(rkeys.getKeysName(openMenuKeys:GetHotKey()), " + "), 3000)
                                    --sampAddChatMessage(script_name.."{FFFFFF} Теперь меню открывается на: {dc4747}"..table.concat(rkeys.getKeysName(openMenuKeys:GetHotKey()), " + "), 3000)
                                end
                                imgui.PopItemWidth()

                                imgui.PopFont()
                                imgui.PopStyleColor()
                             imgui.EndChild()
                            
                            imgui.SetCursorPos(imgui.ImVec2(10,340))
                            imgui.MainBox("informationsystem", imgui.ImVec2(670,120), 0)
                                local col1 = imgui.ImVec4(ini.BeginColor.r, ini.BeginColor.g, ini.BeginColor.b, ini.BeginColor.a)
                                local col2 = imgui.ImVec4(ini.ColorText.r, ini.ColorText.g, ini.ColorText.b, ini.ColorText.a)
                                imgui.PushFont(fonts[22])
                                imgui.PushStyleColor(imgui.Col.Text, col1)
                                local info = getSystemInfo()

                                imgui.Text(u8"Информация о системе")
                                imgui.PopStyleColor()
                                imgui.PopFont()
                                imgui.Spacing()
                                imgui.PushStyleColor(imgui.Col.Text, col2)
                                    imgui.Text(u8"CPU: "..info.processor_Name)
                                    imgui.SameLine()
                                    imgui.Text(u8"\tКол-во ядер: "..info.processor_Cores)
                                    imgui.Text(u8"ОЗУ: "..string.format("%.2f GB", info.total_Memory))
                                    imgui.SameLine()
                                    imgui.Text(u8"\tДоступно: "..string.format("%.2f GB", info.free_Memory))
                                    imgui.SameLine()
                                    imgui.Text(u8"\tЗанято игрой: "..("%d"):format(tonumber(get_memory()))..u8" МБ")
                                    imgui.SameLine()
                                    imgui.SetCursorPosY(imgui.GetCursorPos().y - 3)
                                    if imgui.Button(u8"Освободить", imgui.ImVec2(100, 24)) then
                                        gotofunc("CleanMemory")
                                    end
                                    if info.graphics_Card then
                                       imgui.Text(u8"GPU: "..info.graphics_Card)
                                    end
                                    
                                imgui.PopStyleColor()
                            imgui.EndChild()

           
                            
                            
                            
                            
                        imgui.EndChild()
                    elseif navigations.activeTab.home[0] == 2 then
                        imgui.SetCursorPos(imgui.ImVec2(imgui.GetWindowSize().x / 90, imgui.GetCursorPosY() + 8))
                        imgui.PushFont(fonts[50])
                        imgui.TextColored(imgui.ImVec4(ini.BeginColor.r, ini.BeginColor.g, ini.BeginColor.b, ini.BeginColor.a), u8"FIXES & PATCHES")
                        imgui.PopFont()
                        --imgui.SetCursorPos(imgui.ImVec2(imgui.GetCursorPosX() - 1, imgui.GetCursorPosY() - 8))
                        imgui.PushStyleColor(imgui.Col.Border, ini.borderchild.draw and imgui.GetStyle().Colors[imgui.Col.PlotHistogram] or imgui.ImVec4(0,0,0,0)) -- сюда
                       
                        imgui.PushStyleColor(imgui.Col.Border, ini.borderchild.draw and imgui.GetStyle().Colors[imgui.Col.PlotHistogram] or imgui.ImVec4(0,0,0,0)) -- сюда

                        for i, title in ipairs(navigations.fixesandpatches) do
                            if HeaderButton(navigations.current_fixesandpatches == i, title) then
                                navigations.current_fixesandpatches = i
                            end
                            if i ~= #navigations.fixesandpatches then
                                imgui.SameLine(nil, 30)
                            end
                        end
                        imgui.SetCursorPos(imgui.ImVec2(imgui.GetCursorPosX(), imgui.GetCursorPosY() + 5))
                        imgui.BeginChild("##rightmenuddd", imgui.ImVec2(imgui.GetWindowSize().x - 30, imgui.GetWindowSize().y - 110), true)
        
                            if navigations.current_fixesandpatches == 1 then
                                for k, v in orderedPairs(imguiCheckboxesFixes) do
                                    if imgui.Checkbox(k, v.var) then
                                        if u8:decode(k) ~= "Исправление долгой загрузки карты в меню ESC" then
                                            ini.settings[v.cfg] = v.var[0]
                                            save()
                                        else
                                            preset["MenuPause"]["fixloadmap"] = v.var[0]
                                            saveJson("preset")
                                        end
                                        if v.fnc ~= "_" then
                                            gotofunc(v.fnc)
                                        end
                                    end
                                end
                            elseif navigations.current_fixesandpatches == 2 then
                                for k, v in orderedPairs(imguiCheckboxesPatches) do
                                    if imgui.Checkbox(k, v.var) then
                                        ini.settings[v.cfg] = v.var[0]
                                        save()
                                        
                            
                                        if v.fnc ~= "_" then
                                            gotofunc(v.fnc)
                                        end
                                    end
                                end
                                --imgui.MainBox("blockkeys", imgui.ImVec2(imgui.GetWindowSize().x,220), 0)
                                        local col1 = imgui.ImVec4(ini.BeginColor.r, ini.BeginColor.g, ini.BeginColor.b, ini.BeginColor.a)
                                        local col2 = imgui.ImVec4(ini.ColorText.r, ini.ColorText.g, ini.ColorText.b, ini.ColorText.a)
                                        imgui.PushFont(fonts[22])
                                        imgui.PushStyleColor(imgui.Col.Text, col1)
                                        imgui.NewLine()
                                        imgui.Text(u8"Блокировка клавиш")
                                        
                                        imgui.PopStyleColor()
                                        imgui.PopFont()
                                        imgui.Spacing()
                                        imgui.PushStyleColor(imgui.Col.Text, col2)
                                            if imgui.Checkbox(u8"Блокировать клавишу F1", checkboxes.nop_samp_keys_F1) then
                                                ini.nop_samp_keys.key_F1 = checkboxes.nop_samp_keys_F1[0]
                                                save()
                                                gotofunc("BlockSampKeys")
                                            end
                                            if imgui.Checkbox(u8"Блокировать клавишу F4", checkboxes.nop_samp_keys_F4) then
                                                ini.nop_samp_keys.key_F4 = checkboxes.nop_samp_keys_F4[0]
                                                save()
                                                gotofunc("BlockSampKeys")
                                            end
                                            if imgui.Checkbox(u8"Блокировать клавишу F7", checkboxes.nop_samp_keys_F7) then
                                                ini.nop_samp_keys.key_F7 = checkboxes.nop_samp_keys_F7[0]
                                                save()
                                                gotofunc("BlockSampKeys")
                                            end
                                            if imgui.Checkbox(u8"Блокировать клавишу T", checkboxes.nop_samp_keys_T) then
                                                ini.nop_samp_keys.key_T = checkboxes.nop_samp_keys_T[0]
                                                save()
                                                gotofunc("BlockSampKeys")
                                            end
                                            if imgui.Checkbox(u8"Блокировать оконный режим (ALT+ENTER)", checkboxes.nop_samp_keys_ALTENTER) then
                                                ini.nop_samp_keys.key_ALTENTER = checkboxes.nop_samp_keys_ALTENTER[0]
                                                save()
                                            end
                                            if imgui.Checkbox(u8"Блокировать клавиши PgUp и PgDn", checkboxes.nop_samp_keys_PgUp_PgDn) then
                                                ini.nop_samp_keys.key_PgUp_PgDn = checkboxes.nop_samp_keys_PgUp_PgDn[0]
                                                save()
                                                gotofunc("BlockSampKeys")
                                            end
                                        imgui.PopStyleColor()


                                        --imgui.SetCursorPos(imgui.ImVec2(10,10))
                                        imgui.MainBox("sensitivity", imgui.ImVec2(670,380), 0)
                                        local col1 = imgui.ImVec4(ini.BeginColor.r, ini.BeginColor.g, ini.BeginColor.b, ini.BeginColor.a)
                                            local col2 = imgui.ImVec4(ini.ColorText.r, ini.ColorText.g, ini.ColorText.b, ini.ColorText.a)
                                            imgui.PushFont(fonts[22])
                                            imgui.PushStyleColor(imgui.Col.Text, col1)
                                            imgui.Text(u8"Ai - Sens")
                                            imgui.PopStyleColor()
                                            imgui.PopFont()
                                            imgui.Spacing()
                                            imgui.PushStyleColor(imgui.Col.Text, col2)
                                                
                                                if imgui.Checkbox(u8"Активировать Ai-Sens", checkboxes.aisens) then
                                                    ini.settings.aisens = checkboxes.aisens[0]
                                                    save()
                                                end
                                                if ini.settings.aisens then

                                                    imgui.NewLine()
                                                    imgui.Text(u8"Описание:")
                                                    imgui.BulletText(u8"Устанавливает чувствительность мыши в зависимости от ситуации.")
                                                    imgui.NewLine()
                                                    imgui.Text(u8"Примечание:")
                                                    imgui.BulletText(u8"После отключения функции установите чувствительность мыши в меню паузы.")
                                                    imgui.BulletText(u8"Чтобы игра обновила значение.")
                                                    imgui.NewLine()
                                                    imgui.BulletText(u8"Чтобы указать точное значение зажмите «ALT» и двигайте слайдер.")
                                                    imgui.NewLine()
                                                    if imgui.CustomSlider(u8"##camera", sliders.camera, 0.005, 1.000, u8"", 400) then
                                                        ini.settings.camera = ("%.3f"):format(sliders.camera[0]) save()
                                                    end
                                                    imgui.SameLine()
                                                    imgui.PushItemWidth(60)
                                                    if imgui.InputFloat(u8"При вращении камерой", sliders.camera, 0.000, 1.000, "%.3f") then
                                                        -- Проверка минимального значения
                                                        if sliders.camera[0] < 0.005 then
                                                            sliders.camera[0] = 0.005
                                                        end
                                                        -- Проверка максимального значения
                                                        if sliders.camera[0] > 1.000 then
                                                            sliders.camera[0] = 1.000
                                                        end
                                                        ini.settings.camera = ("%.3f"):format(sliders.camera[0]) save()
                                                    end
                                                    imgui.PopItemWidth()

                                                    if imgui.CustomSlider(u8"##aiming", sliders.aiming, 0.005, 1.000, u8"", 400) then
                                                        ini.settings.aiming = ("%.3f"):format(sliders.aiming[0]) save()
                                                    end
                                                    imgui.SameLine()
                                                    imgui.PushItemWidth(60)
                                                    if imgui.InputFloat(u8"При прицеливании", sliders.aiming, 0.000, 1.000, "%.3f") then
                                                        -- Проверка минимального значения
                                                        if sliders.aiming[0] < 0.005 then
                                                            sliders.aiming[0] = 0.000
                                                        end
                                                        -- Проверка максимального значения
                                                        if sliders.aiming[0] > 1.000 then
                                                            sliders.aiming[0] = 1.000
                                                        end
                                                        ini.settings.aiming = ("%.3f"):format(sliders.aiming[0]) save()
                                                    end
                                                    imgui.PopItemWidth()

                                                    if imgui.CustomSlider(u8"##aimingsniper", sliders.aimingSniper, 0.005, 1.000, u8"", 400) then
                                                        ini.settings.aimingSniper = ("%.3f"):format(sliders.aimingSniper[0]) save()
                                                    end
                                                    imgui.SameLine()
                                                    imgui.PushItemWidth(60)
                                                    if imgui.InputFloat(u8"В режиме снайпера", sliders.aimingSniper, 0.000, 1.000, "%.3f") then
                                                        -- Проверка минимального значения
                                                        if sliders.aimingSniper[0] < 0.005 then
                                                            sliders.aimingSniper[0] = 0.005
                                                        end
                                                        -- Проверка максимального значения
                                                        if sliders.aimingSniper[0] > 1.000 then
                                                            sliders.aimingSniper[0] = 1.000
                                                        end
                                                        ini.settings.aimingSniper = ("%.3f"):format(sliders.aimingSniper[0]) save()
                                                    end
                                                    imgui.PopItemWidth()
                                                end
                                            imgui.PopStyleColor()
                                        imgui.EndChild()

                                   --imgui.EndChild()

                               
                            end
                        imgui.EndChild()
  
                        
                        
                        
                    elseif navigations.activeTab.home[0] == 3 then
                        imgui.SetCursorPos(imgui.ImVec2(imgui.GetWindowSize().x / 90, imgui.GetCursorPosY() + 8))
                        imgui.PushFont(fonts[50])
                        imgui.TextColored(imgui.ImVec4(ini.BeginColor.r, ini.BeginColor.g, ini.BeginColor.b, ini.BeginColor.a), u8"GRAPHICS")
                        imgui.PopFont()
                        --imgui.SetCursorPos(imgui.ImVec2(imgui.GetCursorPosX() - 1, imgui.GetCursorPosY() - 18))
                        imgui.PushStyleColor(imgui.Col.Border, ini.borderchild.draw and imgui.GetStyle().Colors[imgui.Col.PlotHistogram] or imgui.ImVec4(0,0,0,0)) -- сюда
                        imgui.PushStyleColor(imgui.Col.Border, ini.borderchild.draw and imgui.GetStyle().Colors[imgui.Col.PlotHistogram] or imgui.ImVec4(0,0,0,0)) -- сюда
                        
                        for i, title in ipairs(navigations.graphics) do
                            if HeaderButton(navigations.current_graphics  == i, title) then
                                navigations.current_graphics  = i
                            end
                            if i ~= #navigations.graphics  then
                                imgui.SameLine(nil, 20)
                            end
                        end
                        imgui.SetCursorPos(imgui.ImVec2(imgui.GetCursorPosX(), imgui.GetCursorPosY() + 5))
                        imgui.BeginChild("##rightmenudd", imgui.ImVec2(imgui.GetWindowSize().x - 30,imgui.GetWindowSize().y - 120), true)
                        imgui.PopStyleColor(2)
                            if navigations.current_graphics == 1 then
                                imgui.PushFont(iconFont) -- применение иконочного шрифта
                                imgui.PushItemWidth(350)

             
                                    --imgui.MainBox("Погода и время", imgui.ImVec2(imgui.GetWindowSize().x,imgui.GetWindowSize().y- 30), 0)
                                            local col1 = imgui.ImVec4(ini.BeginColor.r, ini.BeginColor.g, ini.BeginColor.b, ini.BeginColor.a)
                                            local col2 = imgui.ImVec4(ini.ColorText.r, ini.ColorText.g, ini.ColorText.b, ini.ColorText.a)
    
                                            imgui.PushStyleColor(imgui.Col.Text, col2)
                                                imgui.PushFont(iconFont)
                                                imgui.Text(fa.ICON_FA_CLOUD_RAIN..u8" Погода:")
                                    
                                                imgui.SameLine()
                                                imgui.SetCursorPosX(120)
                                        
                                                if imgui.CustomSlider(u8'##Weather', sliders.weather, 0, 45, '', 200) then
                                                    ini.settings.weather = sliders.weather[0]
                                                    save()
                                                    gotofunc("SetWeather")

                                                end
                                                imgui.SameLine()
                                                imgui.PushItemWidth(25)
                                                if imgui.InputInt(u8"##Weather_input", sliders.weather, 0, 45) then
                                                    -- Проверка минимального значения
                                                    if sliders.weather[0] < 0 then
                                                        sliders.weather[0] = 0
                                                    end
                                                    -- Проверка максимального значения
                                                    if sliders.weather[0] > 45 then
                                                        sliders.weather[0] = 45
                                                    end

                                                    ini.settings.weather = sliders.weather[0]
                                                    save()
                                                    gotofunc("SetWeather")
                                                end
                                                imgui.PopItemWidth()
                                                imgui.Text(fa.ICON_FA_CLOCK..u8" Часы:")
                                                imgui.SameLine()
                                                imgui.SetCursorPosX(120)
                                                if imgui.CustomSlider(u8"##hours", sliders.hours, 0, 23, '', 200) then
                                                    ini.settings.hours = sliders.hours[0]
                                                    save()
                                                    gotofunc("SetTime")
                                                end
                                                imgui.SameLine()
                                                imgui.PushItemWidth(25)
                                                if imgui.InputInt(u8"##Hours_input", sliders.hours, 0, 24) then
                                                    -- Проверка минимального значения
                                                    if sliders.hours[0] < 0 then
                                                        sliders.hours[0] = 0
                                                    end
                                                    -- Проверка максимального значения
                                                    if sliders.hours[0] > 24 then
                                                        sliders.hours[0] = 24
                                                    end
                                                    ini.settings.hours = sliders.hours[0]
                                                    save()
                                                    gotofunc("SetTime")
                                                end
                                                imgui.PopItemWidth()
                                                imgui.Text(fa.ICON_FA_HOURGLASS_HALF..u8" Минуты:")
                                                imgui.SameLine()
                                                imgui.SetCursorPosX(120)
                                                if imgui.CustomSlider(u8"##min", sliders.min, 0, 59, '', 200) then
                                                    ini.settings.min = sliders.min[0]
                                                    save()
                                                    gotofunc("SetTime")
                                                end

                                                imgui.SameLine()
                                                imgui.PushItemWidth(25)
                                                if imgui.InputInt(u8"##Mins_input", sliders.min, 0, 59) then
                                                    -- Проверка минимального значения
                                                    if sliders.min[0] < 0 then
                                                        sliders.min[0] = 0
                                                    end
                                                    -- Проверка максимального значения
                                                    if sliders.min[0] > 59 then
                                                        sliders.min[0] = 59
                                                    end
                                                    ini.settings.min = sliders.min[0]
                                                    save()
                                                    gotofunc("SetTime")
                                                end
                                                imgui.PopItemWidth()

                                                imgui.SetCursorPos(imgui.ImVec2(imgui.GetCursorPosX(), imgui.GetCursorPosY() + 10))
                                                imgui.PushFont(fonts[25])
                                                imgui.PushStyleColor(imgui.Col.Text, col1)
                                                imgui.Text(u8"Параметры погоды и времени")
                                                imgui.PopStyleColor()
                                                imgui.PopFont()
                                                --imgui.NewLine()
                                                if imgui.Checkbox(u8"Блокировать изменение погоды сервером", checkboxes.blockweather) then
                                                    ini.settings.blockweather = checkboxes.blockweather[0]
                                                    save()
                                                    gotofunc("BlockWeather")
                                                    gotofunc("SetWeather")
                                                end
                                                if imgui.Checkbox(u8"Блокировать изменение времени сервером", checkboxes.blocktime) then
                                                    ini.settings.blocktime = checkboxes.blocktime[0]
                                                    save()
                                                    gotofunc("BlockTime")
                                                    gotofunc("SetTime")
                                                end
                                                if imgui.Checkbox(u8"Синхронизация игрового времени с ПК", checkboxes.sync_time) then
                                                    ini.settings.sync_time = checkboxes.sync_time[0]
                                                    save()
                                                end
                                                
                                            
                                            
                                                

                                                if ini.settings.blockweather then
                                                    imgui.NewLine()
                                                    imgui.PushFont(fonts[25])
                                                    imgui.PushStyleColor(imgui.Col.Text, col1)
                                                    imgui.Text(u8"Цикл погоды и времени")
                                                    imgui.PopStyleColor()
                                                    imgui.PopFont()
                                                    --imgui.NewLine()
                                                
                                                    if imgui.Checkbox(u8"Цикл времени", checkboxes.gtatime) then
                                                        ini.settings.gtatime = checkboxes.gtatime[0]
                                                        save()
                                                        gotofunc("GTATime")
                                                    end
                                                    imgui.SameLine()
                                                    imgui.SetCursorPosX(imgui.GetCursorPos().x+10)
                                                    imgui.PushItemWidth(100)
                                                    if imgui.InputInt(u8'ms_Time', sliders.miliseconds, 1, 1000) then
                                                        -- Проверка минимального значения
                                                        if sliders.miliseconds[0] < 1 then
                                                            sliders.miliseconds[0] = 1
                                                        end
                                                        -- Проверка максимального значения
                                                        if sliders.miliseconds[0] > 1000 then
                                                            sliders.miliseconds[0] = 1000
                                                        end
                                                        ini.settings.miliseconds = sliders.miliseconds[0]
                                                        save()
                                                        gotofunc("GTATime")
                                                    end
                                                    imgui.Hint(u8"Устанавливает кол-во милисекунд в минуте игрового времени.\n1000 = 1 секунда.", 0.1)
                                                    imgui.PopItemWidth()

                                                    if imgui.Checkbox(u8"Цикл погод (работает только вместе с циклом времени)", checkboxes.gtaweather) then
                                                        ini.settings.gtaweather = checkboxes.gtaweather[0]
                                                        save()
                                                        gotofunc("GTAWeather")
                                                    end

                                                    --imgui.NewLine()
                                                    imgui.BeginGroup()
                                                        if imgui.Checkbox(u8"Игнорировать дождливую погоду", checkboxes.noRain) then
                                                            ini.settings.noRain = checkboxes.noRain[0]
                                                            save()
                                                            gotofunc("GTAWeather")
                                                        end
                                                        if imgui.Checkbox(u8"Игнорировать туманную погоду", checkboxes.noFog) then
                                                            ini.settings.noFog = checkboxes.noFog[0]
                                                            save()
                                                            gotofunc("GTAWeather")
                                                        end
                                                        if imgui.Checkbox(u8"Игнорировать песчаную бурю", checkboxes.noSandstorm) then
                                                            ini.settings.noSandstorm = checkboxes.noSandstorm[0]
                                                            save()
                                                            gotofunc("GTAWeather")
                                                        end
                                                    imgui.EndGroup()
                                                end
                                                imgui.PopFont()
                                            imgui.PopStyleColor()
                                        --imgui.EndChild()

                            imgui.EndChild()
                                
                            elseif navigations.current_graphics == 2 then
                                    if imgui.Checkbox(u8"Возможность менять прорисовку", checkboxes.givemedist) then
                                        ini.settings.givemedist = not ini.settings.givemedist
                                        save()
                                        gotofunc("GivemeDist")
                                    end
                                    if ini.settings.givemedist then
                                        imgui.PushItemWidth(500)
                                            if imgui.CustomSlider(u8"##Drawdist", sliders.drawdist, 35.01, 2000.00, u8"", 300) then
                                                ini.settings.drawdist = ("%.2f"):format(sliders.drawdist[0])
                                                save()
                                                memory_setfloat(12044272, ini.settings.drawdist, true)
                                            end
                                            imgui.SameLine()
                                            imgui.SetCursorPosX(imgui.GetCursorPosX()+5)
                                            imgui.Text(u8"Основная:")
                                            imgui.SameLine()
                                            imgui.SetCursorPosY(imgui.GetCursorPosY()-2)
                                            
                                            imgui.PushItemWidth(80)
                                            if imgui.InputFloat(u8"##dd_input", sliders.drawdist, 0.0, 2000.00) then
                                                -- Проверка минимального значения
                                                if sliders.drawdist[0] < 35.0 then
                                                    sliders.drawdist[0] = 35.0
                                                end
                                                -- Проверка максимального значения
                                                if sliders.drawdist[0] > 2000.0 then
                                                    sliders.drawdist[0] = 2000.0
                                                end
                                                ini.settings.drawdist = ("%.2f"):format(sliders.drawdist[0])
                                                save()
                                                memory_setfloat(12044272, ini.settings.drawdist, true)
                                            end
                                            imgui.PopItemWidth()
                                            imgui.SetCursorPosY(imgui.GetCursorPosY()+10)
                                            if imgui.CustomSlider(u8"##drawdistair", sliders.drawdistair, 35.01, 2000.00, u8"", 300) then
                                                ini.settings.drawdistair = ("%.2f"):format(sliders.drawdistair[0])
                                                save()
                                                if isCharInAnyPlane(PLAYER_PED) or isCharInAnyHeli(PLAYER_PED) then
                                                    if memory_getfloat(12044272, true) ~= ini.settings.drawdistair then
                                                        memory_setfloat(12044272, ini.settings.drawdistair, true)
                                                    end
                                                end
                                            end

                                            imgui.SameLine()
                                            imgui.SetCursorPosX(imgui.GetCursorPosX()+5)
                                            imgui.Text(u8"Воздушный транспорт:")
                                            imgui.SameLine()
                                            imgui.SetCursorPosY(imgui.GetCursorPosY()-2)
                                            imgui.PushItemWidth(80)
                                            if imgui.InputFloat(u8"##dd_inputair", sliders.drawdistair, 0.0, 2000.00) then
                                                -- Проверка минимального значения
                                                if sliders.drawdistair[0] < 35.0 then
                                                    sliders.drawdistair[0] = 35.0
                                                end
                                                -- Проверка максимального значения
                                                if sliders.drawdistair[0] > 2000.0 then
                                                    sliders.drawdistair[0] = 2000.0
                                                end
                                                ini.settings.drawdistair = ("%.2f"):format(sliders.drawdistair[0])
                                                save()
                                                if isCharInAnyPlane(PLAYER_PED) or isCharInAnyHeli(PLAYER_PED) then
                                                    if memory_getfloat(12044272, true) ~= ini.settings.drawdistair then
                                                        memory_setfloat(12044272, ini.settings.drawdistair, true)
                                                    end
                                                end
                                            end
                                            imgui.PopItemWidth()
                                            imgui.SetCursorPosY(imgui.GetCursorPosY()+10)
                                            if imgui.CustomSlider(u8"##drawdistpara", sliders.drawdistpara, 35.01, 2000.00, u8"", 300) then
                                                ini.settings.drawdistpara = ("%.2f"):format(sliders.drawdistpara[0])
                                                save()
                                                if getCurrentCharWeapon(PLAYER_PED) == 46 then
                                                    if memory_getfloat(12044272, true) ~= ini.settings.drawdistpara then
                                                        memory_setfloat(12044272, ini.settings.drawdistpara, true)
                                                    end
                                                end
                                            end

                                            imgui.SameLine()
                                            imgui.SetCursorPosX(imgui.GetCursorPosX()+5)
                                            imgui.Text(u8"C парашютом:")
                                            imgui.SameLine()
                                            imgui.SetCursorPosY(imgui.GetCursorPosY()-2)
                                            imgui.PushItemWidth(80)
                                            if imgui.InputFloat(u8"##dd_inputpara", sliders.drawdistpara, 0.0, 2000.00) then
                                                -- Проверка минимального значения
                                                if sliders.drawdistpara[0] < 35.0 then
                                                    sliders.drawdistpara[0] = 35.0
                                                end
                                                -- Проверка максимального значения
                                                if sliders.drawdistpara[0] > 2000.0 then
                                                    sliders.drawdistpara[0] = 2000.0
                                                end
                                                ini.settings.drawdistpara = ("%.2f"):format(sliders.drawdistpara[0])
                                                save()
                                                if getCurrentCharWeapon(PLAYER_PED) == 46 then
                                                    if memory_getfloat(12044272, true) ~= ini.settings.drawdistpara then
                                                        memory_setfloat(12044272, ini.settings.drawdistpara, true)
                                                    end
                                                end
                                            end
                                            imgui.PopItemWidth()
                                            imgui.SetCursorPosY(imgui.GetCursorPosY()+10)
                                            if imgui.CustomSlider(u8"##fog", sliders.fog, -1000.01, 2000.00, u8"", 300) then
                                                ini.settings.fog = ("%.2f"):format(sliders.fog[0])
                                                save()
                                                memory_setfloat(13210352, ini.settings.fog, true)
                                            end

                                            imgui.SameLine()
                                            imgui.SetCursorPosX(imgui.GetCursorPosX()+5)
                                            imgui.Text(u8"Туман:")
                                            imgui.SameLine()
                                            imgui.SetCursorPosY(imgui.GetCursorPosY()-2)
                                            imgui.PushItemWidth(80)
                                            if imgui.InputFloat(u8"##foginput", sliders.fog, -1000.00, 2000.00) then
                                                -- Проверка минимального значения
                                                if sliders.fog[0] < -1000.0 then
                                                    sliders.fog[0] = -1000.0
                                                end
                                                -- Проверка максимального значения
                                                if sliders.fog[0] > 2000.0 then
                                                    sliders.fog[0] = 2000.0
                                                end
                                                ini.settings.fog = ("%.2f"):format(sliders.fog[0])
                                                save()
                                                memory_setfloat(13210352, ini.settings.fog, true)
                                            end
                                            imgui.PopItemWidth()

                                            
                                        imgui.PopItemWidth()
                                    end
                                imgui.SetCursorPosY(imgui.GetCursorPosY()+10)
                                if imgui.CustomSlider(u8"##lod", sliders.lod, 0.01, 2000.00,  u8"", 300) then
                                    ini.settings.lod = ("%.2f"):format(sliders.lod[0])
                                    save()
                                    gotofunc("LodDist")
                                end

                                imgui.SameLine()
                                imgui.SetCursorPosX(imgui.GetCursorPosX()+5)
                                imgui.Text(u8"Лоды:")
                                imgui.SameLine()
                                imgui.SetCursorPosY(imgui.GetCursorPosY()-2)
                                imgui.PushItemWidth(80)
                                if imgui.InputFloat(u8"##lodinput", sliders.lod, 0.00, 2000.00) then
                                    -- Проверка минимального значения
                                    if sliders.lod[0] < 0.00 then
                                        sliders.lod[0] = 0.00
                                    end
                                    -- Проверка максимального значения
                                    if sliders.lod[0] > 2000.00 then
                                        sliders.lod[0] = 2000.00
                                    end
                                    ini.settings.lod = ("%.2f"):format(sliders.lod[0])
                                    save()
                                    gotofunc("LodDist")
                                end
                                imgui.PopItemWidth()


                                imgui.SameLine()

                                if imgui.Button(u8"Сбросить##loddist", imgui.ImVec2(100, 24)) then
                                    ini.settings.lod = 300.0
                                    save()
                                    sliders.lod[0] = ini.settings.lod
                                    gotofunc("LodDist")
                                end
           
                                imgui.PushItemWidth(500)
                                imgui.SetCursorPosY(imgui.GetCursorPosY()+10)
                                if imgui.CustomSlider(u8"##vehloddist", sliders.vehloddist, 0.01, 200.00, u8"", 300) then
                                    ini.settings.vehloddist = ("%.2f"):format(sliders.vehloddist[0])
                                    save()
                                    gotofunc("SetDistLodVeh")
                                end

                                imgui.SameLine()
                                imgui.SetCursorPosX(imgui.GetCursorPosX()+5)
                                imgui.Text(u8"Лоды транспорта:")
                                imgui.SameLine()
                                imgui.SetCursorPosY(imgui.GetCursorPosY()-2)
                                imgui.PushItemWidth(80)
                                if imgui.InputFloat(u8"##lodvehinput", sliders.vehloddist, 0.00, 200.00) then
                                    -- Проверка минимального значения
                                    if sliders.vehloddist[0] < 0.00 then
                                        sliders.vehloddist[0] = 0.00
                                    end
                                    -- Проверка максимального значения
                                    if sliders.vehloddist[0] > 200.00 then
                                        sliders.vehloddist[0] = 200.00
                                    end
                                    ini.settings.vehloddist = ("%.2f"):format(sliders.vehloddist[0])
                                    save()
                                    gotofunc("SetDistLodVeh")
                                end
                                imgui.PopItemWidth()

                                imgui.SetCursorPosY(imgui.GetCursorPosY()+10)
                                
                                if imgui.CustomSlider(u8"##DrawdistPlayers", sliders.playersDist, 10.01, 120.00, u8"", 300) then
                                    ini.settings.playersDist = ("%.2f"):format(sliders.playersDist[0])
                                    save()
                                    gotofunc("SetPlayersDist")
                                end

                                imgui.SameLine()
                                imgui.SetCursorPosX(imgui.GetCursorPosX()+5)
                                imgui.Text(u8"Модели игроков:")
                                imgui.SameLine()
                                
                                imgui.SetCursorPosY(imgui.GetCursorPosY()-2)
                                imgui.PushItemWidth(60)
                                if imgui.InputFloat(u8"##DrawdistPlayersinput", sliders.playersDist, 0.00, 120.00) then
                                    -- Проверка минимального значения
                                    if sliders.playersDist[0] < 0.00 then
                                        sliders.playersDist[0] = 0.00
                                    end
                                    -- Проверка максимального значения
                                    if sliders.playersDist[0] > 120.00 then
                                        sliders.playersDist[0] = 120.00
                                    end
                                    ini.settings.playersDist = ("%.2f"):format(sliders.playersDist[0])
                                    save()
                                    gotofunc("SetPlayersDist")
                                end
                                imgui.PopItemWidth()

                                imgui.SetCursorPosY(imgui.GetCursorPosY()+10)

                                if imgui.CustomSlider(u8"##DrawdistWeapon", sliders.drawweapondist, 0.25, 1.00, u8"", 300) then
                                    ini.settings.drawweapondist = ("%.2f"):format(sliders.drawweapondist[0])
                                    save()
                                    gotofunc("SetWeaponDist")
                                end

                                imgui.SameLine()
                                imgui.SetCursorPosX(imgui.GetCursorPosX()+5)
                                imgui.Text(u8"Оружие игроков:")
                                imgui.SameLine()
                                imgui.SetCursorPosY(imgui.GetCursorPosY()-2)
                                imgui.PushItemWidth(60)
                                if imgui.InputFloat(u8"##DrawdistWeaponinput", sliders.drawweapondist, 0.0, 1.00) then
                                    -- Проверка минимального значения
                                    if sliders.drawweapondist[0] < 0.0 then
                                        sliders.drawweapondist[0] = 0.0
                                    end
                                    -- Проверка максимального значения
                                    if sliders.drawweapondist[0] > 1.0 then
                                        sliders.drawweapondist[0] = 1.0
                                    end
                                    ini.settings.drawweapondist = ("%.2f"):format(sliders.drawweapondist[0])
                                    save()
                                    gotofunc("SetWeaponDist")
                                end
                                imgui.PopItemWidth()
                                
                                imgui.SetCursorPosY(imgui.GetCursorPosY()+10)
                                --imgui.SetCursorPosY(imgui.GetCursorPosY()+10)
                                if imgui.Checkbox(u8"Возможность менять прорисовку никнеймов", checkboxes.givemedistnames) then
                                    ini.settings.givemedistnames = checkboxes.givemedistnames[0]
                                    save()
                                    gotofunc("SetDistNickNames")
                                end
                                

                                if ini.settings.givemedistnames and readMemory(0xFFFC90, 4, true) ~= 697076735 then
                                    if tonumber(sliders.nickdistance[0]) > tonumber(memory_getfloat(0xFFFC90, true)) then sliders.nickdistance[0] = memory_getfloat(0xFFFC90, true) end
                                    if imgui.CustomSlider(u8"##ntgs", sliders.nickdistance, 0.01, memory_getfloat(0xFFFC90, true), u8"", 300) then
                                        ini.settings.nickdistance = ("%.2f"):format(sliders.nickdistance[0])
                                        save()
                                        gotofunc("SetDistNickNames")
                                    end

                                    imgui.SameLine()
                                    imgui.SetCursorPosX(imgui.GetCursorPosX()+5)
                                    imgui.Text(u8"Никнеймы:")
                                    imgui.SameLine()
                                    imgui.SetCursorPosY(imgui.GetCursorPosY()-2)
                                    imgui.PushItemWidth(60)
                                    if imgui.InputFloat(u8"##ntgsinput", sliders.nickdistance, 0.00, memory_getfloat(0xFFFC90, true)) then
                                         -- Проверка минимального значения
                                        if sliders.nickdistance[0] < 0.00 then
                                            sliders.nickdistance[0] = 0.00
                                        end
                                        -- Проверка максимального значения
                                        if sliders.nickdistance[0] > tonumber(memory_getfloat(0xFFFC90, true)) then
                                            sliders.nickdistance[0] = tonumber(memory_getfloat(0xFFFC90, true))
                                        end
                                        ini.settings.nickdistance = ("%.2f"):format(sliders.nickdistance[0])
                                        save()
                                        gotofunc("SetDistNickNames")
                                    end
                                    imgui.PopItemWidth()
                                    
                                end
                                imgui.PopItemWidth()

                                imgui.NewLine()

                                --imgui.MainBox("Дистанция объектов", imgui.ImVec2(imgui.GetWindowSize().x, 500), 0)
                                        local col1 = imgui.ImVec4(ini.BeginColor.r, ini.BeginColor.g, ini.BeginColor.b, ini.BeginColor.a)
                                        local col2 = imgui.ImVec4(ini.ColorText.r, ini.ColorText.g, ini.ColorText.b, ini.ColorText.a)
                                        imgui.PushFont(fonts[35])
                                        imgui.PushStyleColor(imgui.Col.Text, col1)
                                        imgui.Text(u8"Дистанция объектов")
                                        imgui.PopStyleColor()
                                        imgui.PopFont()
                                        imgui.Spacing()
                                        imgui.PushStyleColor(imgui.Col.Text, col2)
                                        if imgui.Checkbox(u8"Возможность менять дальность видимости объектов", checkboxes.givemedistobj) then
                                            ini.settings.givemedistobj = checkboxes.givemedistobj[0]
                                            save()
                                            gotofunc("SetDistObjects")
                                        end
                                        if ini.settings.givemedistobj then
                                            imgui.PushItemWidth(480)
                                            if imgui.CustomSlider(u8"##dfonars", sliders.distobjects_stolb_fonars, -10.00, 90.00, u8"Фонари: %d M", 250) then
                                                ini.settings.distobjects_stolb_fonars = ("%.1f"):format(sliders.distobjects_stolb_fonars[0])
                                                save()
                                                gotofunc("SetDistObjects")
                                            end
                                            --imgui.SetCursorPosY(imgui.GetCursorPosY()+10)
                                            if imgui.CustomSlider(u8"##dmusor", sliders.distobjects_musor, -10.00, 40.00, u8"Мусор: %d M", 250) then
                                                ini.settings.distobjects_musor = ("%.1f"):format(sliders.distobjects_musor[0])
                                                save()
                                                gotofunc("SetDistObjects")
                                            end
                                            imgui.PopItemWidth()
     
                                            imgui.NewLine()
                                            imgui.Text(u8'Укажите id объекта (int), название (string), дистанция (int)')
                                            imgui.Text(u8'Пример использования: 1280 скамейка 50')
                                            imgui.InputTextMultiline("##multilineText", buffers.multilineText, sizeof(buffers.multilineText), imgui.ImVec2(400, 230))
                                            if imgui.Button(u8"Сохранить", imgui.ImVec2(100,24)) and buffers.multilineText[0] ~= " " and buffers.multilineText[0] ~= "" and buffers.multilineText[0] ~= nil then
                                                if doesFileExist("moonloader\\GameTweaker\\Objects_Dist.txt") then
                                                    local path = getGameDirectory().."//moonloader//GameTweaker//Objects_Dist.txt"
                                                    os.remove(path)
                                                    file = io.open("moonloader\\GameTweaker\\Objects_Dist.txt", "a+") -- открываем файл
                                                    file:write(string.format(""..u8:decode ( ffi.string(buffers.multilineText) ).."\n") )
                
                                                    file:close()
                                                    objdists = {}
                                                    getobjdists()
                                                    gotofunc("SetDistObjects")
                                                end
                                            end
                                            
                                        end
                                        imgui.PopStyleColor()
                                    --imgui.EndChild()

                                

                            elseif navigations.current_graphics == 3 then
                                if imgui.Checkbox(u8"Включить возможность менять тени", checkboxes.shadowedit) then
                                    ini.settings.shadowedit = checkboxes.shadowedit[0]
                                    save()
                                    gotofunc("ShadowEdit")
                                end
                                if imgui.Checkbox(u8"Выключить тень под персонажем", checkboxes.pedshadows) then
                                    ini.settings.pedshadows = checkboxes.pedshadows[0]
                                    save()
                                    gotofunc("NoShadows")
                                end
                                if imgui.Checkbox(u8"Выключить тень под транспортом", checkboxes.vehshadows) then
                                    ini.settings.vehshadows = checkboxes.vehshadows[0]
                                    save()
                                    gotofunc("NoShadows")
                                end
                                if imgui.Checkbox(u8"Выключить тень под столбами", checkboxes.poleshadows) then
                                    ini.settings.poleshadows = checkboxes.poleshadows[0]
                                    save()
                                    gotofunc("NoShadows")
                                end
                                if imgui.Checkbox(u8"Выключить наилучшие тени", checkboxes.bestshadows) then
                                    ini.settings.bestshadows = checkboxes.bestshadows[0]
                                    save()
                                    gotofunc("NoShadows")
                                end
                                
            
                                if ini.settings.shadowedit then
                                    imgui.PushItemWidth(525)
                                        if imgui.CustomSlider(u8"##shadowcp", sliders.shadowcp, 0, 255, u8"Основные тени: %d %%", 250) then
                                            ini.settings.shadowcp = sliders.shadowcp[0]
                                            save()
                                            memory.setint32(0xB7C4E8, ini.settings.shadowcp, true)
                                        end

                                        if imgui.CustomSlider(u8"##shadowlight", sliders.shadowlight, 0, 255, u8"Тени столбов: %d %%", 250) then
                                            ini.settings.shadowlight = sliders.shadowlight[0]
                                            save()
                                            memory.setint32(0xB7C4EC, ini.settings.shadowlight, true)
                                        end

                                    imgui.PopItemWidth()
                                end
                            elseif navigations.current_graphics == 4 then
                                imgui.Text(u8"Примечание: Некоторые эффекты не убираются сразу.\nЧтобы они пропали необходимо обновить зону стрима.")
                                    --imgui.MainBox("Эффекты транспорта", imgui.ImVec2(imgui.GetWindowSize().x,530), 0)
                                        local col1 = imgui.ImVec4(ini.BeginColor.r, ini.BeginColor.g, ini.BeginColor.b, ini.BeginColor.a)
                                        local col2 = imgui.ImVec4(ini.ColorText.r, ini.ColorText.g, ini.ColorText.b, ini.ColorText.a)
                                        imgui.PushFont(fonts[35])
                                        imgui.PushStyleColor(imgui.Col.Text, col1)
                                        imgui.Text(u8"Эффекты транспорта")
                                        imgui.PopStyleColor()
                                        imgui.PopFont()
                                        imgui.Spacing()
                                        imgui.PushStyleColor(imgui.Col.Text, col2)
                                            for k, v in orderedPairs(imguiCheckboxesVehicleEffectsManager) do
                                                if imgui.Checkbox(k, v.var) then
                                                    ini.effects_manager[v.cfg] = v.var[0]
                                                    ini.settings[v.cfg] = v.var[0]
                                                    save()
                                                    gotofunc(v.fnc)
                                                end
                                            end
            
                                            if imgui.Checkbox(u8"Размытие при движении", checkboxes.MotionBlur) then
                                                ini.effects_manager.MotionBlur = checkboxes.MotionBlur[0]
                                                save()
                                                gotofunc("EffectsManager")
                                            end
                                            if ini.effects_manager.MotionBlur then
                                                --imgui.PushItemWidth(180)
                                                if imgui.CustomSlider(u8"##Интенсивность размытия при движении", sliders.MotionBlurIntensity, 1, 100, u8"Интенсивность: %d", 230) then
                                                    ini.effects_manager.MotionBlurIntensity = sliders.MotionBlurIntensity[0]
                                                    save()
                                                    gotofunc("EffectsManager")
                                                end
                                                --imgui.PopItemWidth()
                                            end
                                        imgui.PopStyleColor()
                                    --imgui.EndChild()

          

                                    --imgui.MainBox("Эффекты оружия", imgui.ImVec2(imgui.GetWindowSize().x,220), 0)
                                        imgui.NewLine()
                                        local col1 = imgui.ImVec4(ini.BeginColor.r, ini.BeginColor.g, ini.BeginColor.b, ini.BeginColor.a)
                                        local col2 = imgui.ImVec4(ini.ColorText.r, ini.ColorText.g, ini.ColorText.b, ini.ColorText.a)
                                        imgui.PushFont(fonts[35])
                                        imgui.PushStyleColor(imgui.Col.Text, col1)
                                        imgui.Text(u8"Эффекты оружия")
                                        imgui.PopStyleColor()
                                        imgui.PopFont()
                                        imgui.Spacing()
                                        imgui.PushStyleColor(imgui.Col.Text, col2)
                                            for k, v in orderedPairs(imguiCheckboxesWeaponEffectsManager) do
                                                if imgui.Checkbox(k, v.var) then
                                                    ini.effects_manager[v.cfg] = v.var[0]
                                                    ini.settings[v.cfg] = v.var[0]
                                                    save()
                                                    gotofunc(v.fnc)
                                                end
                                            end
                                        imgui.PopStyleColor()
                                    --imgui.EndChild()

                                    --imgui.MainBox("Эффекты неба", imgui.ImVec2(imgui.GetWindowSize().x,170), 0)
                                        imgui.NewLine()
                                        local col1 = imgui.ImVec4(ini.BeginColor.r, ini.BeginColor.g, ini.BeginColor.b, ini.BeginColor.a)
                                        local col2 = imgui.ImVec4(ini.ColorText.r, ini.ColorText.g, ini.ColorText.b, ini.ColorText.a)
                                        imgui.PushFont(fonts[35])
                                        imgui.PushStyleColor(imgui.Col.Text, col1)
                                        imgui.Text(u8"Эффекты неба")
                                        imgui.PopStyleColor()
                                        imgui.PopFont()
                                        imgui.Spacing()
                                        imgui.PushStyleColor(imgui.Col.Text, col2)
                                            for k, v in orderedPairs(imguiCheckboxesEffectsManagerSky) do
                                                if imgui.Checkbox(k, v.var) then
                                                    ini.effects_manager[v.cfg] = v.var[0]
                                                    ini.settings[v.cfg] = v.var[0]
                                                    save()
                                                    gotofunc(v.fnc)
                                                end
                                            end
                                        imgui.PopStyleColor()
                                   -- imgui.EndChild()

                                   -- imgui.MainBox("Прочие эффекты", imgui.ImVec2(imgui.GetWindowSize().x,380), 0)
                                        imgui.NewLine()
                                        local col1 = imgui.ImVec4(ini.BeginColor.r, ini.BeginColor.g, ini.BeginColor.b, ini.BeginColor.a)
                                        local col2 = imgui.ImVec4(ini.ColorText.r, ini.ColorText.g, ini.ColorText.b, ini.ColorText.a)
                                        imgui.PushFont(fonts[35])
                                        imgui.PushStyleColor(imgui.Col.Text, col1)
                                        imgui.Text(u8"Прочие эффекты")
                                        imgui.PopStyleColor()
                                        imgui.PopFont()
                                        imgui.Spacing()
                                        imgui.PushStyleColor(imgui.Col.Text, col2)
                                            for k, v in orderedPairs(imguiCheckboxesEffectsManagerOther) do
                                                if imgui.Checkbox(k, v.var) then
                                                    ini.effects_manager[v.cfg] = v.var[0]
                                                    ini.settings[v.cfg] = v.var[0]
                                                    save()
                                                    gotofunc(v.fnc)
                                                end
                                            end
                                        imgui.PopStyleColor()
                                    --imgui.EndChild()

                            elseif navigations.current_graphics == 5 then
                                imgui.Text(u8"Добро пожаловать в редактор таймцикла.")
                                imgui.Text(u8"Данная функция позволяет создать собственный таймцикл.")
                                imgui.NewLine()
                                imgui.Text(u8"Таймцикл сохраняется в папку: \n"..getWorkingDirectory().."\\GameTweaker\\timecyc")
                                imgui.Text(u8"После создания таймцикла файл из папки \n"..getWorkingDirectory().."\\GameTweaker\\timecyc\n"..u8"Поместите в папку modloader или в папку data")
                                imgui.NewLine()
                                if imgui.Button(u8'Открыть редактор таймцикла', imgui.ImVec2(240, 24)) then
                                    UI.main[0] = false
                                    UI.tcyc[0] = true
                                end
                                if imgui.Checkbox(u8"Настройка таймцикла для выключенной пост-обработки", checkboxes.fixtimecyc) then
                           
                                    ini.fixtimecyc.active = checkboxes.fixtimecyc[0]
                                    save()
                                    gotofunc("FixTimecyc")
                                end
                                if ini.fixtimecyc.active then
                                    imgui.PushItemWidth(470)
                                    if imgui.ColorEdit3(u8"##World Ambient", icolors.wamb, imgui.ColorEditFlags.NoInputs) then
                                        ini.fixtimecyc.worldambientR, ini.fixtimecyc.worldambientG, ini.fixtimecyc.worldambientB = ("%.3f"):format(icolors.wamb[0]), ("%.3f"):format(icolors.wamb[1]), ("%.3f"):format(icolors.wamb[2])
                                        save()
                                        gotofunc("FixTimecyc")
                                    end
                                    imgui.SameLine()
                                    imgui.Text(u8"World Ambient")
                                    if imgui.CustomSlider(u8"##AllAmbient", sliders.allambient, 0.001, 1.000, u8"Яркость окружения: %.3f %%", 250) then
                                        ini.fixtimecyc.allambient = ("%.3f"):format(sliders.allambient[0])
                                        save()
                                        gotofunc("FixTimecyc")
                                    end
                                    if imgui.CustomSlider(u8"##ObjAmbient", sliders.objambient, 0.001, 1.000, u8"Яркость объектов: %.3f %%", 250) then
                                        ini.fixtimecyc.objambient = ("%.3f"):format(sliders.objambient[0])
                                        save()
                                        gotofunc("FixTimecyc")
                                    end
                                    imgui.PopItemWidth()
                                end
                            elseif navigations.current_graphics == 6 then
                                if imgui.Checkbox(u8'Включить возможность менять яркость', checkboxes.givemebrightness) then
                                    ini.settings.givemebrightness = checkboxes.givemebrightness[0]
                                    save()
                                end
                                
                                if ini.settings.givemebrightness then                                        
                                    imgui.Text(u8" Яркость:") imgui.SameLine() imgui.SetCursorPosX(120)
                                    if imgui.CustomSlider(u8"##brightness", sliders.brightness, 0, 500, '', 200) then
                                        ini.settings.brightness = sliders.brightness[0]
                                        save()
                                        gotofunc("SetBrightness")
                                    end
                                    imgui.SameLine()
                                    imgui.PushItemWidth(35)
                                    if imgui.InputInt(u8"##brightness_input", sliders.brightness, 0, 500) then
                                        -- Проверка минимального значения
                                        if sliders.brightness[0] < 0 then
                                            sliders.brightness[0] = 0
                                        end
                                        -- Проверка максимального значения
                                        if sliders.brightness[0] > 500 then
                                            sliders.brightness[0] = 500
                                        end
                                        ini.settings.brightness = sliders.brightness[0]
                                        save()
                                        gotofunc("SetBrightness")
                                    end
                                    imgui.PopItemWidth()

                                end

                                if imgui.Checkbox(u8"Включить редактор соотношения сторон экрана", checkboxes.aspectratio_status) then
                                    ini.settings.aspectratio_status = checkboxes.aspectratio_status[0]
                                    save()
                                    gotofunc("ScreenOptions")
                                end
                                if ini.settings.aspectratio_status then

                                

                                    imgui.PushItemWidth(400)
                                    if imgui.CustomSlider(u8'##Соотношение сторон', sliders.aspectratio, 0.500, 2.000, u8"Соотношение сторон: %.3f", 200) then
                                        ini.settings.aspectratio = ("%.3f"):format(sliders.aspectratio[0])
                                        save()
                                        gotofunc("ScreenOptions")
                                    end
                                    imgui.PopItemWidth()
                                    imgui.SameLine()
                                    imgui.SetCursorPosX(imgui.GetCursorPos().x+220)
                                    if imgui.Button(u8'Сбросить', imgui.ImVec2(90, 24)) then
                                        ini.settings.aspectratio = 1.25
                                        save()
                                        sliders.aspectratio[0] =  ini.settings.aspectratio
                                        gotofunc("ScreenOptions")
                                    end
                                end

                                if imgui.Checkbox(u8"Повышенная камера в транспорте", checkboxes.vehCameraTweak) then
                                    ini.settings.vehCameraTweak = checkboxes.vehCameraTweak[0]
                                    save()
                                end
                                imgui.Hint(u8"Делает камеру чуть выше при езде на транспорте.\n\nФункция не выключается сразу, нужно чтобы транспорт обновился после отключения данного параметра.", 0.3)
                            end
                        imgui.EndChild()
                        
                        elseif navigations.activeTab.home[0] == 4 then
                            imgui.SetCursorPos(imgui.ImVec2(imgui.GetWindowSize().x / 90, imgui.GetCursorPosY() + 8))
                            imgui.PushFont(fonts[50])
                            imgui.TextColored(imgui.ImVec4(ini.BeginColor.r, ini.BeginColor.g, ini.BeginColor.b, ini.BeginColor.a), u8"OPTIMIZATION")
                            imgui.PopFont()
                            --imgui.SetCursorPos(imgui.ImVec2(imgui.GetCursorPosX() - 1, imgui.GetCursorPosY() + 3))
                            imgui.PushStyleColor(imgui.Col.Border, ini.borderchild.draw and imgui.GetStyle().Colors[imgui.Col.PlotHistogram] or imgui.ImVec4(0,0,0,0)) -- сюда
                            imgui.PushStyleColor(imgui.Col.Border, ini.borderchild.draw and imgui.GetStyle().Colors[imgui.Col.PlotHistogram] or imgui.ImVec4(0,0,0,0)) -- сюда
       
                            for i, title in ipairs(navigations.optimization) do
                                if HeaderButton(navigations.current_optimization  == i, title) then
                                    navigations.current_optimization = i
                                end
                                if i ~= #navigations.optimization  then
                                    imgui.SameLine(nil, 20)
                                end
                            end
                            imgui.SetCursorPos(imgui.ImVec2(imgui.GetCursorPosX(), imgui.GetCursorPosY() + 5))
                            imgui.BeginChild("##rightmenuddd", imgui.ImVec2(imgui.GetWindowSize().x - 30, imgui.GetWindowSize().y - 110), true)
                            imgui.PopStyleColor(2)
                                if navigations.current_optimization == 1 then
                                    if imgui.Checkbox(u8"Показывать сообщение об очистке памяти", checkboxes.cleaninfo) then
                                        ini.cleaner.cleaninfo = checkboxes.cleaninfo[0]
                                        save()
                                    end
                                    if imgui.Checkbox(u8"Включить авто-очистку памяти", checkboxes.autoclean) then
                                        ini.cleaner.autoclean = checkboxes.autoclean[0]
                                        save()
                                    end
                                    if ini.cleaner.autoclean then
                                        imgui.PushItemWidth(480)
                                        if imgui.CustomSlider(u8"##memlimit", sliders.limitmem, 80, 2000, u8"Лимит авто-очистки: %d МБ", 250) then
                                            ini.cleaner.limit = sliders.limitmem[0]
                                            save()
                                        end
                                        imgui.PopItemWidth()
                                    end
                                    if imgui.Button(u8"Очистить память", imgui.ImVec2(150, 25)) then
                                        gotofunc("CleanMemory")
                                    end
                                elseif navigations.current_optimization == 2 then
                                    if imgui.Checkbox(u8"Включить кастомные неймтеги", checkboxes.custom_nametags) then
                                        ini.custom_nametags.status = checkboxes.custom_nametags[0]
                                        save()
                                        if ini.custom_nametags.status then
                                            nameTags.setState(0)
                                        else
                                            nameTags.setState(1)
                                        end
                                    end
                                    if ini.custom_nametags.status then
                                        imgui.Text(u8"Название шрифта:")
                                        imgui.SameLine()
                                        imgui.PushItemWidth(100)
                                        imgui.InputText(u8"##cntfn", buffers.cnt_fontname, sizeof(buffers.cnt_fontname))
                                        imgui.PopItemWidth()
                                        imgui.SameLine() imgui.SetCursorPosX(280) if imgui.Button(u8"Сохранить##cnt", imgui.ImVec2(90, 24)) then ini.custom_nametags.fontName = str(buffers.cnt_fontname) save() cntfont() end
                                        imgui.PushItemWidth(235)
                                        if imgui.CustomSlider(u8"Размер шрифта##cntfontsize", sliders.custom_nametags_fontSize, 5, 30, u8"Размер шрифта: %d", 200) then
                                            ini.custom_nametags.fontSize = sliders.custom_nametags_fontSize[0]
                                            save()
                                            cntfont()
                                        end
                                        if imgui.CustomSlider(u8"Флаг шрифта##cntfontflag", sliders.custom_nametags_fontFlag, 0, 15, u8"Флаг шрифта: %d", 200) then
                                            ini.custom_nametags.fontFlag = sliders.custom_nametags_fontFlag[0]
                                            save()
                                            cntfont()
                                        end
                                        imgui.PopItemWidth()
                                    end
                                elseif navigations.current_optimization == 3 then
                                    if imgui.Checkbox(u8"Включить ограничитель кадров", checkboxes.framelimiter) then
                                        ini.settings.framelimiter = checkboxes.framelimiter[0]
                                        save()
                                    end
                                    if ini.settings.framelimiter then
                                        imgui.Text(u8"Информация:")
                                        imgui.BulletText(u8"Параметр выше 299 скрипт будет понимать как БЕЗ ОГРАНИЧЕНИЯ.")
                                        imgui.PushItemWidth(480)
                                        imgui.SetCursorPosY(imgui.GetCursorPosY()+10)
                                        if imgui.CustomSlider(u8"##Пешком", sliders.pedfps, 5, 300, u8"Пешком: %d FPS", 350) then
                                            ini.smart_fps.pedfps = sliders.pedfps[0] save()
                                        end
                                        imgui.SetCursorPosY(imgui.GetCursorPosY()+10)
                                        if imgui.CustomSlider(u8"##В машине", sliders.vehfps, 5, 300, u8"В машине: %d FPS", 350) then
                                            ini.smart_fps.vehfps = sliders.vehfps[0] save()
                                        end
                                        imgui.SetCursorPosY(imgui.GetCursorPosY()+10)
                                        if imgui.CustomSlider(u8"##В лодке", sliders.boatfps, 5, 300, u8"В лодке: %d FPS", 350) then
                                            ini.smart_fps.boatfps = sliders.boatfps[0] save()
                                        end
                                        imgui.SetCursorPosY(imgui.GetCursorPosY()+10)
                                        if imgui.CustomSlider(u8"##В мотоциклах", sliders.motofps, 5, 300, u8"В мотоциклах: %d FPS", 350) then
                                            ini.smart_fps.motofps = sliders.motofps[0] save()
                                        end
                                        imgui.SetCursorPosY(imgui.GetCursorPosY()+10)
                                        if imgui.CustomSlider(u8"##В велосипедах", sliders.bikefps, 5, 300, u8"В велосипедах: %d FPS", 350) then
                                            ini.smart_fps.bikefps = sliders.bikefps[0] save()
                                        end
                                        imgui.SetCursorPosY(imgui.GetCursorPosY()+10)
                                        if imgui.CustomSlider(u8"##Во время плавания", sliders.swimfps, 5, 300, u8"Во время плавания: %d FPS", 350) then
                                            ini.smart_fps.swimfps = sliders.swimfps[0] save()
                                        end
                                        imgui.SetCursorPosY(imgui.GetCursorPosY()+10)
                                        if imgui.CustomSlider(u8"##В вертолетах", sliders.helifps, 5, 300, u8"В вертолетах: %d FPS", 350) then
                                            ini.smart_fps.helifps = sliders.helifps[0] save()
                                        end
                                        imgui.SetCursorPosY(imgui.GetCursorPosY()+10)
                                        if imgui.CustomSlider(u8"##В самолетах", sliders.planefps, 5, 300, u8"В самолетах: %d FPS", 350) then
                                            ini.smart_fps.planefps = sliders.planefps[0] save()
                                        end
                                        imgui.SetCursorPosY(imgui.GetCursorPosY()+10)
                                        if imgui.CustomSlider(u8"##sniper", sliders.snipergunfps, 5, 300, u8"Со снайперкой: %d FPS", 350) then
                                            ini.smart_fps.snipergunfps = sliders.snipergunfps[0] save()
                                        end
                                        imgui.SetCursorPosY(imgui.GetCursorPosY()+10)
                                        if imgui.CustomSlider(u8"##spray", sliders.spraygunfps, 5, 300, u8"С балончиком краски: %d FPS", 350) then
                                            ini.smart_fps.spraygunfps = sliders.spraygunfps[0] save()
                                        end
                                        imgui.PopItemWidth()
                                    end

                                elseif navigations.current_optimization == 4 then
                                   
                                    for k, v in orderedPairs(imguiCheckboxesBoostFPS) do
                                        if imgui.Checkbox(k, v.var) then
                                            ini.settings[v.cfg] = v.var[0]
                                            save()
                                            gotofunc(v.fnc)
                                        end
                                    end

                                end
                            imgui.EndChild()

                elseif navigations.activeTab.home[0] == 5 then
                    imgui.SetCursorPos(imgui.ImVec2(imgui.GetWindowSize().x / 90, imgui.GetCursorPosY() + 8))
                    imgui.PushFont(fonts[50])
                    imgui.TextColored(imgui.ImVec4(ini.BeginColor.r, ini.BeginColor.g, ini.BeginColor.b, ini.BeginColor.a), u8"SOUNDS")
                    imgui.PopFont()
                    imgui.PushStyleColor(imgui.Col.Border, ini.borderchild.draw and imgui.GetStyle().Colors[imgui.Col.PlotHistogram] or imgui.ImVec4(0,0,0,0)) -- сюда
                    --imgui.SetCursorPos(imgui.ImVec2(imgui.GetCursorPosX(), imgui.GetCursorPosY() + 3))
                    for i, title in ipairs(navigations.sounds) do
                        if HeaderButton(navigations.current_sounds == i, title) then
                            navigations.current_sounds = i
                        end
                        if i ~= #navigations.sounds then
                            imgui.SameLine(nil, 30)
                        end
                    end
                    imgui.SetCursorPos(imgui.ImVec2(imgui.GetCursorPosX(), imgui.GetCursorPosY() + 5))
                    imgui.BeginChild("##rightmenugg", imgui.ImVec2(imgui.GetWindowSize().x - 30, imgui.GetWindowSize().y - 110), true)
                    imgui.PopStyleColor(1)
                    
                    if navigations.current_sounds == 1 then
                            imgui.SetCursorPos(imgui.ImVec2(10, 10))
                            if imgui.Checkbox(u8"Включить Ultimate Genrl", checkboxes.ugenrl_enable) then
                                ini.ugenrl_main.enable = checkboxes.ugenrl_enable[0]
                                if ini.ugenrl_main.enable then
                                    if ini.settings.sounds then
                                        ini.settings.sounds = false
                                    end
                                else
                                    if not ini.settings.sounds then
                                        ini.settings.sounds = true
                                    end
                                    
                                    memory.hex2bin("752D", 0x503D34, 2)
                                    writeMemory(0x4D89DB, 4, 0x498D03EB, true)--on sounds 
                                end
                                save()
                                checkboxes.sounds[0] = ini.settings.sounds
                                gotofunc("NoSounds")
                            end
                            
                            if checkboxes.ugenrl_enable[0] then
                                
                                imgui.SetCursorPosX(imgui.GetCursorPos().x+6)
                                imgui.MainBox("Параметры Ultimate Genrl", imgui.ImVec2(301,235), 0)
                                        local col1 = imgui.ImVec4(ini.BeginColor.r, ini.BeginColor.g, ini.BeginColor.b, ini.BeginColor.a)
                                        local col2 = imgui.ImVec4(ini.ColorText.r, ini.ColorText.g, ini.ColorText.b, ini.ColorText.a)
                                        imgui.PushFont(fonts[22])
                                        imgui.PushStyleColor(imgui.Col.Text, col1)
                                        imgui.Text(u8"Параметры")
                                        imgui.PopStyleColor()
                                        imgui.PopFont()
                                        imgui.Spacing()
                                        imgui.PushStyleColor(imgui.Col.Text, col2)
                                        imgui.PushItemWidth(210)
                                            imgui.SetCursorPosY(40)
                                            imgui.Text(u8"Режим:")
                                            imgui.SameLine()
                                            imgui.SetCursorPosY(40)
                                            if imgui.Combo(u8"##Режим Ugenrl", gmodevar, gmodechar, #gmodetext) then
                                                ini.ugenrl_main.mode = gmodevar[0]
                                                save()
                                                gotofunc("UgenrlMode")
                                            end
                                            imgui.Hint(u8"Описание режимов:\n1. Only Genrl - Отключает все звуки игры т.к стандартный метод воспроизведения звуков в игре вызывает сильную нагрузку на CPU. Особенно это заметно если игроки начнут стреллять рядом с М4.\n2. Game Sounds + Genrl - Отключает только звуки огнестрельного оружия в гта. Звуки оружия будут воспроизводиться скриптом.\n3. Game Sounds + Bell + Kill - Все звуки игры остаются от игры. Вы будете слышать только звуки попадания и убийства.", 0.3)
                                            imgui.PopItemWidth()

                                            if imgui.Checkbox(u8"Выстрелы", checkboxes.weapon_checkbox) then
                                                ini.ugenrl_main.weapon = checkboxes.weapon_checkbox[0]
                                                save()
                                            end
                                            if checkboxes.weapon_checkbox[0] then
                                                imgui.SameLine()
                                                if imgui.Checkbox(u8"Выстрелы игроков", checkboxes.enemyweapon_checkbox) then
                                                    ini.ugenrl_main.enemyWeapon = checkboxes.enemyweapon_checkbox[0]
                                                    save()
                                                end
                                            end
                                            
                                            if imgui.Checkbox(u8"Звук попадания", checkboxes.hit_checkbox) then
                                                ini.ugenrl_main.hit = checkboxes.hit_checkbox[0]
                                                save()
                                            end
                                            if imgui.Checkbox(u8"Звук боли", checkboxes.pain_checkbox) then
                                                ini.ugenrl_main.pain = checkboxes.pain_checkbox[0]
                                                save()
                                            end
                                            if imgui.Checkbox(u8"Звук убийства", checkboxes.kill_checkbox) then
                                                ini.ugenrl_main.kill = checkboxes.kill_checkbox[0]
                                                save()
                                            end
      
                                            imgui.Text(u8"Дистанция звука от игроков:")
                                            if imgui.CustomSlider(u8"##Дальность звуков", sliders.enemyweapon_dist, 1, 70, u8"%d Метров", 180) then
                                                ini.ugenrl_main.enemyWeaponDist = sliders.enemyweapon_dist[0]
                                                save()
                                            end
                                        
                                            
                                            imgui.SetCursorPos(imgui.ImVec2(300, 45))
                                            
                                        imgui.PopStyleColor()
                                imgui.EndChild()

                                imgui.SameLine()
                                imgui.SetCursorPosX(imgui.GetCursorPos().x+23)
                                imgui.MainBox("Громкость", imgui.ImVec2(350,235), 0)
                                        local col1 = imgui.ImVec4(ini.BeginColor.r, ini.BeginColor.g, ini.BeginColor.b, ini.BeginColor.a)
                                        local col2 = imgui.ImVec4(ini.ColorText.r, ini.ColorText.g, ini.ColorText.b, ini.ColorText.a)
                                        imgui.PushFont(fonts[22])
                                        imgui.PushStyleColor(imgui.Col.Text, col1)
                                        imgui.Text(u8"Громкость")
                                        imgui.PopStyleColor()
                                        imgui.PopFont()
                                        imgui.Spacing()
                                        imgui.PushStyleColor(imgui.Col.Text, col2)
                                            
                                            

                                            imgui.SetCursorPos(imgui.ImVec2(imgui.GetCursorPosX(), imgui.GetCursorPosY() + 35))
                                            if imgui.CustomSlider(u8"##Громкость выстрелов##1", sliders.weapon_volume_slider, 0.01, 1.00, u8"Оружие: %.2f", 200) then
                                                ini.ugenrl_volume.weapon = ("%.2f"):format(sliders.weapon_volume_slider[0])
                                                save()
                                            end
                                            imgui.SetCursorPos(imgui.ImVec2(imgui.GetCursorPosX(), imgui.GetCursorPosY() + 10))
                                            if imgui.CustomSlider(u8"##Громкость попадания##1",sliders.hit_volume_slider, 0.01, 1.00, u8"Попадание: %.2f", 200) then
                                                ini.ugenrl_volume.hit = ("%.2f"):format(sliders.hit_volume_slider[0])
                                                save()
                                            end
                                            imgui.SetCursorPos(imgui.ImVec2(imgui.GetCursorPosX(), imgui.GetCursorPosY() + 10))
                                            if imgui.CustomSlider(u8"##Громкость боли##1", sliders.pain_volume_slider, 0.01, 1.00, u8"Боль: %.2f", 200) then
                                                ini.ugenrl_volume.pain = ("%.2f"):format(sliders.pain_volume_slider[0]) 
                                                save()
                                            end
                                            imgui.SetCursorPos(imgui.ImVec2(imgui.GetCursorPosX(), imgui.GetCursorPosY() + 10))
                                            if imgui.CustomSlider(u8"##Громкость убийства##1", sliders.kill_volume_slider, 0.01, 1.00, u8"Убийство: %.2f", 200) then
                                                ini.ugenrl_volume.kill = ("%.2f"):format(sliders.kill_volume_slider[0]) 
                                                save()
                                            end

                
                                           
                                        imgui.PopStyleColor()
                                    imgui.EndChild()

                                if ini.ugenrl_main.mode ~= 2 then
                                    imgui.SetCursorPos(imgui.ImVec2(15, 300))
                    
                                    imgui.MainBox("Deagle", imgui.ImVec2(135,180), 0)
                                        local col1 = imgui.ImVec4(ini.BeginColor.r, ini.BeginColor.g, ini.BeginColor.b, ini.BeginColor.a)
                                        local col2 = imgui.ImVec4(ini.ColorText.r, ini.ColorText.g, ini.ColorText.b, ini.ColorText.a)
                                        imgui.PushFont(fonts[17])
                                        imgui.PushStyleColor(imgui.Col.Text, col1)
                                        imgui.Text(u8"Deagle")
                                        imgui.PopStyleColor()
                                        imgui.PopFont()
                                        imgui.Spacing()
                                        imgui.PushStyleColor(imgui.Col.Text, col2)
                                            imgui.BeginChild('##deglse', imgui.ImVec2(125, 130), false)
                                            for i, v in ipairs(deagleSounds) do
                                                v = string.gsub(v, ".wav", "")
                                                v = string.gsub(v, ".mp3", "")
    
                                                if selected_deagle ~= getNumberSounds(24, deagleSounds) then
                                                    selected_deagle = getNumberSounds(24, deagleSounds)
                                                end
                                                
                                                if imgui.Selectable(u8(tostring(i)..". "..v.."##"..i), selected_deagle == i) then
                                                    changeSound(24, deagleSounds[i], ini.ugenrl_volume.weapon)
                                                end
                                            end
                                            imgui.EndChild()
                                        imgui.PopStyleColor()
                                    imgui.EndChild()

                                    imgui.SetCursorPos(imgui.ImVec2(180, 300))

                                    imgui.MainBox("Shotgun", imgui.ImVec2(137,180), 0)
                                        local col1 = imgui.ImVec4(ini.BeginColor.r, ini.BeginColor.g, ini.BeginColor.b, ini.BeginColor.a)
                                        local col2 = imgui.ImVec4(ini.ColorText.r, ini.ColorText.g, ini.ColorText.b, ini.ColorText.a)
                                        imgui.PushFont(fonts[17])
                                        imgui.PushStyleColor(imgui.Col.Text, col1)
                                        imgui.Text(u8"Shotgun")
                                        imgui.PopStyleColor()
                                        imgui.PopFont()
                                        imgui.Spacing()
                                        imgui.PushStyleColor(imgui.Col.Text, col2)
                                            imgui.BeginChild('##shoot', imgui.ImVec2(125, 130), false)
                                            for i, v in ipairs(shotgunSounds) do
                                                v = string.gsub(v, ".wav", "")
                                                v = string.gsub(v, ".mp3", "")
    
                                                if selected_shotgun ~= getNumberSounds(25, shotgunSounds) then
                                                    selected_shotgun = getNumberSounds(25, shotgunSounds)
                                                end
                                                if imgui.Selectable(u8(tostring(i)..". "..v.."##"..i), selected_shotgun == i) then
                                                    changeSound(25, shotgunSounds[i], ini.ugenrl_volume.weapon)
                                                end
                                            end
                                            imgui.EndChild()
                                        imgui.PopStyleColor()
                                    imgui.EndChild()

                                    
                                    imgui.SetCursorPos(imgui.ImVec2(345, 300))

                                    imgui.MainBox("M4", imgui.ImVec2(135,180), 0)
                                        local col1 = imgui.ImVec4(ini.BeginColor.r, ini.BeginColor.g, ini.BeginColor.b, ini.BeginColor.a)
                                        local col2 = imgui.ImVec4(ini.ColorText.r, ini.ColorText.g, ini.ColorText.b, ini.ColorText.a)
                                        imgui.PushFont(fonts[17])
                                        imgui.PushStyleColor(imgui.Col.Text, col1)
                                        imgui.Text(u8"M4")
                                        imgui.PopStyleColor()
                                        imgui.PopFont()
                                        imgui.Spacing()
                                        imgui.PushStyleColor(imgui.Col.Text, col2)
                                            imgui.BeginChild('##shoot', imgui.ImVec2(125, 130), false)
                                            for i, v in ipairs(m4Sounds) do
                                                v = string.gsub(v, ".wav", "")
                                                v = string.gsub(v, ".mp3", "")
    
                                                if selected_m4 ~= getNumberSounds(31, m4Sounds) then
                                                    selected_m4 = getNumberSounds(31, m4Sounds)
                                                end
                                                if imgui.Selectable(u8(tostring(i)..". "..v.."##"..i), selected_m4 == i) then
                                                    changeSound(31, m4Sounds[i], ini.ugenrl_volume.weapon)
                                                end
                                            end
                                            imgui.EndChild()
                                        imgui.PopStyleColor()
                                    imgui.EndChild()

                                    imgui.SetCursorPos(imgui.ImVec2(510, 300))

                                    imgui.MainBox("Rifle", imgui.ImVec2(135,180), 0)
                                        local col1 = imgui.ImVec4(ini.BeginColor.r, ini.BeginColor.g, ini.BeginColor.b, ini.BeginColor.a)
                                        local col2 = imgui.ImVec4(ini.ColorText.r, ini.ColorText.g, ini.ColorText.b, ini.ColorText.a)
                                        imgui.PushFont(fonts[17])
                                        imgui.PushStyleColor(imgui.Col.Text, col1)
                                        imgui.Text(u8"Rifle")
                                        imgui.PopStyleColor()
                                        imgui.PopFont()
                                        imgui.Spacing()
                                        imgui.PushStyleColor(imgui.Col.Text, col2)
                                            imgui.BeginChild('##shoot', imgui.ImVec2(125, 130), false)
                                            for i, v in ipairs(rifleSounds) do
                                                v = string.gsub(v, ".wav", "")
                                                v = string.gsub(v, ".mp3", "")
    
                                                if selected_rifle ~= getNumberSounds(33, rifleSounds) then
                                                    selected_rifle = getNumberSounds(33, rifleSounds)
                                                end
                                                if imgui.Selectable(u8(tostring(i)..". "..v.."##"..i), selected_rifle == i) then
                                                    changeSound(33, rifleSounds[i], ini.ugenrl_volume.weapon)
                                                end
                                            end
                                            imgui.EndChild()
                                        imgui.PopStyleColor()
                                    imgui.EndChild()



                                    imgui.SetCursorPos(imgui.ImVec2(15, 510))

                                    imgui.MainBox("MP5", imgui.ImVec2(135,180), 0)
                                        local col1 = imgui.ImVec4(ini.BeginColor.r, ini.BeginColor.g, ini.BeginColor.b, ini.BeginColor.a)
                                        local col2 = imgui.ImVec4(ini.ColorText.r, ini.ColorText.g, ini.ColorText.b, ini.ColorText.a)
                                        imgui.PushFont(fonts[17])
                                        imgui.PushStyleColor(imgui.Col.Text, col1)
                                        imgui.Text(u8"MP5")
                                        imgui.PopStyleColor()
                                        imgui.PopFont()
                                        imgui.Spacing()
                                        imgui.PushStyleColor(imgui.Col.Text, col2)
                                            imgui.BeginChild('##shoot', imgui.ImVec2(125, 130), false)
                                            for i, v in ipairs(mp5Sounds) do
                                                v = string.gsub(v, ".wav", "")
                                                v = string.gsub(v, ".mp3", "")
                                                
                                                if selected_mp5 ~= getNumberSounds(29, mp5Sounds) then
                                                    selected_mp5 = getNumberSounds(29, mp5Sounds)
                                                end
                                                if imgui.Selectable(u8(tostring(i)..". "..v.."##"..i), selected_mp5 == i) then
                                                    changeSound(29, mp5Sounds[i], ini.ugenrl_volume.weapon)
                                                end
                                            end
                                            imgui.EndChild()
                                        imgui.PopStyleColor()
                                    imgui.EndChild()

                                   
                                    imgui.SetCursorPos(imgui.ImVec2(180, 510))

                                    imgui.MainBox("UZI", imgui.ImVec2(135,180), 0)
                                        local col1 = imgui.ImVec4(ini.BeginColor.r, ini.BeginColor.g, ini.BeginColor.b, ini.BeginColor.a)
                                        local col2 = imgui.ImVec4(ini.ColorText.r, ini.ColorText.g, ini.ColorText.b, ini.ColorText.a)
                                        imgui.PushFont(fonts[17])
                                        imgui.PushStyleColor(imgui.Col.Text, col1)
                                        imgui.Text(u8"UZI")
                                        imgui.PopStyleColor()
                                        imgui.PopFont()
                                        imgui.Spacing()
                                        imgui.PushStyleColor(imgui.Col.Text, col2)
                                            imgui.BeginChild('##shoot', imgui.ImVec2(125, 130), false)
                                            for i, v in ipairs(uziSounds) do
                                                v = string.gsub(v, ".wav", "")
                                                v = string.gsub(v, ".mp3", "")
    
                                                if selected_uzi ~= getNumberSounds(28, uziSounds) then
                                                    selected_uzi = getNumberSounds(28, uziSounds)
                                                end
                                                if imgui.Selectable(u8(tostring(i)..". "..v.."##"..i), selected_uzi == i) then
                                                    changeSound(28, uziSounds[i], ini.ugenrl_volume.weapon)
                                                end
                                            end
                                            imgui.EndChild()
                                        imgui.PopStyleColor()
                                    imgui.EndChild()

                                   

                                    imgui.SetCursorPos(imgui.ImVec2(345, 510))

                                    imgui.MainBox("Silenced Pistol", imgui.ImVec2(135,180), 0)
                                        local col1 = imgui.ImVec4(ini.BeginColor.r, ini.BeginColor.g, ini.BeginColor.b, ini.BeginColor.a)
                                        local col2 = imgui.ImVec4(ini.ColorText.r, ini.ColorText.g, ini.ColorText.b, ini.ColorText.a)
                                        imgui.PushFont(fonts[17])
                                        imgui.PushStyleColor(imgui.Col.Text, col1)
                                        imgui.Text(u8"Silenced Pistol")
                                        imgui.PopStyleColor()
                                        imgui.PopFont()
                                        imgui.Spacing()
                                        imgui.PushStyleColor(imgui.Col.Text, col2)
                                            imgui.BeginChild('##shoot', imgui.ImVec2(125, 130), false)
                                            for i, v in ipairs(sdpistolSounds) do
                                                v = string.gsub(v, ".wav", "")
                                                v = string.gsub(v, ".mp3", "")
    
                                                if selected_sdp ~= getNumberSounds(23, sdpistolSounds) then
                                                    selected_sdp = getNumberSounds(23, sdpistolSounds)
                                                end
                                                if imgui.Selectable(u8(tostring(i)..". "..v.."##"..i), selected_sdp == i) then
                                                    changeSound(23, sdpistolSounds[i], ini.ugenrl_volume.weapon)
                                                end
                                            end
                                            imgui.EndChild()
                                        imgui.PopStyleColor()
                                    imgui.EndChild()


                                    imgui.SetCursorPos(imgui.ImVec2(510, 510))

                                    imgui.MainBox("AK-47", imgui.ImVec2(135,180), 0)
                                       local col1 = imgui.ImVec4(ini.BeginColor.r, ini.BeginColor.g, ini.BeginColor.b, ini.BeginColor.a)
                                        local col2 = imgui.ImVec4(ini.ColorText.r, ini.ColorText.g, ini.ColorText.b, ini.ColorText.a)
                                        imgui.PushFont(fonts[17])
                                        imgui.PushStyleColor(imgui.Col.Text, col1)
                                        imgui.Text(u8"AK-47")
                                        imgui.PopStyleColor()
                                        imgui.PopFont()
                                        imgui.Spacing()
                                        imgui.PushStyleColor(imgui.Col.Text, col2)
                                            imgui.BeginChild('##shoot', imgui.ImVec2(125, 130), false)
                                            for i, v in ipairs(AKSounds) do
                                                v = string.gsub(v, ".wav", "")
                                                v = string.gsub(v, ".mp3", "")
    
                                                if selected_ak47 ~= getNumberSounds(30, AKSounds) then
                                                    selected_ak47 = getNumberSounds(30, AKSounds)
                                                end
                                                if imgui.Selectable(u8(tostring(i)..". "..v.."##"..i), selected_ak47 == i) then
                                                    changeSound(30, AKSounds[i], ini.ugenrl_volume.weapon)
                                                end
                                            end
                                            imgui.EndChild()
                                        imgui.PopStyleColor()
                                    imgui.EndChild()

                                    

                                    imgui.SetCursorPos(imgui.ImVec2(15, 720))

                                    imgui.MainBox("Colt-45", imgui.ImVec2(135,180), 0)
                                       local col1 = imgui.ImVec4(ini.BeginColor.r, ini.BeginColor.g, ini.BeginColor.b, ini.BeginColor.a)
                                        local col2 = imgui.ImVec4(ini.ColorText.r, ini.ColorText.g, ini.ColorText.b, ini.ColorText.a)
                                        imgui.PushFont(fonts[17])
                                        imgui.PushStyleColor(imgui.Col.Text, col1)
                                        imgui.Text(u8"Colt-45")
                                        imgui.PopStyleColor()
                                        imgui.PopFont()
                                        imgui.Spacing()
                                        imgui.PushStyleColor(imgui.Col.Text, col2)
                                            imgui.BeginChild('##shoot', imgui.ImVec2(125, 130), false)
                                            for i, v in ipairs(colt45Sounds) do
                                                v = string.gsub(v, ".wav", "")
                                                v = string.gsub(v, ".mp3", "")
    
                                                if selected_colt45 ~= getNumberSounds(22, colt45Sounds) then
                                                    selected_colt45 = getNumberSounds(22, colt45Sounds)
                                                end
                                                if imgui.Selectable(u8(tostring(i)..". "..v.."##"..i), selected_colt45 == i) then
                                                    changeSound(22, colt45Sounds[i], ini.ugenrl_volume.weapon)
                                                end
                                            end
                                            imgui.EndChild()
                                        imgui.PopStyleColor()
                                    imgui.EndChild()

            

                                    imgui.SetCursorPos(imgui.ImVec2(180, 720))

                                    imgui.MainBox("Попадание", imgui.ImVec2(135,180), 0)
                                       local col1 = imgui.ImVec4(ini.BeginColor.r, ini.BeginColor.g, ini.BeginColor.b, ini.BeginColor.a)
                                        local col2 = imgui.ImVec4(ini.ColorText.r, ini.ColorText.g, ini.ColorText.b, ini.ColorText.a)
                                        imgui.PushFont(fonts[17])
                                        imgui.PushStyleColor(imgui.Col.Text, col1)
                                        imgui.Text(u8"Попадание")
                                        imgui.PopStyleColor()
                                        imgui.PopFont()
                                        imgui.Spacing()
                                        imgui.PushStyleColor(imgui.Col.Text, col2)
                                            imgui.BeginChild('##shoot', imgui.ImVec2(125, 130), false)
                                            for i, v in ipairs(hitSounds) do
                                                v = string.gsub(v, ".wav", "")
                                                v = string.gsub(v, ".mp3", "")
    
                                                if selected_hit ~= getNumberSounds("hit", hitSounds) then
                                                    selected_hit = getNumberSounds("hit", hitSounds)
                                                end
                                                if imgui.Selectable(u8(tostring(i)..". "..v.."##"..i), selected_hit == i) then
                                                    changeSound("hit", hitSounds[i], ini.ugenrl_volume.hit)
                                                end
                                            end
                                            imgui.EndChild()
                                        imgui.PopStyleColor()
                                    imgui.EndChild()

                                    imgui.SetCursorPos(imgui.ImVec2(345, 720))

                                    imgui.MainBox("Боль", imgui.ImVec2(135,180), 0)
                                       local col1 = imgui.ImVec4(ini.BeginColor.r, ini.BeginColor.g, ini.BeginColor.b, ini.BeginColor.a)
                                        local col2 = imgui.ImVec4(ini.ColorText.r, ini.ColorText.g, ini.ColorText.b, ini.ColorText.a)
                                        imgui.PushFont(fonts[17])
                                        imgui.PushStyleColor(imgui.Col.Text, col1)
                                        imgui.Text(u8"Боль")
                                        imgui.PopStyleColor()
                                        imgui.PopFont()
                                        imgui.Spacing()
                                        imgui.PushStyleColor(imgui.Col.Text, col2)
                                            imgui.BeginChild('##shoot', imgui.ImVec2(125, 130), false)
                                            for i, v in ipairs(painSounds) do
                                                v = string.gsub(v, ".wav", "")
                                                v = string.gsub(v, ".mp3", "")
    
                                                if selected_pain ~= getNumberSounds("pain", painSounds) then
                                                    selected_pain = getNumberSounds("pain", painSounds)
                                                end
                                                if imgui.Selectable(u8(tostring(i)..". "..v.."##"..i), selected_pain == i) then
                                                    changeSound("pain", painSounds[i], ini.ugenrl_volume.pain)
                                                end
                                            end
                                            imgui.EndChild()
                                        imgui.PopStyleColor()
                                    imgui.EndChild()
                                        
                                    imgui.SetCursorPos(imgui.ImVec2(510, 720))

                                    imgui.MainBox("Убийство", imgui.ImVec2(135,180), 0)
                                       local col1 = imgui.ImVec4(ini.BeginColor.r, ini.BeginColor.g, ini.BeginColor.b, ini.BeginColor.a)
                                        local col2 = imgui.ImVec4(ini.ColorText.r, ini.ColorText.g, ini.ColorText.b, ini.ColorText.a)
                                        imgui.PushFont(fonts[17])
                                        imgui.PushStyleColor(imgui.Col.Text, col1)
                                        imgui.Text(u8"Убийство")
                                        imgui.PopStyleColor()
                                        imgui.PopFont()
                                        imgui.Spacing()
                                        imgui.PushStyleColor(imgui.Col.Text, col2)
                                            imgui.BeginChild('##Убийство1', imgui.ImVec2(125, 130), false)
                                            for i, v in ipairs(killSounds) do
                                                v = string.gsub(v, ".wav", "")
                                                v = string.gsub(v, ".mp3", "")
    
                                                if selected_kill ~= getNumberSounds("kill", killSounds) then
                                                    selected_kill = getNumberSounds("kill", killSounds)
                                                end
                                                if imgui.Selectable(u8(tostring(i)..". "..v.."##"..i), selected_kill == i) then
                                                    changeSound("kill", killSounds[i], ini.ugenrl_volume.kill)
                                                end
                                            end
                                            imgui.EndChild()
                                        imgui.PopStyleColor()
                                    imgui.EndChild()

                                    
                                else
                                    imgui.SetCursorPos(imgui.ImVec2(15, 300))
                                    imgui.MainBox("Попадание", imgui.ImVec2(135,180), 0)
                                       local col1 = imgui.ImVec4(ini.BeginColor.r, ini.BeginColor.g, ini.BeginColor.b, ini.BeginColor.a)
                                        local col2 = imgui.ImVec4(ini.ColorText.r, ini.ColorText.g, ini.ColorText.b, ini.ColorText.a)
                                        imgui.PushFont(fonts[17])
                                        imgui.PushStyleColor(imgui.Col.Text, col1)
                                        imgui.Text(u8"Попадание")
                                        imgui.PopStyleColor()
                                        imgui.PopFont()
                                        imgui.Spacing()
                                        imgui.PushStyleColor(imgui.Col.Text, col2)
                                            imgui.BeginChild('##shoot', imgui.ImVec2(125, 130), false)
                                            for i, v in ipairs(hitSounds) do
                                                v = string.gsub(v, ".wav", "")
                                                v = string.gsub(v, ".mp3", "")
    
                                                if selected_hit ~= getNumberSounds("hit", hitSounds) then
                                                    selected_hit = getNumberSounds("hit", hitSounds)
                                                end
                                                if imgui.Selectable(u8(tostring(i)..". "..v.."##"..i), selected_hit == i) then
                                                    changeSound("hit", hitSounds[i], ini.ugenrl_volume.hit)
                                                end
                                            end
                                            imgui.EndChild()
                                        imgui.PopStyleColor()
                                    imgui.EndChild()
                                    
                                    imgui.SetCursorPos(imgui.ImVec2(180, 300))
                                    
                                    imgui.MainBox("Убийство", imgui.ImVec2(135,180), 0)
                                       local col1 = imgui.ImVec4(ini.BeginColor.r, ini.BeginColor.g, ini.BeginColor.b, ini.BeginColor.a)
                                        local col2 = imgui.ImVec4(ini.ColorText.r, ini.ColorText.g, ini.ColorText.b, ini.ColorText.a)
                                        imgui.PushFont(fonts[17])
                                        imgui.PushStyleColor(imgui.Col.Text, col1)
                                        imgui.Text(u8"Убийство")
                                        imgui.PopStyleColor()
                                        imgui.PopFont()
                                        imgui.Spacing()
                                        imgui.PushStyleColor(imgui.Col.Text, col2)
                                            imgui.BeginChild('##Убийство1', imgui.ImVec2(125, 130), false)
                                            for i, v in ipairs(killSounds) do
                                                v = string.gsub(v, ".wav", "")
                                                v = string.gsub(v, ".mp3", "")
    
                                                if selected_kill ~= getNumberSounds("kill", killSounds) then
                                                    selected_kill = getNumberSounds("kill", killSounds)
                                                end
                                                if imgui.Selectable(u8(tostring(i)..". "..v.."##"..i), selected_kill == i) then
                                                    changeSound("kill", killSounds[i], ini.ugenrl_volume.kill)
                                                end
                                            end
                                            imgui.EndChild()
                                        imgui.PopStyleColor()
                                    imgui.EndChild()
                                end
                            end

                        end
                        if navigations.current_sounds == 2 then
                            imgui.SetCursorPos(imgui.ImVec2(10, 10))
                            imgui.BeginGroup()
                            if imgui.Checkbox(u8"Радио в транспорте", checkboxes.noradio) then
                                ini.settings.noradio = checkboxes.noradio[0]
                                save()
                                gotofunc("NoRadio")
                            end
                            if not ini.ugenrl_main.enable and imgui.Checkbox(u8"Звуки игры", checkboxes.sounds) then
                                ini.settings.sounds = checkboxes.sounds[0]
                                if ini.ugenrl_main.enable then ini.settings.sounds = false checkboxes.sounds[0] = ini.settings.sounds end
                                save()
                                gotofunc("NoSounds")
                            end
                            if imgui.Checkbox(u8"Музыка в интерьерах", checkboxes.intmusic) then
                                ini.settings.intmusic = checkboxes.intmusic[0]
                                save()
                                gotofunc("InteriorMusic")
                            end
                            if imgui.Checkbox(u8"Аудиострим", checkboxes.audiostream) then
                                ini.settings.audiostream = checkboxes.audiostream[0]
                                save()
                                gotofunc("AudioStream")
                            end
                            if imgui.Checkbox(u8"Звук ветра", checkboxes.nowind) then
                                ini.settings.nowind = checkboxes.nowind[0]
                                save()
                                gotofunc("NoWind")
                            end
                            imgui.EndGroup()
                        end
                    imgui.EndChild()
                    elseif navigations.activeTab.home[0] == 6 then
                        imgui.SetCursorPos(imgui.ImVec2(imgui.GetWindowSize().x / 90, imgui.GetCursorPosY() + 8))
                        imgui.PushFont(fonts[50])
                        imgui.TextColored(imgui.ImVec4(ini.BeginColor.r, ini.BeginColor.g, ini.BeginColor.b, ini.BeginColor.a), u8"INTERFACE")
                        imgui.PopFont()
                        for i, title in ipairs(navigations.interface_elemets) do
                            if HeaderButton(navigations.current_elemets == i, title) then
                                navigations.current_elemets = i
                            end
                            if i ~= #navigations.interface_elemets then
                                imgui.SameLine(nil, 30)
                            end
                        end
                        imgui.SetCursorPos(imgui.ImVec2(imgui.GetCursorPosX() - 1, imgui.GetCursorPosY() + 5 ))
                            if navigations.current_elemets == 1 then
                                imgui.PushStyleColor(imgui.Col.Border, ini.borderchild.draw and imgui.GetStyle().Colors[imgui.Col.PlotHistogram] or imgui.ImVec4(0,0,0,0)) -- сюда
                                imgui.BeginChild("##leftmenugg", imgui.ImVec2(160, imgui.GetWindowSize().y - 118), true)
                                    imgui.SetCursorPosX(imgui.GetCursorPosX() - 15)
                                    imgui.CustomSelectable(navigations.gameinterface, navigations.activeTab.gameinterface, imgui.ImVec2(180, 30))
                                imgui.EndChild()
                                imgui.SameLine()
                                imgui.SetCursorPosX(imgui.GetCursorPosX() - 7)
                                imgui.PushStyleColor(imgui.Col.Border, ini.borderchild.draw and imgui.GetStyle().Colors[imgui.Col.PlotHistogram] or imgui.ImVec4(0,0,0,0)) -- сюда
                                imgui.BeginChild("##rightmenugg", imgui.ImVec2(imgui.GetWindowSize().x - 190, imgui.GetWindowSize().y - 118), true)
                                imgui.PopStyleColor(2)
                                    if navigations.activeTab.gameinterface[0] == 1 then
                                    

                                        if imgui.Checkbox(u8"Включить редактор патронов", checkboxes.EditPatrons) then
                                           
                                            preset["Patrons"]["EditPatrons"] = checkboxes.EditPatrons[0]
                                            saveJson("preset")
                                            gotofunc("InterfaceElementEditor")
                                        end
        
                                        if preset["Patrons"]["EditPatrons"] then
                                            
                                            imgui.PushItemWidth(180)
                                            if imgui.Combo(u8"Стиль шрифта патронов", fontammostylevar, fontstylechar, #fontstyletext) then
                                                preset["Patrons"]["fontammostyle"] = fontammostylevar[0]
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            imgui.PopItemWidth()
                                            if imgui.Checkbox(u8"Поменять местами порядок обоймы", checkboxes.renderammo) then
                                                
                                                preset["Patrons"]["renderammo"] = checkboxes.renderammo[0]
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            if imgui.Checkbox(u8"Единая обойма (целое число)", checkboxes.singleclip) then
                                                
                                                preset["Patrons"]["singleclip"] = checkboxes.singleclip[0]
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            if imgui.Checkbox(u8"Вечные патроны", checkboxes.EternalPatrons) then
                                                
                                                preset["Patrons"]["EternalPatrons"] = checkboxes.EternalPatrons[0]
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            if imgui.DragFloat(u8"##Позиция патронов X", sliders.posPatronsX, 0.2, -955.0, 250.0, u8"Позиция патронов X: %.2f") then
                                                preset["Patrons"]["posPatronsX"] = ("%.2f"):format(sliders.posPatronsX[0])
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            imgui.SameLine()
                                            if imgui.Button(u8'Сбросить', imgui.ImVec2(90, 24)) then
                                                preset["Patrons"]["posPatronsX"] = 47.0
                                                sliders.posPatronsX[0] = preset["Patrons"]["posPatronsX"]
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
        
                                            if imgui.DragFloat(u8"##Позиция патронов Y", sliders.posPatronsY, 0.2, -20.0, 420.0, u8"Позиция патронов Y: %.2f") then
                                                preset["Patrons"]["posPatronsY"] = ("%.2f"):format(sliders.posPatronsY[0])
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            imgui.SameLine()
                                            if imgui.Button(u8'Сбросить##1', imgui.ImVec2(90, 24)) then
                                                preset["Patrons"]["posPatronsY"] = 43.0
                                                saveJson("preset")
                                                sliders.posPatronsY[0] = preset["Patrons"]["posPatronsY"]
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            
                                            if imgui.DragFloat(u8"##Размер патронов X", sliders.sizePatronsX, 0.001, 0.0, 3.0, u8"Размер патронов X: %.2f") then
                                                preset["Patrons"]["sizePatronsX"] = ("%.2f"):format(sliders.sizePatronsX[0])
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            imgui.SameLine()
                                            if imgui.Button(u8'Сбросить##2', imgui.ImVec2(90, 24)) then
                                                preset["Patrons"]["sizePatronsX"] = 0.3
                                                saveJson("preset")
                                                sliders.sizePatronsX[0] = preset["Patrons"]["sizePatronsX"]
                                                gotofunc("InterfaceElementEditor")
                                            end
        
                                            if imgui.DragFloat(u8"##Размер патронов Y", sliders.sizePatronsY, 0.001, 0.0, 3.0, u8"Размер патронов Y: %.2f") then
                                                preset["Patrons"]["sizePatronsY"] = ("%.2f"):format(sliders.sizePatronsY[0])
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            imgui.SameLine()
                                            if imgui.Button(u8'Сбросить##3', imgui.ImVec2(90, 24)) then
                                                preset["Patrons"]["sizePatronsY"] = 0.7
                                                saveJson("preset")
                                                sliders.sizePatronsY[0] = preset["Patrons"]["sizePatronsY"]
                                                gotofunc("InterfaceElementEditor")
                                            end
        
                                            
        
                                        end
        
        
                                    
                                    elseif navigations.activeTab.gameinterface[0] == 2 then
                                    
                                    
                                        if imgui.Checkbox(u8"Включить редактор здоровья", checkboxes.EditHealth) then
                                            
                                            preset["Health"]["EditHealth"] = checkboxes.EditHealth[0]
                                            saveJson("preset")
                                            gotofunc("InterfaceElementEditor")
                                        end
        
                                        if  preset["Health"]["EditHealth"] then
                                            if imgui.Checkbox(u8"Отключить мигание полоски ХП", checkboxes.nohealthflick) then
                                                
                                                preset["Health"]["nohealthflick"] = checkboxes.nohealthflick[0]
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end

                                            if imgui.Checkbox(u8"Полоска 160 HP", checkboxes.oneHundredAndSixtyHPbar) then
                                                
                                                preset["Health"]["oneHundredAndSixtyHPbar"] = checkboxes.oneHundredAndSixtyHPbar[0]
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
        
                                            if imgui.Checkbox(u8"Отображать обводку полоски здоровья", checkboxes.healthborder) then
                                                preset["Health"]["healthborder"] = checkboxes.healthborder[0]
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
        
                                            if imgui.DragFloat(u8"##Позиция здоровья X", sliders.posHealthX, 0.2, -700.0, -110.0, u8"Позиция здоровья X: %.2f") then
                                                preset["Health"]["posHealthX"] = ("%.2f"):format(sliders.posHealthX[0])
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            imgui.SameLine()
                                            if imgui.Button(u8'Сбросить##4', imgui.ImVec2(90, 24)) then
                                                
                                                preset["Health"]["posHealthX"] = -141.0
                                                saveJson("preset")
                                                sliders.posHealthX[0] = preset["Health"]["posHealthX"]
                                                gotofunc("InterfaceElementEditor")
                                            end
        
                                            if imgui.DragFloat(u8"##Позиция здоровья Y", sliders.posHealthY, 0.2, 9.0, 500.0, u8"Позиция здоровья Y: %.2f") then
                                                preset["Health"]["posHealthY"] = ("%.2f"):format(sliders.posHealthY[0])
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            imgui.SameLine()
                                            if imgui.Button(u8'Сбросить##5', imgui.ImVec2(90, 24)) then
                                                preset["Health"]["posHealthY"] = 77.0
                                                saveJson("preset")
                                                sliders.posHealthY[0] = preset["Health"]["posHealthY"]
                                                gotofunc("InterfaceElementEditor")
                                            end
        
                                            if imgui.DragFloat(u8"##Размер здоровья X", sliders.sizeHealthX, 0.1, 0.0, 350.0, u8"Размер здоровья X: %.2f") then
                                                preset["Health"]["sizeHealthX"] = ("%.2f"):format(sliders.sizeHealthX[0])
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            imgui.SameLine()
                                            if imgui.Button(u8'Сбросить##6', imgui.ImVec2(90, 24)) then
                                                preset["Health"]["sizeHealthX"] = 109.0
                                                saveJson("preset")
                                                sliders.sizeHealthX[0] = preset["Health"]["sizeHealthX"]
                                                gotofunc("InterfaceElementEditor")
                                            end
        
                                            if imgui.DragFloat(u8"##Размер здоровья Y", sliders.sizeHealthY, 0.1, 0.0, 50.0, u8"Размер здоровья Y: %.2f") then
                                                preset["Health"]["sizeHealthY"] = ("%.2f"):format(sliders.sizeHealthY[0])
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            imgui.SameLine()
                                            if imgui.Button(u8'Сбросить##7', imgui.ImVec2(90, 24)) then
                                                preset["Health"]["sizeHealthY"]  = 9.0
                                                saveJson("preset")
                                                sliders.sizeHealthY[0] = preset["Health"]["sizeHealthY"] 
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            
        
                                        end
        
                                    elseif navigations.activeTab.gameinterface[0] == 3 then

                                        if imgui.Checkbox(u8"Изменить формат денег с "..string.format("$%08d", getPlayerMoney(PLAYER_HANDLE))..u8" на "..string.format("$%d", getPlayerMoney(PLAYER_HANDLE)), checkboxes.moneyzerofix) then
                                            preset["Money"]["moneyzerofix"] = checkboxes.moneyzerofix[0]
                                            saveJson("preset")
                                            gotofunc("InterfaceElementEditor")
                                        end
                                        imgui.Text(u8"Анимация изменения количества денег:")
                                        imgui.SameLine()
                                        imgui.PushItemWidth(180)
                                        if imgui.Combo(u8"##Анимация изменения количества денег", ivar, tmtext, #tbmtext) then
                                            preset["Money"]["animmoney"] = ivar[0]
                                            saveJson("preset")
                                            gotofunc("InterfaceElementEditor")
                                        end
                                        imgui.Hint(u8"Меняет анимацию прибавления / убавления денег в худе", 0.3)
                                        if imgui.Combo(u8"Толщина обводки шрифта денег", fontmoneybordervar, fontmoneyborderchar, #fontmoneybordertext) then
                                            preset["Money"]["fontmoneyborder"] = fontmoneybordervar[0]
                                            saveJson("preset")
                                            gotofunc("InterfaceElementEditor")
                                        end
                                        if imgui.Combo(u8"Стиль шрифта денег", fontmoneystylevar, fontstylechar, #fontstyletext) then
                                            preset["Money"]["fontmoneystyle"] = fontmoneystylevar[0]
                                            saveJson("preset")
                                            gotofunc("InterfaceElementEditor")
                                        end
                                        imgui.PopItemWidth()
        
                                        if imgui.Checkbox(u8"Включить редактор денег", checkboxes.EditMoney) then
                                            preset["Money"]["EditMoney"] = checkboxes.EditMoney[0]
                                            saveJson("preset")
                                            gotofunc("InterfaceElementEditor")
                                        end
        
                                        if preset["Money"]["EditMoney"] then
                                            
                                            if imgui.DragFloat(u8"##Позиция денег X", sliders.posMoneyX, 0.2, -610.0, 1.0,  u8"Позиция денег X: %.2f") then
                                                preset["Money"]["posMoneyX"] = ("%.1f"):format(sliders.posMoneyX[0])
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            imgui.SameLine()
                                            if imgui.Button(u8'Сбросить##8', imgui.ImVec2(90, 24)) then
                                                preset["Money"]["posMoneyX"] = -32.0
                                                saveJson("preset")
                                                sliders.posMoneyX[0] = preset["Money"]["posMoneyX"]
                                                gotofunc("InterfaceElementEditor")
                                            end
        
                                            if imgui.DragFloat(u8"##Позиция денег Y", sliders.posMoneyY, 0.2, 12.0, 440.0, u8"Позиция денег Y: %.2f") then
                                                preset["Money"]["posMoneyY"] = ("%.2f"):format(sliders.posMoneyY[0])
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            imgui.SameLine()
                                            if imgui.Button(u8'Сбросить##9', imgui.ImVec2(90, 24)) then
                                                preset["Money"]["posMoneyY"] = 89.0
                                                saveJson("preset")
                                                sliders.posMoneyY[0] = preset["Money"]["posMoneyY"]
                                                gotofunc("InterfaceElementEditor")
                                            end
        
                                            if imgui.DragFloat(u8"##Размер денег X", sliders.sizeMoneyX, 0.01, 0.0, 3.0, u8"Размер денег X: %.2f") then
                                                preset["Money"]["sizeMoneyX"] = ("%.2f"):format(sliders.sizeMoneyX[0])
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            imgui.SameLine()
                                            if imgui.Button(u8'Сбросить##101', imgui.ImVec2(90, 24)) then
                                                preset["Money"]["sizeMoneyX"] = 0.55
                                                saveJson("preset")
                                                sliders.sizeMoneyX[0] = preset["Money"]["sizeMoneyX"]
                                                gotofunc("InterfaceElementEditor")
                                            end
        
                                            if imgui.DragFloat(u8"##Размер денег Y", sliders.sizeMoneyY, 0.01, 0.0, 3.0, u8"Размер денег Y: %.2f") then
                                                preset["Money"]["sizeMoneyY"] = ("%.2f"):format(sliders.sizeMoneyY[0])
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            imgui.SameLine()
                                            if imgui.Button(u8'Сбросить##11', imgui.ImVec2(90, 24)) then
                                                preset["Money"]["sizeMoneyY"] = 1.1
                                                saveJson("preset")
                                                sliders.sizeMoneyY[0] = preset["Money"]["sizeMoneyY"]
                                                gotofunc("InterfaceElementEditor")
                                            end
        
                                        end
        
        
                                    elseif navigations.activeTab.gameinterface[0] == 4 then
                                        if imgui.Checkbox(u8"Редактор радара", checkboxes.radarfix) then
                                            preset["Radar"]["radarfix"] = checkboxes.radarfix[0]
                                            saveJson("preset")
                                            gotofunc("InterfaceElementEditor")
                                        end
                                        if preset["Radar"]["radarfix"] then
                                            if imgui.CustomSlider(u8"##Прозрачность миникарты", sliders.radaralpha, 0.01, 255.00, u8"Прозрачность миникарты: %0.2f", 230) then
                                                preset["Radar"]["radaralpha"] = ("%.2f"):format(sliders.radaralpha[0])
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            imgui.PushItemWidth(170)
                                            if imgui.Combo(u8"Тип радара", radarTypeVar, radarTypeChar, #radarTypeText) then
                                                preset["Radar"]["Type"] = radarTypeVar[0]
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            imgui.PopItemWidth()


                                            if imgui.Checkbox(u8"Цветная обводка радара", checkboxes.radar_color_fix) then
                                                preset["Radar"]["radar_color_fix"] = checkboxes.radar_color_fix[0]
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end

                                            if imgui.Checkbox(u8"Отключить обводку радара", checkboxes.radardisc) then
                                                preset["Radar"]["radardisc"] = checkboxes.radardisc[0]
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end

                                            imgui.PushItemWidth(430)
                                                if preset["Radar"]["Type"] == 1 then
                                                    if imgui.CustomSlider(u8"##Размер радара", sliders.roundedRadarSize, 0.50, 2.50, u8"Размер радара: %0.2f", 230) then
                                                        preset["Radar"]["roundedRadarSize"] = ("%.2f"):format(sliders.roundedRadarSize[0])
                                                        saveJson("preset")
                                                        gotofunc("InterfaceElementEditor")
                                                    end
                                                end
                                                
                                                
                                                if preset["Radar"]["Type"] ~= 1 then
                                                    if imgui.CustomSlider(u8"##Высота радара", sliders.radarw, 50.00, 100.00, u8"Высота радара: %0.2f", 230) then
                                                        preset["Radar"]["radarWidth"] = ("%.2f"):format(sliders.radarw[0])
                                                        saveJson("preset")
                                                        gotofunc("InterfaceElementEditor")
                                                    end
                                                    imgui.SameLine()
                                                    imgui.SetCursorPosX(imgui.GetCursorPos().x + 200)
                                                    if imgui.Button(u8'Сбросить##r1', imgui.ImVec2(90, 24)) then
                                                        preset["Radar"]["radarWidth"] = 76.0
                                                        saveJson("preset")
                                                        sliders.radarw[0] = preset["Radar"]["radarWidth"]
                                                        gotofunc("InterfaceElementEditor")
                                                    end
                                                    if imgui.CustomSlider(u8"##Ширина радара", sliders.radarh, 50.00, 100.00, u8"Ширина радара: %0.2f", 230) then
                                                        preset["Radar"]["radarHeight"] = ("%.2f"):format(sliders.radarh[0])
                                                        saveJson("preset")
                                                        gotofunc("InterfaceElementEditor")
                                                    end
                                                    imgui.SameLine()
                                                    imgui.SetCursorPosX(imgui.GetCursorPos().x + 200)
                                                    if imgui.Button(u8'Сбросить##r2', imgui.ImVec2(90, 24)) then
                                                        preset["Radar"]["radarHeight"] = 94.0
                                                        saveJson("preset")
                                                        sliders.radarh[0] = preset["Radar"]["radarHeight"]
                                                        gotofunc("InterfaceElementEditor")
                                                    end
                                                    
                                                end
                                                if imgui.DragFloat(u8"##Положение радара по X", sliders.radarposx, 0.2, 0.00, 600.00, u8"Положение радара по X: %0.2f") then
                                                    preset["Radar"]["radarPosX"] = ("%.2f"):format(sliders.radarposx[0])
                                                    saveJson("preset")
                                                    gotofunc("InterfaceElementEditor")
                                                end
                                                imgui.SameLine()
                                                if imgui.Button(u8'Сбросить##r3', imgui.ImVec2(90, 24)) then
                                                    preset["Radar"]["radarPosX"] = 40.0
                                                    saveJson("preset")
                                                    sliders.radarposx[0] = preset["Radar"]["radarPosX"]
                                                    gotofunc("InterfaceElementEditor")
                                                end
                                                if imgui.DragFloat(u8"##Положение радара по Y", sliders.radarposy, 0.2, 80.00, 555.00, u8"Положение радара по Y: %0.2f") then
                                                    preset["Radar"]["radarPosY"] = ("%.2f"):format(sliders.radarposy[0])
                                                    saveJson("preset")
                                                    gotofunc("InterfaceElementEditor")
                                                end
                                                imgui.SameLine()
                                                if imgui.Button(u8'Сбросить##r4', imgui.ImVec2(90, 24)) then
                                                    preset["Radar"]["radarPosY"] = 104.0
                                                    saveJson("preset")
                                                    sliders.radarposy[0] = preset["Radar"]["radarPosY"]
                                                    gotofunc("InterfaceElementEditor")
                                                end
                                            imgui.PopItemWidth()
                                        end
                                        
                                        if imgui.Checkbox(u8"Отключить иконку севера", checkboxes.radrarnorth) then
                                            preset["Radar"]["radrarnorth"] = checkboxes.radrarnorth[0]
                                            saveJson("preset")
                                            gotofunc("InterfaceElementEditor")
                                        end
                                        if imgui.Checkbox(u8"Уменьшенные иконки на радаре", checkboxes.smalliconsradar) then
                                            preset["Radar"]["smalliconsradar"] = checkboxes.smalliconsradar[0]
                                            saveJson("preset")
                                            gotofunc("InterfaceElementEditor")
                                        end
                                
                                        if preset["Radar"]["smalliconsradar"] then
                                            imgui.PushItemWidth(425)
                                            if imgui.CustomSlider(u8"##Квадратные иконки", sliders.quadro_icon_size, 0.5, 3.0, u8"Квадратные иконки: %0.2f", 230) then
                                                preset["Radar"]["quadro_icon_size"] = sliders.quadro_icon_size[0]
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            if imgui.CustomSlider(u8"##Квадратные иконки обводка", sliders.quadro_icon_border, 0.5, 3.0, u8"Квадратные иконки обводка: %0.2f", 230) then
                                                preset["Radar"]["quadro_icon_border"] = sliders.quadro_icon_border[0]
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            if imgui.CustomSlider(u8"##Треугольные иконки вверх", sliders.trianglev_icon_size, 0.5, 3.0, u8"Треуг. иконки вверх: %0.2f", 230) then
                                                preset["Radar"]["trianglev_icon_size"] = sliders.trianglev_icon_size[0]
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            if imgui.CustomSlider(u8"##Треугольные иконки вверх обводка", sliders.trianglev_icon_border, 0.5, 3.0, u8"Треуг. иконки вверх обводка: %0.2f", 230) then
                                                preset["Radar"]["trianglev_icon_border"] = sliders.trianglev_icon_border[0]
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            if imgui.CustomSlider(u8"##Треугольные иконки вниз", sliders.trianglen_icon_size, 0.5, 3.0, u8"Треуг. иконки вниз: %0.2f", 230) then
                                                preset["Radar"]["trianglen_icon_size"] = sliders.trianglen_icon_size[0]
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            if imgui.CustomSlider(u8"##Треугольные иконки вниз обводка", sliders.trianglen_icon_border, 0.5, 3.0, u8"Треуг. иконки вниз обводка: %0.2f", 230) then
                                                preset["Radar"]["trianglen_icon_border"] = sliders.trianglen_icon_border[0]
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            if imgui.CustomSlider(u8"##Иконка игрока", sliders.player_icon_size, 3.0, 10.0, u8"Иконка игрока: %0.2f", 230) then
                                                preset["Radar"]["player_icon_size"] = sliders.player_icon_size[0]
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            if imgui.CustomSlider(u8"##Иконка игрока на карте в меню", sliders.arrowmap_size, 1.0, 30.0, u8"Иконка игрока на карте в меню: %0.2f", 230) then
                                                preset["Radar"]["arrowmap_size"] = sliders.arrowmap_size[0]
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            if imgui.CustomSlider(u8"##основные иконки", sliders.osnov_icon, 3.0, 10.0, u8"Основные иконки: %0.2f", 230) then
                                                preset["Radar"]["osnov_icon"] = sliders.osnov_icon[0]
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            imgui.PopItemWidth()
                                        end
                                    elseif navigations.activeTab.gameinterface[0] == 5 then
                                        if imgui.Checkbox(u8"Отключить иконку arrow в меню", checkboxes.arrowicon_menu) then
                                            preset["MenuPause"]["arrowicon_menu"] = checkboxes.arrowicon_menu[0]
                                            saveJson("preset")
                                            gotofunc("InterfaceElementEditor")
                                        end
                                        if imgui.Checkbox(u8"Включить полные изображения в меню", checkboxes.fullmenuimage) then
                                            preset["MenuPause"]["fullmenuimage"] = checkboxes.fullmenuimage[0]
                                            saveJson("preset")
                                            gotofunc("MenuImage")
                                        end
                                        imgui.PushItemWidth(60)
                                        if imgui.InputFloat(u8"Ширина", buffers.fullmenuwidth, 0, 10000, "%0.1f") then
                                            -- Проверка минимального значения
                                            if buffers.fullmenuwidth[0] < 0.0 then
                                                buffers.fullmenuwidth[0] = 0.0
                                            end
                                            -- Проверка максимального значения
                                            if buffers.fullmenuwidth[0] > 10000.0 then
                                                buffers.fullmenuwidth[0] = 10000.0
                                            end
                                            preset["MenuPause"]["fullmenuwidth"] = buffers.fullmenuwidth[0]
                                            saveJson("preset")
                                            gotofunc("MenuImage")
                                        end
                                        imgui.SameLine()
                                        if imgui.InputFloat(u8"Высота", buffers.fullmenuheight, 0, 10000, "%0.1f") then
                                            -- Проверка минимального значения
                                            if buffers.fullmenuheight[0] < 0.0 then
                                                buffers.fullmenuheight[0] = 0.0
                                            end
                                            -- Проверка максимального значения
                                            if buffers.fullmenuheight[0] > 10000.0 then
                                                buffers.fullmenuheight[0] = 10000.0
                                            end
                                            preset["MenuPause"]["fullmenuheight"] = buffers.fullmenuheight[0]
                                            saveJson("preset")
                                            gotofunc("MenuImage")
                                        end
                                        imgui.PopItemWidth()
                                        if imgui.Checkbox(u8"Автоматическое масштабирование карты", checkboxes.mapzoom) then
                                            preset["MenuPause"]["mapzoom"] = checkboxes.mapzoom[0]
                                            saveJson("preset")
                                            gotofunc("InterfaceElementEditor")
                                        end
                                        imgui.Hint(u8"Включает / выключает автоматическое отдаление карты в меню ESC", 0.3)
                                        imgui.Text(u8"Масштаб отдаления карты [от 300.00 до 1000.00]")
                                        if imgui.DragFloat(u8"##mapzoomvalue", sliders.mapzoomvalue, 0.2, 300.00, 1000.00, "%.2f") then
                                            if preset["MenuPause"]["mapzoom"] then
                                                preset["MenuPause"]["mapzoomvalue"] = ("%.2f"):format(sliders.mapzoomvalue[0])
                                                saveJson("preset")
                                                memory_setfloat(5719357, preset["MenuPause"]["mapzoomvalue"], true)
                                            else
                                                memory_setfloat(5719357, 1000.00, true)
                                            end
                                        end
                                        if imgui.Checkbox(u8"Отключить подсказки в меню (ESC)", checkboxes.helptext) then
                                            preset["MenuPause"]["helptext"] = checkboxes.helptext[0]
                                            saveJson("preset")
                                            gotofunc("HelpText")
                                        end
                                        if imgui.Checkbox(u8"Отключить заголовки в меню (ESC)", checkboxes.beginmenu) then
                                            preset["MenuPause"]["beginmenu"] = checkboxes.beginmenu[0]
                                            saveJson("preset")
                                            gotofunc("BeginMenu")
                                        end

                                        if imgui.CustomSlider(u8"##speedinputsmap", sliders.speedinputsmap, 7.0, 50.0, u8"Скорость перемещения в карте: %.2f", 230) then
                                            preset["MenuPause"]["speedinputsmap"] = ("%.2f"):format(sliders.speedinputsmap[0])
                                            saveJson("preset")
                                            gotofunc("InterfaceElementEditor")
                                        end
        
                                        imgui.PushItemWidth(180)
                                        if imgui.Combo(u8"Стиль основного шрифта меню", fontmenubasestylevar, fontstylechar, #fontstyletext) then
                                            preset["MenuPause"]["fontmenubasestyle"] = fontmenubasestylevar[0]
                                            saveJson("preset")
                                            gotofunc("InterfaceElementEditor")
                                        end
                                        if imgui.Combo(u8"Стиль шрифта заголовков меню", fontmenuheaderstylevar, fontstylechar, #fontstyletext) then
                                            preset["MenuPause"]["fontmenuheaderstyle"] = fontmenuheaderstylevar[0]
                                            saveJson("preset")
                                            gotofunc("InterfaceElementEditor")
                                        end
                                        if imgui.Combo(u8"Стиль шрифта ON - OFF (тумблеры) меню", fontmenutumblerstylevar, fontstylechar, #fontstyletext) then
                                            preset["MenuPause"]["fontmenutumblerstyle"] = fontmenutumblerstylevar[0]
                                            saveJson("preset")
                                            gotofunc("InterfaceElementEditor")
                                        end
                                        imgui.PopItemWidth()
                                        imgui.NewLine()
                                        if imgui.Checkbox(u8"Редактор кнопок меню", checkboxes.gxtEntryEditor) then
                                            preset["MenuPause"]["gxtEntryEditor"] = checkboxes.gxtEntryEditor[0]
                                            saveJson("preset")
                                            gotofunc("InterfaceElementEditor")
                                        end
                                        if preset["MenuPause"]["gxtEntryEditor"] then

                                            imgui.MainBox("Текст кнопок", imgui.ImVec2(500,290), 0)
                                                imgui.PushFont(fonts[35])
                                                local col1 = imgui.ImVec4(ini.BeginColor.r, ini.BeginColor.g, ini.BeginColor.b, ini.BeginColor.a)
                                                local col2 = imgui.ImVec4(ini.ColorText.r, ini.ColorText.g, ini.ColorText.b, ini.ColorText.a)

                                                imgui.PushStyleColor(imgui.Col.Text, col1)
                                                imgui.Text(u8"Текст кнопок")
                                                imgui.PopStyleColor()
                                                imgui.PopFont()
                                                imgui.Spacing()
                                                imgui.PushStyleColor(imgui.Col.Text, col2)

                                                imgui.PushItemWidth(130)

                                                if imgui.InputText(u8"##beginText", buffers.beginText, sizeof(buffers.beginText)) then
                                                    preset["MenuPause"]["beginText"] = u8:decode(ffi.string(buffers.beginText))
                                                    saveJson("preset")
                                                    gotofunc("InterfaceElementEditor")
                                                    
                                                end
                                                imgui.SameLine()
                                                imgui.Text(u8"Заголовок меню")
                                                imgui.SameLine()
                                                if imgui.Checkbox(u8"Использовать мой ник", checkboxes.useMynameInBeginMenu) then
                                                    preset["MenuPause"]["useMynameInBeginMenu"] = checkboxes.useMynameInBeginMenu[0]
                                                    saveJson("preset")
                                                    gotofunc("InterfaceElementEditor")
                                                end

                                                if imgui.InputText(u8"##resume", buffers.resume, sizeof(buffers.resume)) then
                                                    preset["MenuPause"]["resume"] = u8:decode(ffi.string(buffers.resume))
                                                    saveJson("preset")
                                                    gotofunc("InterfaceElementEditor")
                                                    
                                                end
                                                imgui.SameLine()
                                                imgui.Text(u8"Продолжить")

                                                if imgui.InputText(u8"##start_new_game", buffers.start_new_game, sizeof(buffers.start_new_game)) then
                                                    preset["MenuPause"]["start_new_game"] = u8:decode(ffi.string(buffers.start_new_game))
                                                    saveJson("preset")
                                                    gotofunc("InterfaceElementEditor")
                                                    
                                                end
                                                imgui.SameLine()
                                                imgui.Text(u8"Начать новую игру")

                                                if imgui.InputText(u8"##map", buffers.map, sizeof(buffers.map)) then
                                                    preset["MenuPause"]["map"] = u8:decode(ffi.string(buffers.map))
                                                    saveJson("preset")
                                                    gotofunc("InterfaceElementEditor")
                                                    
                                                end
                                                imgui.SameLine()
                                                imgui.Text(u8"Карта")

                                                if imgui.InputText(u8"##stats", buffers.stats, sizeof(buffers.stats)) then
                                                    preset["MenuPause"]["stats"] = u8:decode(ffi.string(buffers.stats))
                                                    saveJson("preset")
                                                    gotofunc("InterfaceElementEditor")
                                                    
                                                end
                                                imgui.SameLine()
                                                imgui.Text(u8"Статистика")

                                                if imgui.InputText(u8"##brief", buffers.brief, sizeof(buffers.brief)) then
                                                    preset["MenuPause"]["brief"] = u8:decode(ffi.string(buffers.brief))
                                                    saveJson("preset")
                                                    gotofunc("InterfaceElementEditor")
                                                    
                                                end
                                                imgui.SameLine()
                                                imgui.Text(u8"Сводка")

                                                if imgui.InputText(u8"##settings", buffers.settings, sizeof(buffers.settings)) then
                                                    preset["MenuPause"]["settings"] = u8:decode(ffi.string(buffers.settings))
                                                    saveJson("preset")
                                                    gotofunc("InterfaceElementEditor")
                                                    
                                                end
                                                imgui.SameLine()
                                                imgui.Text(u8"Настройки")

                                                if imgui.InputText(u8"##quitGame", buffers.quitGame, sizeof(buffers.quitGame)) then
                                                    preset["MenuPause"]["quitGame"] = u8:decode(ffi.string(buffers.quitGame))
                                                    saveJson("preset")
                                                    gotofunc("InterfaceElementEditor")
                                                    
                                                end
                                                imgui.SameLine()
                                                imgui.Text(u8"Выйти из игры")



                                                imgui.PopItemWidth()
                                                
                                                imgui.PopStyleColor()
                                            imgui.EndChild()

                                        end

                                        
                                    elseif navigations.activeTab.gameinterface[0] == 6 then
                                        imgui.Text(u8"Размер прицела:")
                                        imgui.PushItemWidth(60)
                                        if imgui.InputFloat(u8"X", buffers.crosshairX, 0.0, 255.0, "%0.2f") then
                                            if buffers.crosshairX[0] > 255.0 then
                                                buffers.crosshairX[0] = 255.0
                                            elseif buffers.crosshairX[0] < 0.0 then
                                                buffers.crosshairX[0] = 0.0
                                            end
                                            preset["Crosshair"]["crosshairSizeX"] = buffers.crosshairX[0]
                                            saveJson("preset")
                                            gotofunc("EditCrosshair")
                                        end
                                        imgui.PopItemWidth()
                                        imgui.PushItemWidth(60)
                                        if imgui.InputFloat(u8"Y", buffers.crosshairY, 0.0, 255.0, "%0.2f") then
                                            if buffers.crosshairY[0] > 255.0 then
                                                buffers.crosshairY[0] = 255.0
                                            elseif buffers.crosshairY[0] < 0.0 then
                                                buffers.crosshairY[0] = 0.0
                                            end
                                            preset["Crosshair"]["crosshairSizeY"] = buffers.crosshairY[0]
                                            saveJson("preset")
                                            gotofunc("EditCrosshair")
                                        end
                                        if imgui.Button(u8"Сбросить", imgui.ImVec2(90, 24)) then
                                            buffers.crosshairX[0] = 64.0
                                            buffers.crosshairY[0] = 64.0
                                            preset["Crosshair"]["crosshairSizeX"] = buffers.crosshairX[0]
                                            preset["Crosshair"]["crosshairSizeY"] = buffers.crosshairY[0]
                                            saveJson("preset")
                                            gotofunc("EditCrosshair")
                                        end
                                        if imgui.Checkbox(u8"Отключить изменение размера прицела при стрельбе", checkboxes.nocrosshaireditsize) then
                                            preset["Crosshair"]["nocrosshaireditsize"] = checkboxes.nocrosshaireditsize[0]
                                            saveJson("preset")
                                            gotofunc("EditCrosshair")
                                        end
                                        imgui.Hint(u8"Не влияет на разброс пуль, отключается только смена размера прицела.")
                                        imgui.PopItemWidth()
                                    elseif navigations.activeTab.gameinterface[0] == 7 then
                                        if imgui.Checkbox(u8"Включить редактор кислорода", checkboxes.EditBreath) then
                                            preset["Breath"]["EditBreath"] = checkboxes.EditBreath[0]
                                            saveJson("preset")
                                            gotofunc("InterfaceElementEditor")
                                        end
        
                                        if preset["Breath"]["EditBreath"] then
                                            if imgui.Checkbox(u8"Включить вечный кислород", checkboxes.eternalBreath) then
                                                preset["Breath"]["eternalBreath"] = checkboxes.eternalBreath[0]
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            if imgui.Checkbox(u8"Отображать обводку полоски кислорода", checkboxes.breathborder) then
                                                preset["Breath"]["breathborder"] = checkboxes.breathborder[0]
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
        
                                            if imgui.DragFloat(u8"##Позиция кислорода X", sliders.posBreathX, 0.2, -660.0, -40.0, u8"Позиция кислорода X: %.2f") then
                                                preset["Breath"]["posBreathX"] = ("%.2f"):format(sliders.posBreathX[0])
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            imgui.SameLine()
                                            if imgui.Button(u8'Сбросить##9', imgui.ImVec2(90, 24)) then
                                                preset["Breath"]["posBreathX"] = -94.0
                                                saveJson("preset")
                                                sliders.posBreathX[0] = preset["Breath"]["posBreathX"]
                                                gotofunc("InterfaceElementEditor")
                                            end
        
                                            if imgui.DragFloat(u8"##Позиция кислорода Y", sliders.posBreathY, 0.2, 0.0, 445.0, u8"Позиция кислорода Y: %.2f") then
                                                preset["Breath"]["posBreathY"] = ("%.2f"):format(sliders.posBreathY[0])
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            imgui.SameLine()
                                            if imgui.Button(u8'Сбросить##10', imgui.ImVec2(90, 24)) then
                                                preset["Breath"]["posBreathY"] = 62.0
                                                saveJson("preset")
                                                sliders.posBreathY[0] = preset["Breath"]["posBreathY"]
                                                gotofunc("InterfaceElementEditor")
                                            end
        
                                            if imgui.DragFloat(u8"##Размер кислорода X", sliders.sizeBreathX, 0.1, 0.01, 150.0, u8"Размер кислорода X: %.2f") then
                                                preset["Breath"]["sizeBreathX"] = ("%.2f"):format(sliders.sizeBreathX[0])
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            imgui.SameLine()
                                            if imgui.Button(u8'Сбросить##11', imgui.ImVec2(90, 24)) then
                                                preset["Breath"]["sizeBreathX"] = 62.0
                                                saveJson("preset")
                                                sliders.sizeBreathX[0] = preset["Breath"]["sizeBreathX"]
                                                gotofunc("InterfaceElementEditor")
                                            end
        
                                        
                                            if imgui.DragFloat(u8"##Размер кислорода Y", sliders.sizeBreathY, 0.1, 0.01, 50.0, u8"Размер кислорода Y: %.2f") then
                                                preset["Breath"]["sizeBreathY"] = ("%.2f"):format(sliders.sizeBreathY[0])
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            imgui.SameLine()
                                            if imgui.Button(u8'Сбросить##12', imgui.ImVec2(90, 24)) then
                                                preset["Breath"]["sizeBreathY"] = 9.0
                                                saveJson("preset")
                                                sliders.sizeBreathY[0] = preset["Breath"]["sizeBreathY"]
                                                gotofunc("InterfaceElementEditor")
                                            end
        
                                            
        
                                        end
                                    
                                    elseif navigations.activeTab.gameinterface[0] == 8 then
                                        if imgui.Checkbox(u8"Включить редактор брони", checkboxes.EditArmor) then
                                            preset["Armor"]["EditArmor"] = checkboxes.EditArmor[0]
                                            saveJson("preset")
                                            gotofunc("InterfaceElementEditor")
                                        end
        
                                        if preset["Armor"]["EditArmor"] then
                                            if imgui.Checkbox(u8"Включить вечную броню", checkboxes.eternalArmor) then
                                                preset["Armor"]["eternalArmor"] = checkboxes.eternalArmor[0]
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            if imgui.Checkbox(u8"Отображать обводку полоски брони", checkboxes.armorborder) then
                                                preset["Armor"]["armorborder"] = checkboxes.armorborder[0]
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
        
                                            if imgui.DragFloat(u8"##Позиция брони X", sliders.posArmorX, 0.2, -660.0, -1.0, u8"Позиция брони X: %.2f") then
                                                preset["Armor"]["posArmorX"] = ("%.2f"):format(sliders.posArmorX[0])
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            imgui.SameLine()
                                            if imgui.Button(u8'Сбросить##13', imgui.ImVec2(90, 24)) then
                                                preset["Armor"]["posArmorX"] = -94.0
                                                saveJson("preset")
                                                sliders.posArmorX[0] = preset["Armor"]["posArmorX"]
                                                gotofunc("InterfaceElementEditor")
                                            end
        
                                            if imgui.DragFloat(u8"##Позиция брони Y", sliders.posArmorY, 0.2, 0.0, 445.0, u8"Позиция брони Y: %.2f") then
                                                preset["Armor"]["posArmorY"] = ("%.2f"):format(sliders.posArmorY[0])
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            imgui.SameLine()
                                            if imgui.Button(u8'Сбросить##14', imgui.ImVec2(90, 24)) then
                                                preset["Armor"]["posArmorY"] = 48.0
                                                saveJson("preset")
                                                sliders.posArmorY[0] = preset["Armor"]["posArmorY"]
                                                gotofunc("InterfaceElementEditor")
                                            end
        
                                            if imgui.DragFloat(u8"##Размер брони X", sliders.sizeArmorX, 0.1, 0.01, 150.0, u8"Размер брони X: %.2f") then
                                                preset["Armor"]["sizeArmorX"] = ("%.2f"):format(sliders.sizeArmorX[0])
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            imgui.SameLine()
                        
                                            if imgui.Button(u8'Сбросить##15', imgui.ImVec2(90, 24)) then
                                                preset["Armor"]["sizeArmorX"] = 62.0
                                                saveJson("preset")
                                                sliders.sizeArmorX[0] = preset["Armor"]["sizeArmorX"]
                                                gotofunc("InterfaceElementEditor")
                                            end
        
                                        
                                            if imgui.DragFloat(u8"##Размер брони Y", sliders.sizeArmorY, 0.1, 0.01, 50.0, u8"Размер брони Y: %.2f") then
                                                preset["Armor"]["sizeArmorY"] = ("%.2f"):format(sliders.sizeArmorY[0])
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            imgui.SameLine()
                                            if imgui.Button(u8'Сбросить##16', imgui.ImVec2(90, 24)) then
                                                preset["Armor"]["sizeArmorY"] = 9.0
                                                saveJson("preset")
                                                sliders.sizeArmorY[0] = preset["Armor"]["sizeArmorY"]
                                                gotofunc("InterfaceElementEditor")
                                            end
        
                                           
                                        end
        
                                    elseif navigations.activeTab.gameinterface[0] == 9 then
                                        if imgui.Checkbox(u8"Включить редактор оружия", checkboxes.EditWeapon) then
                                            preset["Weapon"]["EditWeapon"] = checkboxes.EditWeapon[0]
                                            saveJson("preset")
                                            gotofunc("InterfaceElementEditor")
                                        end
                                        if preset["Weapon"]["EditWeapon"] then
                                            if imgui.DragFloat(u8"##Позиция оружия X", sliders.posWeaponX, 0.2, -530.0, 70.0, u8"Позиция оружия X: %.2f") then
                                                preset["Weapon"]["posWeaponX"] = ("%.2f"):format(sliders.posWeaponX[0])
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            imgui.SameLine()
                                            if imgui.Button(u8'Сбросить##17', imgui.ImVec2(90, 24)) then
                                                preset["Weapon"]["posWeaponX"] = -32.0
                                                saveJson("preset")
                                                sliders.posWeaponX[0] = preset["Weapon"]["posWeaponX"]
                                                gotofunc("InterfaceElementEditor")
                                            end
        
                                            if imgui.DragFloat(u8"##Позиция оружия Y", sliders.posWeaponY, 0.2, 0.0, 400.0, u8"Позиция оружия Y: %.2f") then
                                                preset["Weapon"]["posWeaponY"] = ("%.2f"):format(sliders.posWeaponY[0])
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            imgui.SameLine()
                                            if imgui.Button(u8'Сбросить##18', imgui.ImVec2(90, 24)) then
                                                preset["Weapon"]["posWeaponY"] = 20.0
                                                saveJson("preset")
                                                sliders.posWeaponY[0] = preset["Weapon"]["posWeaponY"]
                                                gotofunc("InterfaceElementEditor")
                                            end
        
                                            if imgui.DragFloat(u8"##Размер оружия X", sliders.sizeWeaponX, 0.1, 0.01, 400.0, u8"Размер оружия X: %.2f") then
                                                preset["Weapon"]["sizeWeaponX"] = ("%.2f"):format(sliders.sizeWeaponX[0])
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            imgui.SameLine()
                                            if imgui.Button(u8'Сбросить##19', imgui.ImVec2(90, 24)) then
                                                preset["Weapon"]["sizeWeaponX"] = 47.0
                                                saveJson("preset")
                                                sliders.sizeWeaponX[0] = preset["Weapon"]["sizeWeaponX"]
                                                gotofunc("InterfaceElementEditor")
                                            end
        
                                            if imgui.DragFloat(u8"##Размер оружия Y", sliders.sizeWeaponY, 0.1, 0.01, 400.0, u8"Размер оружия Y: %.2f") then
                                                preset["Weapon"]["sizeWeaponY"] = ("%.2f"):format(sliders.sizeWeaponY[0])
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            imgui.SameLine()
                                            if imgui.Button(u8'Сбросить##20', imgui.ImVec2(90, 24)) then
                                                preset["Weapon"]["sizeWeaponY"] = 58.0
                                                saveJson("preset")
                                                sliders.sizeWeaponY[0] = preset["Weapon"]["sizeWeaponY"]
                                                gotofunc("InterfaceElementEditor")
                                            end
                                        end
                                    elseif navigations.activeTab.gameinterface[0] == 10 then
                                        if imgui.Checkbox(u8"Включить редактор розыска", checkboxes.EditWanted) then
                                            preset["Wanted"]["EditWanted"] = checkboxes.EditWanted[0]
                                            saveJson("preset")
                                            gotofunc("InterfaceElementEditor")
                                        end
                                        if preset["Wanted"]["EditWanted"] then
                                            if imgui.Checkbox(u8"Включить вечный розыск", checkboxes.eternalwanted) then
                                                preset["Wanted"]["eternalwanted"] = checkboxes.eternalwanted[0]
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            if imgui.DragFloat(u8"##Интервал", sliders.spaceWanted, 0.1, -50.0, 50.0, u8"Интервал: %.2f") then
                                                preset["Wanted"]["spaceWanted"] = ("%.2f"):format(sliders.spaceWanted[0])
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            imgui.SameLine()
                                            if imgui.Button(u8'Сбросить##интервал', imgui.ImVec2(90, 24)) then
                                                preset["Wanted"]["spaceWanted"] = 18.0
                                                saveJson("preset")
                                                sliders.spaceWanted[0] = preset["Wanted"]["spaceWanted"]
                                                gotofunc("InterfaceElementEditor")
                                            end
        
                                            if imgui.DragFloat(u8"##Позиция розыска X", sliders.posWantedX, 0.2, -530.0, 70.0, u8"Позиция розыска X: %.2f") then
                                                preset["Wanted"]["posWantedX"] = ("%.2f"):format(sliders.posWantedX[0])
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            imgui.SameLine()
                                            if imgui.Button(u8'Сбросить##21', imgui.ImVec2(90, 24)) then
                                                preset["Wanted"]["posWantedX"]  = -29.0
                                                saveJson("preset")
                                                sliders.posWantedX[0] = preset["Wanted"]["posWantedX"]
                                                gotofunc("InterfaceElementEditor")
                                            end
        
                                            if imgui.DragFloat(u8"##Позиция розыска Y", sliders.posWantedY, 0.2, 15.0, 440.0, u8"Позиция розыска Y: %.2f") then
                                                preset["Wanted"]["posWantedY"] = ("%.2f"):format(sliders.posWantedY[0])
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            imgui.SameLine()
                                            if imgui.Button(u8'Сбросить##22', imgui.ImVec2(90, 24)) then
                                                preset["Wanted"]["posWantedY"] = 114.0
                                                saveJson("preset")
                                                sliders.posWantedY[0] = preset["Wanted"]["posWantedY"]
                                                gotofunc("InterfaceElementEditor")
                                            end
        
                                            if imgui.DragFloat(u8"##Размер розыска X", sliders.sizeWantedX, 0.01, 0.01, 1.0, u8"Размер розыска X: %.2f") then
                                                preset["Wanted"]["sizeWantedX"] = ("%.2f"):format(sliders.sizeWantedX[0])
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            imgui.SameLine()
                                            if imgui.Button(u8'Сбросить##23', imgui.ImVec2(90, 24)) then
                                                preset["Wanted"]["sizeWantedX"] = 0.60
                                                saveJson("preset")
                                                sliders.sizeWantedX[0] = preset["Wanted"]["sizeWantedX"]
                                                gotofunc("InterfaceElementEditor")
                                            end
        
                                            if imgui.DragFloat(u8"##Размер розыска Y", sliders.sizeWantedY, 0.01, 0.01, 1.5, u8"Размер розыска Y: %.2f") then
                                                preset["Wanted"]["sizeWantedY"] = ("%.2f"):format(sliders.sizeWantedY[0])
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            imgui.SameLine()
                                            if imgui.Button(u8'Сбросить##24', imgui.ImVec2(90, 24)) then
                                                preset["Wanted"]["sizeWantedY"] = 1.21
                                                saveJson("preset")
                                                sliders.sizeWantedY[0] = preset["Wanted"]["sizeWantedY"]
                                                gotofunc("InterfaceElementEditor")
                                            end
        
                                        end
                                    elseif navigations.activeTab.gameinterface[0] == 11 then
                                        if imgui.Checkbox(u8"Включить редактор часов", checkboxes.EditClock) then
                                            preset["Clock"]["EditClock"] = checkboxes.EditClock[0]
                                            saveJson("preset")
                                            gotofunc("InterfaceElementEditor")
                                        end
                                        if preset["Clock"]["EditClock"] then
                                            if imgui.Checkbox(u8"Включить отображение часов из одиночной игры", checkboxes.DrawClock) then
                                                preset["Clock"]["DrawClock"] = checkboxes.DrawClock[0]
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            imgui.PushItemWidth(180)
                                            if imgui.Combo(u8"Стиль шрифта часов", fontstyleclockvar, fontstylechar, #fontstyletext) then
                                                preset["Clock"]["fontstyleclock"] = fontstyleclockvar[0]
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            if imgui.Combo(u8"Толщина обводки шрифта часов", fontoutlineclockvar, fontoutlineclockchar, #fontmoneybordertext) then
                                                preset["Clock"]["fontoutlineclock"] = fontoutlineclockvar[0]
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            imgui.PopItemWidth()
                                            if imgui.DragFloat(u8"##Позиция часов X", sliders.posClockX, 0.2, -580.0, -0.0, u8"Позиция часов X: %.2f") then
                                                preset["Clock"]["posClockX"] = ("%.2f"):format(sliders.posClockX[0])
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            imgui.SameLine()
                                            if imgui.Button(u8'Сбросить##25', imgui.ImVec2(90, 24)) then
                                                preset["Clock"]["posClockX"] = -32.0
                                                saveJson("preset")
                                                sliders.posClockX[0] = preset["Clock"]["posClockX"]
                                                gotofunc("InterfaceElementEditor")
                                            end
        
                                            if imgui.DragFloat(u8"##Позиция часов Y", sliders.posClockY, 0.2, 0.0, 427.0, u8"Позиция часов Y: %.2f") then
                                                preset["Clock"]["posClockY"] = ("%.2f"):format(sliders.posClockY[0])
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            imgui.SameLine()
                                            if imgui.Button(u8'Сбросить##26', imgui.ImVec2(90, 24)) then
                                                preset["Clock"]["posClockY"] = 22.0
                                                saveJson("preset")
                                                sliders.posClockY[0] = preset["Clock"]["posClockY"]
                                                gotofunc("InterfaceElementEditor")
                                            end
        
                                            if imgui.DragFloat(u8"##Размер часов X", sliders.sizeClockX, 0.01, 0.0, 3.0, u8"Размер часов X: %.2f") then
                                                preset["Clock"]["sizeClockX"] = ("%.2f"):format(sliders.sizeClockX[0])
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            imgui.SameLine()
                                            if imgui.Button(u8'Сбросить##27', imgui.ImVec2(90, 24)) then
                                                preset["Clock"]["sizeClockX"] = 0.55
                                                saveJson("preset")
                                                sliders.sizeClockX[0] = preset["Clock"]["sizeClockX"]
                                                gotofunc("InterfaceElementEditor")
                                            end
        
                                            if imgui.DragFloat(u8"##Размер часов Y", sliders.sizeClockY, 0.01, 0.0, 3.0, u8"Размер часов Y: %.2f") then
                                                preset["Clock"]["sizeClockY"] = ("%.2f"):format(sliders.sizeClockY[0])
                                                saveJson("preset")
                                                gotofunc("InterfaceElementEditor")
                                            end
                                            imgui.SameLine()
                                            if imgui.Button(u8'Сбросить##28', imgui.ImVec2(90, 24)) then
                                                preset["Clock"]["sizeClockY"] = 1.1
                                                saveJson("preset")
                                                sliders.sizeClockY[0] = preset["Clock"]["sizeClockY"]
                                                gotofunc("InterfaceElementEditor")
                                            end
        
                                        end
                                    end
                                imgui.EndChild()
                            elseif navigations.current_elemets == 2 then
                                imgui.PushStyleColor(imgui.Col.Border, ini.borderchild.draw and imgui.GetStyle().Colors[imgui.Col.PlotHistogram] or imgui.ImVec4(0,0,0,0)) -- сюда
                                imgui.BeginChild("##rightmenugg", imgui.ImVec2(imgui.GetWindowSize().x - 45, imgui.GetWindowSize().y - 118), true)
                                imgui.PopStyleColor()
                                if imgui.Checkbox(u8"Включить функцию", checkboxes.recolorer) then
                                    preset["Recolorer"]["Recolorer"] = checkboxes.recolorer[0]
                                    saveJson("preset")
                                    gotofunc("Recolorer")
                                end
                                if preset["Recolorer"]["Recolorer"] then
                                    if imgui.ColorEdit3(u8"##цветХП", icolors.RECOLORER_HEALTH, imgui.ColorEditFlags.AlphaBar + imgui.ColorEditFlags.NoInputs) then
                                        local r, g, b = tonumber(("%.3f"):format(icolors.RECOLORER_HEALTH[0])), tonumber(("%.3f"):format(icolors.RECOLORER_HEALTH[1])), tonumber(("%.3f"):format(icolors.RECOLORER_HEALTH[2]))
                                        preset["Recolorer"]["Health"] = join_argb(255, r * 255, g * 255, b * 255)
                                        saveJson("preset")
                                        gotofunc("Recolorer")
                                    end
                                    imgui.SameLine() imgui.Text(u8"Цвет полоски здоровья")
                                    if imgui.ColorEdit3(u8"##Цвет полоски брони", icolors.RECOLORER_ARMOUR, imgui.ColorEditFlags.AlphaBar + imgui.ColorEditFlags.NoInputs) then
                                        local r, g, b = tonumber(("%.3f"):format(icolors.RECOLORER_ARMOUR[0])), tonumber(("%.3f"):format(icolors.RECOLORER_ARMOUR[1])), tonumber(("%.3f"):format(icolors.RECOLORER_ARMOUR[2]))
                                        preset["Recolorer"]["Armor"] = join_argb(255, r * 255, g * 255, b * 255)
                                        saveJson("preset")
                                        gotofunc("Recolorer")
                                    end
                                    imgui.SameLine() imgui.Text(u8"Цвет полоски брони") 
                                    if imgui.ColorEdit3(u8"##Цвет денег", icolors.RECOLORER_MONEY, imgui.ColorEditFlags.AlphaBar + imgui.ColorEditFlags.NoInputs) then
                                        local r, g, b = tonumber(("%.3f"):format(icolors.RECOLORER_MONEY[0])), tonumber(("%.3f"):format(icolors.RECOLORER_MONEY[1])), tonumber(("%.3f"):format(icolors.RECOLORER_MONEY[2]))
                                        preset["Recolorer"]["Money"] = join_argb(255, r * 255, g * 255, b * 255)
                                        saveJson("preset")
                                        gotofunc("Recolorer")
                                    end
                                    imgui.SameLine() imgui.Text(u8"Цвет денег") 
                                    if imgui.ColorEdit3(u8"##Цвет звезд", icolors.RECOLORER_STARS, imgui.ColorEditFlags.AlphaBar + imgui.ColorEditFlags.NoInputs) then
                                        local r, g, b = tonumber(("%.3f"):format(icolors.RECOLORER_STARS[0])), tonumber(("%.3f"):format(icolors.RECOLORER_STARS[1])), tonumber(("%.3f"):format(icolors.RECOLORER_STARS[2]))
                                        preset["Recolorer"]["Stars"] = join_argb(255, r * 255, g * 255, b * 255)
                                        saveJson("preset")
                                        gotofunc("Recolorer")
                                    end
                                    imgui.SameLine() imgui.Text(u8"Цвет звезд") 
                                    if imgui.ColorEdit3(u8"##Цвет патронов", icolors.RECOLORER_PATRONS, imgui.ColorEditFlags.AlphaBar + imgui.ColorEditFlags.NoInputs) then
                                        local r, g, b = tonumber(("%.3f"):format(icolors.RECOLORER_PATRONS[0])), tonumber(("%.3f"):format(icolors.RECOLORER_PATRONS[1])), tonumber(("%.3f"):format(icolors.RECOLORER_PATRONS[2]))
                                        preset["Recolorer"]["Patrons"] = join_argb(255, r * 255, g * 255, b * 255)
                                        saveJson("preset")
                                        gotofunc("Recolorer")
                                    end
                                    imgui.SameLine() imgui.Text(u8"Цвет кол-ва патронов")
                                    if imgui.ColorEdit3(u8"##Цвет хп игроков", icolors.RECOLORER_PLAYERHEALTH, imgui.ColorEditFlags.AlphaBar + imgui.ColorEditFlags.NoInputs) then
                                        local r, g, b = tonumber(("%.3f"):format(icolors.RECOLORER_PLAYERHEALTH[0])), tonumber(("%.3f"):format(icolors.RECOLORER_PLAYERHEALTH[1])), tonumber(("%.3f"):format(icolors.RECOLORER_PLAYERHEALTH[2]))
                                        preset["Recolorer"]["PlayerHealth"] = join_argb(255, r * 255, g * 255, b * 255)
                                        saveJson("preset")
                                        gotofunc("Recolorer")
                                    end
                                    imgui.SameLine() imgui.Text(u8"Цвет полоски хп игроков")
                                    if imgui.ColorEdit3(u8"##Цвет хп игроков фон", icolors.RECOLORER_PLAYERHEALTH2, imgui.ColorEditFlags.AlphaBar + imgui.ColorEditFlags.NoInputs) then
                                        local r, g, b = tonumber(("%.3f"):format(icolors.RECOLORER_PLAYERHEALTH2[0])), tonumber(("%.3f"):format(icolors.RECOLORER_PLAYERHEALTH2[1])), tonumber(("%.3f"):format(icolors.RECOLORER_PLAYERHEALTH2[2]))
                                        preset["Recolorer"]["PlayerHealth2"] = join_argb(255, r * 255, g * 255, b * 255)
                                        saveJson("preset")
                                        gotofunc("Recolorer")
                                    end
                                    imgui.SameLine() imgui.Text(u8"Цвет полоски хп игроков фон")
                                    if imgui.ColorEdit3(u8"##Цвет брони игроков", icolors.RECOLORER_PLAYERARMOR, imgui.ColorEditFlags.AlphaBar + imgui.ColorEditFlags.NoInputs) then
                                        local r, g, b = tonumber(("%.3f"):format(icolors.RECOLORER_PLAYERARMOR[0])), tonumber(("%.3f"):format(icolors.RECOLORER_PLAYERARMOR[1])), tonumber(("%.3f"):format(icolors.RECOLORER_PLAYERARMOR[2]))
                                        preset["Recolorer"]["PlayerArmor"] = join_argb(255, r * 255, g * 255, b * 255)
                                        saveJson("preset")
                                        gotofunc("Recolorer")
                                    end
                                    imgui.SameLine() imgui.Text(u8"Цвет полоски брони игроков")
                                    if imgui.ColorEdit3(u8"##Цвет брони игроков фон", icolors.RECOLORER_PLAYERARMOR2, imgui.ColorEditFlags.AlphaBar + imgui.ColorEditFlags.NoInputs) then
                                        local r, g, b = tonumber(("%.3f"):format(icolors.RECOLORER_PLAYERARMOR2[0])), tonumber(("%.3f"):format(icolors.RECOLORER_PLAYERARMOR2[1])), tonumber(("%.3f"):format(icolors.RECOLORER_PLAYERARMOR2[2]))
                                        preset["Recolorer"]["PlayerArmor2"] = join_argb(255, r * 255, g * 255, b * 255)
                                        saveJson("preset")
                                        gotofunc("Recolorer")
                                    end
                                    imgui.SameLine() imgui.Text(u8"Цвет полоски брони игроков фон")
                                end
                                imgui.EndChild()
                            elseif navigations.current_elemets == 3 then
                                imgui.PushStyleColor(imgui.Col.Border, ini.borderchild.draw and imgui.GetStyle().Colors[imgui.Col.PlotHistogram] or imgui.ImVec4(0,0,0,0)) -- сюда
                                imgui.BeginChild("##rightmenugg", imgui.ImVec2(imgui.GetWindowSize().x - 45, imgui.GetWindowSize().y - 118), true)
                                imgui.PopStyleColor()
                                --imgui.MainBox("Индикатор хп", imgui.ImVec2(450,280), 0)
                                       local col1 = imgui.ImVec4(ini.BeginColor.r, ini.BeginColor.g, ini.BeginColor.b, ini.BeginColor.a)
                                        local col2 = imgui.ImVec4(ini.ColorText.r, ini.ColorText.g, ini.ColorText.b, ini.ColorText.a)
                                        imgui.PushFont(fonts[22])
                                        imgui.PushStyleColor(imgui.Col.Text, col1)
                                        imgui.Text(u8"Индикатор хп")
                                        imgui.PopStyleColor()
                                        imgui.PopFont()
                                        imgui.Spacing()
                                        imgui.PushStyleColor(imgui.Col.Text, col2)
                                        if imgui.Checkbox(u8"Включить индикатор", checkboxes.hphud) then
                                            preset["HPHud"]["Status"] = checkboxes.hphud[0]
                                            saveJson("preset")
                                        end
                                        if preset["HPHud"]["Status"] then
                                            if imgui.Checkbox(u8"Включить надпись HP", checkboxes.hpt) then
                                                preset["HPHud"]["hptext"] = checkboxes.hpt[0]
                                                saveJson("preset")
                                            end
                                            imgui.PushItemWidth(330)
                                            if imgui.DragFloat(u8"##Положение индикатора: X", sliders.hpposX, 0.2, 0.0, 625.0, u8"Положение X: %.2f") then
                                                preset["HPHud"]["posX"] = ("%.2f"):format(sliders.hpposX[0])
                                                saveJson("preset")
                                            end imgui.SameLine()
                                            if imgui.Button(u8"Сбросить##hpposx", imgui.ImVec2(90, 24)) then
                                                preset["HPHud"]["posX"] = 609.70
                                                saveJson("preset")
                                                sliders.hpposX[0] = 609.70
                                            end
                                            if imgui.DragFloat(u8"##Положение индикатора: Y", sliders.hpposY, 0.2, 0.0, 440.0, u8"Положение Y: %.2f") then
                                                preset["HPHud"]["posY"]  = ("%.2f"):format(sliders.hpposY[0])
                                                saveJson("preset")
                                            end imgui.SameLine()
                                            if imgui.Button(u8"Сбросить##hpposy", imgui.ImVec2(90, 24)) then
                                                preset["HPHud"]["posY"] = 66.0
                                                saveJson("preset")
                                                sliders.hpposY[0] = 66.0
                                            end
                                            if imgui.DragFloat(u8"##Размер индикатора ХП: X", sliders.hpSizeX, 0.01, 0.0, 440.0, u8"Размер X: %.2f") then
                                                preset["HPHud"]["sizeX"] = ("%.2f"):format(sliders.hpSizeX[0])
                                                saveJson("preset")
                                            end imgui.SameLine()
                                            if imgui.Button(u8"Сбросить##hpSizeX", imgui.ImVec2(90, 24)) then
                                                preset["HPHud"]["sizeX"] = 0.25
                                                saveJson("preset")
                                                sliders.hpSizeX[0] = 0.25
                                            end
                                            if imgui.DragFloat(u8"##Размер индикатора ХП: Y", sliders.hpSizeY, 0.01, 0.0, 440.0, u8"Размер Y: %.2f") then
                                                preset["HPHud"]["sizeY"] = ("%.2f"):format(sliders.hpSizeY[0])
                                                saveJson("preset")
                                            end imgui.SameLine()
                                            if imgui.Button(u8"Сбросить##hpSizeY", imgui.ImVec2(90, 24)) then
                                                preset["HPHud"]["sizeY"] = 1.00
                                                saveJson("preset")
                                                sliders.hpSizeY[0] = 1.00
                                            end
                                            imgui.PopItemWidth()
                                            imgui.PushItemWidth(180)
                                            if imgui.Combo(u8"Стиль шрифта##hp", fontstylehpvar, fontstylechar, #fontstyletext) then
                                                preset["HPHud"]["fonts"] = fontstylehpvar[0]
                                                saveJson("preset")
                                            end
                                            imgui.PopItemWidth()
                                            
                                            imgui.Text(u8"Цвет индикатора:") imgui.SameLine() if imgui.ColorEdit4(u8"##Цвет индикатора##hp", icolors.IndicatorHP_color, imgui.ColorEditFlags.NoInputs) then
                                                local r, g, b, a = tonumber(("%.3f"):format(icolors.IndicatorHP_color[0])), tonumber(("%.3f"):format(icolors.IndicatorHP_color[1])), tonumber(("%.3f"):format(icolors.IndicatorHP_color[2]))
                                                preset["HPHud"]["Color"] = join_argb(255, r * 255, g * 255, b * 255)
                                                saveJson("preset")
                                            end
    
    
                                            
                                        end
                                            

                                        imgui.PopStyleColor()
                                    --imgui.EndChild()

                                    

                                
                                imgui.NewLine()

                                --imgui.MainBox("Индикатор брони", imgui.ImVec2(450,280), 0)
                                   local col1 = imgui.ImVec4(ini.BeginColor.r, ini.BeginColor.g, ini.BeginColor.b, ini.BeginColor.a)
                                    local col2 = imgui.ImVec4(ini.ColorText.r, ini.ColorText.g, ini.ColorText.b, ini.ColorText.a)
                                    imgui.PushFont(fonts[22])
                                    imgui.PushStyleColor(imgui.Col.Text, col1)
                                    imgui.Text(u8"Индикатор брони")
                                    imgui.PopStyleColor()
                                    imgui.PopFont()
                                    imgui.Spacing()
                                    imgui.PushStyleColor(imgui.Col.Text, col2)
                                    if imgui.Checkbox(u8"Включить индикатор##брони", checkboxes.armorhud) then
                                        preset["ArmorHud"]["Status"] = checkboxes.armorhud[0]
                                        saveJson("preset")
                                    end
                                    if preset["ArmorHud"]["Status"] then
                                        if imgui.Checkbox(u8"Включить надпись AR", checkboxes.armortext) then
                                            preset["ArmorHud"]["armortext"] = checkboxes.armortext[0]
                                            saveJson("preset")
                                        end
                                        imgui.PushItemWidth(330)
                                        if imgui.DragFloat(u8"##Положение индикатора: X##arm", sliders.armorhudPosX, 0.2, 0.0, 625.0, u8"Положение X: %.2f") then
                                            preset["ArmorHud"]["posX"] = ("%.2f"):format(sliders.armorhudPosX[0])
                                            saveJson("preset")
                                        end imgui.SameLine()
                                        if imgui.Button(u8"Сбросить##hpposx", imgui.ImVec2(90, 24)) then
                                            preset["ArmorHud"]["posX"] = 609.70
                                            saveJson("preset")
                                            sliders.armorhudPosX[0] = 609.70
                                        end
                                        if imgui.DragFloat(u8"##Положение индикатора: Y##arm", sliders.armorhudPosY, 0.2, 0.0, 440.0, u8"Положение Y: %.2f") then
                                            preset["ArmorHud"]["posY"] = ("%.2f"):format(sliders.armorhudPosY[0])
                                            saveJson("preset")
                                        end imgui.SameLine()
                                        if imgui.Button(u8"Сбросить##armorhudPosY", imgui.ImVec2(90, 24)) then
                                            preset["ArmorHud"]["posY"] = 44.30
                                            saveJson("preset")
                                            sliders.armorhudPosY[0] = 44.30
                                        end
                                        if imgui.DragFloat(u8"##Размер индикатора: X##arm", sliders.armorhudSizeX, 0.01, 0.0, 440.0, u8"Размер X: %.2f") then
                                            preset["ArmorHud"]["sizeX"] = ("%.2f"):format(sliders.armorhudSizeX[0])
                                            saveJson("preset")
                                        end imgui.SameLine()
                                        if imgui.Button(u8"Сбросить##armSizeX", imgui.ImVec2(90, 24)) then
                                            preset["ArmorHud"]["sizeX"] = 0.25
                                            saveJson("preset")
                                            sliders.armorhudSizeX[0] = 0.25
                                        end
                                        if imgui.DragFloat(u8"##Размер индикатора: Y##arm", sliders.armorhudSizeY, 0.01, 0.0, 440.0, u8"Размер Y: %.2f") then
                                            preset["ArmorHud"]["sizeY"] = ("%.2f"):format(sliders.armorhudSizeY[0])
                                            saveJson("preset")
                                        end imgui.SameLine()
                                        if imgui.Button(u8"Сбросить##hpSizeY", imgui.ImVec2(90, 24)) then
                                            preset["ArmorHud"]["sizeY"] = 1.00
                                            saveJson("preset")
                                            sliders.armorhudSizeY[0] = 1.00
                                        end
                                        imgui.PopItemWidth()
                                        imgui.PushItemWidth(180)
                                        if imgui.Combo(u8"Стиль шрифта##arm", fontstylearmvar, fontstylechar, #fontstyletext) then
                                            preset["ArmorHud"]["fonts"] = fontstylearmvar[0]
                                            saveJson("preset")
                                        end
                                        imgui.PopItemWidth()
                                        
                                        imgui.Text(u8"Цвет индикатора:") imgui.SameLine() if imgui.ColorEdit4(u8"##Цвет индикатора##arm", icolors.IndicatorARMOR_color, imgui.ColorEditFlags.NoInputs) then
                                            local r, g, b, a = tonumber(("%.3f"):format(icolors.IndicatorARMOR_color[0])), tonumber(("%.3f"):format(icolors.IndicatorARMOR_color[1])), tonumber(("%.3f"):format(icolors.IndicatorARMOR_color[2]))
                                            preset["ArmorHud"]["Color"]= join_argb(255, r * 255, g * 255, b * 255)
                                            saveJson("preset")
                                        end


                                        
                                    end
                                        

                                    imgui.PopStyleColor()
                                --imgui.EndChild()

                                imgui.EndChild()
                            elseif navigations.current_elemets == 4 then
                                imgui.PushStyleColor(imgui.Col.Border, ini.borderchild.draw and imgui.GetStyle().Colors[imgui.Col.PlotHistogram] or imgui.ImVec4(0,0,0,0)) -- сюда
                                imgui.BeginChild("##rightmenugg", imgui.ImVec2(imgui.GetWindowSize().x - 45, imgui.GetWindowSize().y - 118), true)
                                imgui.PopStyleColor()
                                    drawFileSelection()
                                    imgui.SameLine()
                                    imgui.SetCursorPosX(imgui.GetCursorPos().x+40)
                                    imgui.MainBox("Создать новый", imgui.ImVec2(250,180), 0)
                                       local col1 = imgui.ImVec4(ini.BeginColor.r, ini.BeginColor.g, ini.BeginColor.b, ini.BeginColor.a)
                                        local col2 = imgui.ImVec4(ini.ColorText.r, ini.ColorText.g, ini.ColorText.b, ini.ColorText.a)
                                        imgui.PushFont(fonts[22])
                                        imgui.PushStyleColor(imgui.Col.Text, col1)
                                        imgui.Text(u8"Создать пресет")
                                        imgui.PopStyleColor()
                                        imgui.PopFont()
                                        imgui.Spacing()
                                        imgui.PushStyleColor(imgui.Col.Text, col2)
                                            imgui.PushItemWidth(120)
                                            imgui.Text(u8"Название:")
                                            imgui.SameLine()
                                            imgui.InputText(u8'##Введите название пресета:', buffers.IEpresetName, ffi.sizeof(buffers.IEpresetName))
                                            imgui.PopItemWidth()
  
                                            if imgui.Button(u8"Создать", imgui.ImVec2(88, 24)) then
                                                if u8:decode(ffi.string(buffers.IEpresetName)) ~= nil and u8:decode(ffi.string(buffers.IEpresetName)) ~= "" then
                                                    txtFiles = {}
                                                    if not doesFileExist(getWorkingDirectory().."\\GameTweaker\\IE-presets\\"..u8:decode(ffi.string(buffers.IEpresetName))..".json") then
                                                        local file = io.open(getWorkingDirectory().."\\GameTweaker\\IE-presets\\"..u8:decode(ffi.string(buffers.IEpresetName))..".json", "a+") -- открываем и создаем файл
                                                        file:close() -- закрываем, это если не будет файла то он создатся. Да да это гениально!
                                                        imgui.Notify(script_name.."{FFFFFF} Файл: {dc4747}"..u8:decode(ffi.string(buffers.IEpresetName))..".json {FFFFFF}Успешно создан!", 3000)
                
                                                        local file = io.open(getWorkingDirectory().."\\GameTweaker\\IE-presets\\"..u8:decode(ffi.string(buffers.IEpresetName))..".json", "w")
                                            
                                                        file:write(formatterJson(IEPresets))
                                                        file:flush() -- Сохраняем
                                                        file:close() -- Закрываем
                                                        buffers.IEpresetName = new.char[128]()
                                                        txtFilesInCurrentDirectory = getTxtFilesInDirectory(getGameDirectory().."\\moonloader\\GameTweaker\\IE-presets")  -- Получение списка файлов
                                                    else
                                                        imgui.Notify("Файл с таким названием уже существует", 3000)
                                                        buffers.IEpresetName = new.char[128]()
                                                    end
                                                end
                                            end
                                            

                                        imgui.PopStyleColor()
                                    imgui.EndChild()

                                    
                                imgui.EndChild()
                            elseif navigations.current_elemets == 5 then
                                imgui.PushStyleColor(imgui.Col.Border, ini.borderchild.draw and imgui.GetStyle().Colors[imgui.Col.PlotHistogram] or imgui.ImVec4(0,0,0,0)) -- сюда
                                imgui.BeginChild("##rightmenugg", imgui.ImVec2(imgui.GetWindowSize().x - 45, imgui.GetWindowSize().y - 118), true)
                                imgui.PopStyleColor()
                                    if imgui.Checkbox(u8"Скрыть чат", checkboxes.showchat) then
                                        preset["Other"]["showchat"] = checkboxes.showchat[0]
                                        saveJson("preset")
                                        gotofunc("ShowCHAT")
                                    end
                                    if imgui.Checkbox(u8"Скрыть худ", checkboxes.showhud) then
                                        preset["Other"]["showhud"] = checkboxes.showhud[0]
                                        saveJson("preset")
                                        gotofunc("ShowHUD")
                                    end
                                    
                                    if imgui.Checkbox(u8"Таргет на игроках", checkboxes.targetblip) then
                                        preset["Other"]["targetblip"] = checkboxes.targetblip[0]
                                        saveJson("preset")
                                        gotofunc("TargetBlip")
                                    end
                                    imgui.Hint(u8"Включает / выключает треугольник над игроками когда вы в них целитесь", 0.3)
                                imgui.EndChild()
                            end
                        
                    
                    elseif navigations.activeTab.home[0] == 7 then

                        imgui.SetCursorPos(imgui.ImVec2(imgui.GetWindowSize().x / 90, imgui.GetCursorPosY() + 8))
                        imgui.PushFont(fonts[50])
                        imgui.TextColored(imgui.ImVec4(ini.BeginColor.r, ini.BeginColor.g, ini.BeginColor.b, ini.BeginColor.a), u8"COMMANDS")
                        imgui.PopFont()
                        imgui.PushStyleColor(imgui.Col.Border, ini.borderchild.draw and imgui.GetStyle().Colors[imgui.Col.PlotHistogram] or imgui.ImVec4(0,0,0,0)) -- сюда
                       --imgui.SetCursorPos(imgui.ImVec2(imgui.GetCursorPosX() - 1, imgui.GetCursorPosY() - 8))
                        imgui.BeginChild("##rightmenugg", imgui.ImVec2(imgui.GetWindowSize().x - 30, imgui.GetWindowSize().y - 85), true)
                            imgui.PopStyleColor(1)
                            imgui.SetCursorPosX(10)
                            imgui.PushItemWidth(140)
                            for k, v in orderedPairs(imguiInputsCmdEditor) do

                                if imgui.InputText(k, v.var, sizeof(v.var)) then
                                        local cmd = string.lower(str(v.var))
                                        ini.commands[v.cfg] = cmd
                                        save()
                                end
                                    
                            end
                            imgui.PopItemWidth()
                        imgui.EndChild()

                    elseif navigations.activeTab.home[0] == 8 then
                        imgui.SetCursorPos(imgui.ImVec2(imgui.GetWindowSize().x / 90, imgui.GetCursorPosY() + 8))
                        imgui.PushFont(fonts[50])
                        imgui.TextColored(imgui.ImVec4(ini.BeginColor.r, ini.BeginColor.g, ini.BeginColor.b, ini.BeginColor.a), u8"DESIGN")
                        imgui.PopFont()
                        imgui.PushStyleColor(imgui.Col.Border, ini.borderchild.draw and imgui.GetStyle().Colors[imgui.Col.PlotHistogram] or imgui.ImVec4(0,0,0,0)) -- сюда
                        --imgui.SetCursorPos(imgui.ImVec2(imgui.GetCursorPosX() - 1, imgui.GetCursorPosY() - 8))
                        imgui.BeginChild("##rightmenugg", imgui.ImVec2(imgui.GetWindowSize().x - 30, imgui.GetWindowSize().y - 85), true)
                        imgui.PopStyleColor(1)
                            

                            
                            imgui.MainBox("цвета основного меню", imgui.ImVec2(280,350), 0)
                                local col1 = imgui.ImVec4(ini.BeginColor.r, ini.BeginColor.g, ini.BeginColor.b, ini.BeginColor.a)
                                local col2 = imgui.ImVec4(ini.ColorText.r, ini.ColorText.g, ini.ColorText.b, ini.ColorText.a)
                                imgui.PushFont(fonts[35])
                                imgui.PushStyleColor(imgui.Col.Text, col1)
                                imgui.Text(u8"Основное меню")
                                imgui.PopStyleColor()
                                imgui.PopFont()
                                imgui.Spacing()
                                imgui.PushStyleColor(imgui.Col.Text, col2)
                                imgui.Text(u8"Фоновый цвет:") imgui.SameLine()
                                imgui.SetCursorPosX(240)
                                if imgui.ColorEdit4("##WindowBG", icolors.WindowBG,  imgui.ColorEditFlags.AlphaBar + imgui.ColorEditFlags.NoInputs) then
                                    ini.WindowBG.r, ini.WindowBG.g, ini.WindowBG.b, ini.WindowBG.a = tonumber(("%.3f"):format(icolors.WindowBG[0])), tonumber(("%.3f"):format(icolors.WindowBG[1])), tonumber(("%.3f"):format(icolors.WindowBG[2])), tonumber(("%.3f"):format(icolors.WindowBG[3]))
                                    save()
                                    SwitchTheStyle("change")
                                end
                                imgui.Text(u8"Основной цвет:") imgui.SameLine()
                                imgui.SetCursorPosX(240)
                                if imgui.ColorEdit4("##BaseColor", icolors.BaseColor,  imgui.ColorEditFlags.AlphaBar + imgui.ColorEditFlags.NoInputs) then
                                    ini.BaseColor.r, ini.BaseColor.g, ini.BaseColor.b, ini.BaseColor.a = tonumber(("%.3f"):format(icolors.BaseColor[0])), tonumber(("%.3f"):format(icolors.BaseColor[1])), tonumber(("%.3f"):format(icolors.BaseColor[2])), tonumber(("%.3f"):format(icolors.BaseColor[3]))
                                    save()
                                    SwitchTheStyle("change")
                                end
                
                                
                                imgui.Text(u8"Цвет верха:") imgui.SameLine()
                                imgui.SetCursorPosX(240)
                                if imgui.ColorEdit4("##ColorTop", icolors.ColorTop,  imgui.ColorEditFlags.AlphaBar + imgui.ColorEditFlags.NoInputs) then
                                    ini.ColorTop.r, ini.ColorTop.g, ini.ColorTop.b, ini.ColorTop.a = tonumber(("%.3f"):format(icolors.ColorTop[0])), tonumber(("%.3f"):format(icolors.ColorTop[1])), tonumber(("%.3f"):format(icolors.ColorTop[2])), tonumber(("%.3f"):format(icolors.ColorTop[3]))
                                    save()
                                    SwitchTheStyle("change")
                                end
                                imgui.Text(u8"Цвет текста:") imgui.SameLine()
                                imgui.SetCursorPosX(240)
                                if imgui.ColorEdit4("##ColorText", icolors.ColorText, imgui.ColorEditFlags.AlphaBar + imgui.ColorEditFlags.NoInputs) then
                                    ini.ColorText.r, ini.ColorText.g, ini.ColorText.b, ini.ColorText.a = tonumber(("%.3f"):format(icolors.ColorText[0])), tonumber(("%.3f"):format(icolors.ColorText[1])), tonumber(("%.3f"):format(icolors.ColorText[2])), tonumber(("%.3f"):format(icolors.ColorText[3]))
                                    save()
                                    SwitchTheStyle("change")
                                end
                                imgui.Text(u8"Цвет логотипа:") imgui.SameLine()
                                imgui.SetCursorPosX(240)
                                if imgui.ColorEdit4("##LogoColor", icolors.LogoColor, imgui.ColorEditFlags.AlphaBar + imgui.ColorEditFlags.NoInputs) then
                                    ini.logocolor.r, ini.logocolor.g, ini.logocolor.b, ini.logocolor.a = tonumber(("%.3f"):format(icolors.LogoColor[0])), tonumber(("%.3f"):format(icolors.LogoColor[1])), tonumber(("%.3f"):format(icolors.LogoColor[2])), tonumber(("%.3f"):format(icolors.LogoColor[3]))
                                    save()
                                    SwitchTheStyle("change")
                                end
                                imgui.Text(u8"Цвет заголовков:") imgui.SameLine()
                                imgui.SetCursorPosX(240)
                                if imgui.ColorEdit4("##BeginColor", icolors.BeginColor, imgui.ColorEditFlags.AlphaBar + imgui.ColorEditFlags.NoInputs) then
                                    ini.BeginColor.r, ini.BeginColor.g, ini.BeginColor.b, ini.BeginColor.a = tonumber(("%.3f"):format(icolors.BeginColor[0])), tonumber(("%.3f"):format(icolors.BeginColor[1])), tonumber(("%.3f"):format(icolors.BeginColor[2])), tonumber(("%.3f"):format(icolors.BeginColor[3]))
                                    save()
                                end
                                imgui.Text(u8"Цвет рамки в меню:") imgui.SameLine()
                                imgui.SetCursorPosX(240)
                                if imgui.ColorEdit4("##colorchildmenu", icolors.СolorChildMenu,  imgui.ColorEditFlags.AlphaBar + imgui.ColorEditFlags.NoInputs) then
                                    ini.СolorChildMenu.r, ini.СolorChildMenu.g, ini.СolorChildMenu.b, ini.СolorChildMenu.a = tonumber(("%.3f"):format(icolors.СolorChildMenu[0])), tonumber(("%.3f"):format(icolors.СolorChildMenu[1])), tonumber(("%.3f"):format(icolors.СolorChildMenu[2])), tonumber(("%.3f"):format(icolors.СolorChildMenu[3]))
                                    save()
                                    SwitchTheStyle("change")
                                end
                                if imgui.Checkbox(u8'Отображение рамки в меню', checkboxes.borderchild_draw) then
                                    ini.borderchild.draw = not ini.borderchild.draw
                                    save()
                                end
                                imgui.Text(u8"Цвет боксов:") 
                                imgui.SameLine()
                                imgui.SetCursorPosX(240)
                                if imgui.ColorEdit4("##Color mainboxcolor", icolors.mainBoxColor, imgui.ColorEditFlags.AlphaBar + imgui.ColorEditFlags.NoInputs) then
                                    ini.mainBoxColor.r, ini.mainBoxColor.g, ini.mainBoxColor.b, ini.mainBoxColor.a = tonumber(("%.3f"):format(icolors.mainBoxColor[0])), tonumber(("%.3f"):format(icolors.mainBoxColor[1])), tonumber(("%.3f"):format(icolors.mainBoxColor[2])), tonumber(("%.3f"):format(icolors.mainBoxColor[3]))
                                    save() 
                                end
                                imgui.Text(u8"Цвет верха боксов:")
                                imgui.SameLine()
                                imgui.SetCursorPosX(240)
                                if imgui.ColorEdit4("##Color mainboxcolorUP", icolors.mainBoxColorUP, imgui.ColorEditFlags.AlphaBar + imgui.ColorEditFlags.NoInputs) then
                                    ini.mainBoxColorUP.r, ini.mainBoxColorUP.g, ini.mainBoxColorUP.b, ini.mainBoxColorUP.a = tonumber(("%.3f"):format(icolors.mainBoxColorUP[0])), tonumber(("%.3f"):format(icolors.mainBoxColorUP[1])), tonumber(("%.3f"):format(icolors.mainBoxColorUP[2])), tonumber(("%.3f"):format(icolors.mainBoxColorUP[3]))
                                    save() 
                                end
                                    
                                imgui.PopStyleColor()
                            imgui.EndChild()
                            imgui.SameLine()
                            imgui.SetCursorPosX(imgui.GetCursorPos().x+30)
                            imgui.MainBox("цвета панели навигации", imgui.ImVec2(305,350), 7)
                                imgui.PushFont(fonts[35])
                                local col1 = imgui.ImVec4(ini.BeginColor.r, ini.BeginColor.g, ini.BeginColor.b, ini.BeginColor.a)
                                local col2 = imgui.ImVec4(ini.ColorText.r, ini.ColorText.g, ini.ColorText.b, ini.ColorText.a)

                                imgui.PushStyleColor(imgui.Col.Text, col1)
                                imgui.Text(u8"Навигация")
                                imgui.PopStyleColor()
                                imgui.PopFont()
                                imgui.Spacing()
                                imgui.PushStyleColor(imgui.Col.Text, col2)

                                imgui.Text(u8"Цвет панели:") imgui.SameLine()
                                imgui.SetCursorPosX(270)
                                if imgui.ColorEdit4("##ColorNavi", icolors.ColorNavi,  imgui.ColorEditFlags.AlphaBar + imgui.ColorEditFlags.NoInputs) then
                                    ini.ColorNavi.r, ini.ColorNavi.g, ini.ColorNavi.b, ini.ColorNavi.a = tonumber(("%.3f"):format(icolors.ColorNavi[0])), tonumber(("%.3f"):format(icolors.ColorNavi[1])), tonumber(("%.3f"):format(icolors.ColorNavi[2])), tonumber(("%.3f"):format(icolors.ColorNavi[3]))
                                    save()
                                    SwitchTheStyle("change")
                                end
                                imgui.Text(u8"Активная вкладка (левый верх):") imgui.SameLine()
                                imgui.SetCursorPosX(270)
                                if imgui.ColorEdit4("##Color Panel Left Up", icolors.PLeftUp, imgui.ColorEditFlags.AlphaBar + imgui.ColorEditFlags.NoInputs) then
                                    ini.PLeftUp.r, ini.PLeftUp.g, ini.PLeftUp.b, ini.PLeftUp.a = tonumber(("%.3f"):format(icolors.PLeftUp[0])), tonumber(("%.3f"):format(icolors.PLeftUp[1])), tonumber(("%.3f"):format(icolors.PLeftUp[2])), tonumber(("%.3f"):format(icolors.PLeftUp[3]))
                                    save() 
                                end
                                imgui.Text(u8"Активная вкладка (левый низ):")  imgui.SameLine()
                                imgui.SetCursorPosX(270)
    
                                if imgui.ColorEdit4("##Color Panel Left Down", icolors.PLeftDown, imgui.ColorEditFlags.AlphaBar + imgui.ColorEditFlags.NoInputs) then
                                    ini.PLeftDown.r, ini.PLeftDown.g, ini.PLeftDown.b, ini.PLeftDown.a = tonumber(("%.3f"):format(icolors.PLeftDown[0])), tonumber(("%.3f"):format(icolors.PLeftDown[1])), tonumber(("%.3f"):format(icolors.PLeftDown[2])), tonumber(("%.3f"):format(icolors.PLeftDown[3]))
                                    save() 
                                end
                                imgui.Text(u8"Активная вкладка (правый верх):") imgui.SameLine()
                                imgui.SetCursorPosX(270)
            
                                if imgui.ColorEdit4("##Color Panel Right Up", icolors.PRightUp, imgui.ColorEditFlags.AlphaBar + imgui.ColorEditFlags.NoInputs) then
                                    ini.PRightUp.r, ini.PRightUp.g, ini.PRightUp.b, ini.PRightUp.a = tonumber(("%.3f"):format(icolors.PRightUp[0])), tonumber(("%.3f"):format(icolors.PRightUp[1])), tonumber(("%.3f"):format(icolors.PRightUp[2])), tonumber(("%.3f"):format(icolors.PRightUp[3]))
                                    save() 
                                end
                                imgui.Text(u8"Активная вкладка (правый низ):")  imgui.SameLine()
                                imgui.SetCursorPosX(270)
            
                                if imgui.ColorEdit4("##Color Panel Right Down", icolors.PRightDown, imgui.ColorEditFlags.AlphaBar + imgui.ColorEditFlags.NoInputs) then
                                    ini.PRightDown.r, ini.PRightDown.g, ini.PRightDown.b, ini.PRightDown.a = tonumber(("%.3f"):format(icolors.PRightDown[0])), tonumber(("%.3f"):format(icolors.PRightDown[1])), tonumber(("%.3f"):format(icolors.PRightDown[2])), tonumber(("%.3f"):format(icolors.PRightDown[3]))
                                    save() 
                                end
                                imgui.Text(u8"Цвет активного текста:")  imgui.SameLine()
                                imgui.SetCursorPosX(270)

                                if imgui.ColorEdit4("##ActiveText", icolors.ActiveText,  imgui.ColorEditFlags.AlphaBar + imgui.ColorEditFlags.NoInputs) then
                                    ini.ActiveText.r, ini.ActiveText.g, ini.ActiveText.b, ini.ActiveText.a = tonumber(("%.3f"):format(icolors.ActiveText[0])), tonumber(("%.3f"):format(icolors.ActiveText[1])), tonumber(("%.3f"):format(icolors.ActiveText[2])), tonumber(("%.3f"):format(icolors.ActiveText[3]))
                                    save()
                                    SwitchTheStyle("change")
                                end
                                imgui.Text(u8"Цвет пассивного текста:")  imgui.SameLine()
                                imgui.SetCursorPosX(270)
         
                                if imgui.ColorEdit4("##PassiveText", icolors.PassiveText, imgui.ColorEditFlags.AlphaBar + imgui.ColorEditFlags.NoInputs) then
                                    ini.PassiveText.r, ini.PassiveText.g, ini.PassiveText.b, ini.PassiveText.a = tonumber(("%.3f"):format(icolors.PassiveText[0])), tonumber(("%.3f"):format(icolors.PassiveText[1])), tonumber(("%.3f"):format(icolors.PassiveText[2])), tonumber(("%.3f"):format(icolors.PassiveText[3]))
                                    save()
                                    SwitchTheStyle("change")
                                end
                                imgui.PopStyleColor()
                            imgui.EndChild()

                        
                            
                            


                        

                        imgui.EndChild()
                    elseif navigations.activeTab.home[0] == 9 then
                        imgui.SetCursorPos(imgui.ImVec2(imgui.GetWindowSize().x / 90, imgui.GetCursorPosY() + 8))
                        imgui.PushFont(fonts[50])
                        imgui.TextColored(imgui.ImVec4(ini.BeginColor.r, ini.BeginColor.g, ini.BeginColor.b, ini.BeginColor.a), u8"SETTINGS")
                        imgui.PopFont()
                        imgui.PushStyleColor(imgui.Col.Border, ini.borderchild.draw and imgui.GetStyle().Colors[imgui.Col.PlotHistogram] or imgui.ImVec4(0,0,0,0)) -- сюда
                        --imgui.SetCursorPos(imgui.ImVec2(imgui.GetCursorPosX() - 1, imgui.GetCursorPosY() - 8))
                        imgui.BeginChild("##rightmenugg23", imgui.ImVec2(imgui.GetWindowSize().x - 45, imgui.GetWindowSize().y - 85), true)
                        imgui.PopStyleColor(1)
                            
                            
                    end

                    imgui.PopFont()
                imgui.EndChild()
            imgui.EndChild()
        imgui.End()
    end
)



function imgui.TextColoredRGB(text)
    local style = imgui.GetStyle()
    local colors = style.Colors
    local ImVec4 = imgui.ImVec4

    local explode_argb = function(argb)
        local a = bit.band(bit.rshift(argb, 24), 0xFF)
        local r = bit.band(bit.rshift(argb, 16), 0xFF)
        local g = bit.band(bit.rshift(argb, 8), 0xFF)
        local b = bit.band(argb, 0xFF)
        return a, r, g, b
    end

    local getcolor = function(color)
        if color:sub(1, 6):upper() == 'SSSSSS' then
            local r, g, b = colors[1].x, colors[1].y, colors[1].z
            local a = tonumber(color:sub(7, 8), 16) or colors[1].w * 255
            return ImVec4(r, g, b, a / 255)
        end
        local color = type(color) == 'string' and tonumber(color, 16) or color
        if type(color) ~= 'number' then return end
        local r, g, b, a = explode_argb(color)
        return imgui.ImVec4(r/255, g/255, b/255, a/255)
    end

    local render_text = function(text_)
        for w in text_:gmatch('[^\r\n]+') do
            local text, colors_, m = {}, {}, 1
            w = w:gsub('{(......)}', '{%1FF}')
            while w:find('{........}') do
                local n, k = w:find('{........}')
                local color = getcolor(w:sub(n + 1, k - 1))
                if color then
                    text[#text], text[#text + 1] = w:sub(m, n - 1), w:sub(k + 1, #w)
                    colors_[#colors_ + 1] = color
                    m = n
                end
                w = w:sub(1, n - 1) .. w:sub(k + 1, #w)
            end
            if text[0] then
                for i = 0, #text do
                    imgui.TextColored(colors_[i] or colors[1], u8(text[i]))
                    imgui.SameLine(nil, 0)
                end
                imgui.NewLine()
            else imgui.Text(u8(w)) end
        end
    end

    render_text(text)
end




--==========================================[ Custom NameTags ] ========================================
function explode_argb(argb)
    local a = bit.band(bit.rshift(argb, 24), 0xFF)
    local r = bit.band(bit.rshift(argb, 16), 0xFF)
    local g = bit.band(bit.rshift(argb, 8), 0xFF)
    local b = bit.band(argb, 0xFF)
    return a, r, g, b
end



function join_argb(a, r, g, b)
    local argb = b  -- b
    argb = bit.bor(argb, bit.lshift(g, 8))  -- g
    argb = bit.bor(argb, bit.lshift(r, 16)) -- r
    argb = bit.bor(argb, bit.lshift(a, 24)) -- a
    return argb
end

local getBonePosition = ffi.cast("int (__thiscall*)(void*, float*, int, bool)", 0x5E4280)

function getBodyPartCoordinates(id, handle)
	local pedptr = getCharPointer(handle)
	local vec = ffi.new("float[3]")
	getBonePosition(ffi.cast("void*", pedptr), vec, id, true)
	return vec[0], vec[1], vec[2]
end


local lastFontSize = 0
local lastFontFlag = 0

function cntfont()
    if ini.custom_nametags.fontSize ~= lastFontSize or ini.custom_nametags.fontFlag ~= lastFontFlag then
        CNTrenderFont = renderCreateFont(ini.custom_nametags.fontName, ini.custom_nametags.fontSize, ini.custom_nametags.fontFlag)
        lastFontSize = ini.custom_nametags.fontSize
        lastFontFlag = ini.custom_nametags.fontFlag
    end
end
--===============================================================================================================================================

function get_samp_version()
    if samp_base == nil or samp_base == 0 then 
        samp_base = getModuleHandle("samp.dll") 
    end 

    if samp_base ~= 0 then 
        local e_lfanew = ffi.cast("long*", samp_base + 60)[0] 
        local nt_header = samp_base + e_lfanew 
        local entry_point_addr = ffi.cast("unsigned int*", nt_header + 40)[0] 
        local versions = {
            [0x31DF13] = "r1",
            [0x3195DD] = "r2",
            [0xCC4D0] = "r3",
            [0xCBCB0] = "r4",
            [0xFDB60] = "dl"
        }
        return versions[entry_point_addr] or "unknown"
    end 

    return "unknown" 
end


----------------------------------- [ugenrl] ------------------------------------------------------------


-- Получаем текущую рабочую директорию
local workingDir = getWorkingDirectory()

-- Основная директория для звуков оружия
local soundDirectory = workingDir .. "\\GameTweaker\\GENRL\\"

-- Список оружия и соответствующих папок
local weaponDirs = {
    Colt45 = "Colt-45",
    SDPistol = "SDPistol",
    Deagle = "Deagle",
    Shotgun = "Shotgun",
    CombatShotgun = "Combat-Shotgun",
    SawnoffShotgun = "Sawnoff-Shotgun",
    Rifle = "Rifle",
    M4 = "M4",
    MP5 = "MP5",
    Uzi = "Uzi",
    Minigun = "Minigun",
    Sniper = "Sniper",
    TEC9 = "TEC-9",
    AK = "AK-47",
    RPG = "RPG",
    Bell = "Bell",
    Pain = "Pain",
    Kill = "Kill",
    Explosion = "Explosion"
}

-- Функция для получения всех файлов из директории
function getFilesFromDirectory(directory)
    local files = {}
    for file in lfs.dir(directory) do
        if file ~= "." and file ~= ".." then
            table.insert(files, file)
        end
    end
    return files
end

-- Функция для загрузки звуков
function loadSounds()
    colt45Sounds = getFilesFromDirectory(soundDirectory .. weaponDirs["Colt45"])
    sdpistolSounds = getFilesFromDirectory(soundDirectory .. weaponDirs["SDPistol"])
    deagleSounds = getFilesFromDirectory(soundDirectory .. weaponDirs["Deagle"])
    shotgunSounds = getFilesFromDirectory(soundDirectory .. weaponDirs["Shotgun"])
    rifleSounds = getFilesFromDirectory(soundDirectory .. weaponDirs["Rifle"])
    m4Sounds = getFilesFromDirectory(soundDirectory .. weaponDirs["M4"])
    mp5Sounds = getFilesFromDirectory(soundDirectory .. weaponDirs["MP5"])
    uziSounds = getFilesFromDirectory(soundDirectory .. weaponDirs["Uzi"])
    MinigunSounds = getFilesFromDirectory(soundDirectory .. weaponDirs["Minigun"])
    AKSounds = getFilesFromDirectory(soundDirectory .. weaponDirs["AK"])
    hitSounds = getFilesFromDirectory(soundDirectory .. weaponDirs["Bell"])
    painSounds = getFilesFromDirectory(soundDirectory .. weaponDirs["Pain"])
    killSounds = getFilesFromDirectory(soundDirectory .. weaponDirs["Kill"])
    explSounds = getFilesFromDirectory(soundDirectory .. weaponDirs["Explosion"])
end


-- Функция для смены звука
function changeSound(id, name, vol)
    playSound(name, vol)
    ini.ugenrl_sounds[id] = name
    save()
end

-- Функция для получения номера звука
function getNumberSounds(id, name)
    for i, v in ipairs(name) do
        if v == ini.ugenrl_sounds[id] then
            return i
        end
    end
    return false
end

-- Функция для воспроизведения звука
function playSound(soundFile, soundVol, charHandle)

    if not soundFile then return false end

    local filePath = nil
    for _, folder in pairs(weaponDirs) do
        local possiblePath = soundDirectory .. folder .. "\\" .. soundFile
        if doesFileExist(possiblePath) then
            filePath = possiblePath
            break
        end
    end

    if not filePath then return false end

    if audio then collectgarbage() end
    if charHandle == nil then
        audio = loadAudioStream(filePath)
    else
        audio = load3dAudioStream(filePath)
        setPlay3dAudioStreamAtChar(audio, charHandle)
    end
    setAudioStreamVolume(audio, soundVol)
    setAudioStreamState(audio, 1)
    clearSound(audio)
end

-- Функция для очистки звука
function clearSound(audio)
    lua_thread.create(function()
        while getAudioStreamState(audio) == 1 do wait(50) end
        collectgarbage()
    end)
end


function onSendRpc(id, bs, priority, reliability, orderingChannel, shiftTs)
	if ini.ugenrl_main.enable then
		if id == 115 then
			local act = raknetBitStreamReadBool(bs)
			dmgId = raknetBitStreamReadInt16(bs)
			dmgValue = raknetBitStreamReadFloat(bs)
			dmgWeaponId = raknetBitStreamReadInt32(bs)
			dmgBodypart = raknetBitStreamReadInt32(bs)
			if ini.ugenrl_main.pain and act then 
				playPain = true 
			end
			if ini.ugenrl_main.hit and not act then 
				playHit = true 
			end
		end
	end
    if id == 50 then
        local cmd_len = raknetBitStreamReadInt32(bs)
        local cmd = raknetBitStreamReadString(bs, cmd_len)
        cmd = string.lower(cmd)
    
        if cmd:find("^"..ini.commands.openmenu.."$") then
            gotofunc("OpenMenu")
            return false
        elseif cmd:find("^"..ini.commands.tws.."$") then
            gotofunc("OpenTws")
            return false
        elseif cmd:find("^"..ini.commands.opentimecyccreator.."$") then
            gotofunc("OpenTimecycCreator")
            return false
        elseif cmd:find("^/gtunload$") then
            thisScript():unload()
            return false
        elseif cmd:find("^"..ini.commands.settime.." .+") or cmd:find("^"..ini.commands.settime.."$") then
            local hours = cmd:match(ini.commands.settime.." (%d+)")
            local min = cmd:match(ini.commands.settime.." %d+%s(%d+)")
            if min == nil then min = 0 end
            hours = tonumber(hours)
            min = tonumber(min)
            if ini.settings.blocktime then
                if type(hours) ~= 'number' or hours < 0 or hours > 23 or type(min) ~= 'number' or min < 0 or min > 59 then
                    imgui.Notify(script_name.." {FFFFFF}Используйте: {dc4747}"..ini.commands.settime.." [0-23 - часы] [0-59 - минуты]", 3000, 450)
                    imgui.Notify(script_name.." {FFFFFF}Текущий параметр: {dc4747}"..ini.settings.hours..":"..("%02d"):format(ini.settings.min), 3000)
    
                else
                    ini.settings.hours = hours
                    ini.settings.min = min
                    save()
                    sliders.hours[0] = ini.settings.hours
                    sliders.min[0] = ini.settings.min
                    gotofunc("SetTime")
                    imgui.Notify(script_name.." {FFFFFF}Установлено время: {dc4747}"..ini.settings.hours..":"..("%02d"):format(ini.settings.min), 3000)
    
                end
            else
                imgui.Notify(script_name.." {FFFFFF}У вас стоит запрет на изменение времени, введите: {dc4747}"..ini.commands.blockservertime, 3000, 525)
    
            end
            return false
        elseif cmd:find("^"..ini.commands.setweather.." .+") or cmd:find("^"..ini.commands.setweather.."$") then
            local weather = cmd:match(ini.commands.setweather.."(.+)")
            weather = tonumber(weather)
            if ini.settings.blockweather then
                if type(weather) ~= 'number' or weather < 0 or weather > 45 then
                    imgui.Notify(script_name.." {FFFFFF}Используйте: {dc4747}"..ini.commands.setweather.." [0-45]", 3000)
                    imgui.Notify(script_name.." {FFFFFF}Текущий параметр: {dc4747}"..ini.settings.weather, 3000)
    
                else
                    ini.settings.weather = weather
                    save()
                    sliders.weather[0] = ini.settings.weather
                    gotofunc("SetWeather")
                    imgui.Notify(script_name.." {FFFFFF}Установлена погода: {dc4747}"..ini.settings.weather, 3000)
    
                end
            else
    
                imgui.Notify(script_name.." {FFFFFF}У вас стоит запрет на изменение погоды, введите: {dc4747}"..ini.commands.blockserverweather, 3000, 525)
            end
            return false
        elseif cmd:find("^"..ini.commands.blockservertime.."$") then
            ini.settings.blocktime = not ini.settings.blocktime
            save()
            checkboxes.blocktime[0] = ini.settings.blocktime
            gotofunc("BlockTime")
            gotofunc("SetTime")
            imgui.Notify(ini.settings.blocktime and script_name..' {FFFFFF}Теперь сервер {dc4747}не меняет {FFFFFF}вам время' or script_name..' {FFFFFF}Теперь сервер {88aa62}меняет {FFFFFF}вам время', 3000)
        
            return false
        elseif cmd:find("^"..ini.commands.blockserverweather.."$") then
            ini.settings.blockweather = not ini.settings.blockweather
            save()
            checkboxes.blockweather[0] = ini.settings.blockweather
            gotofunc("BlockWeather")
            gotofunc("SetWeather")
            imgui.Notify(ini.settings.blockweather and script_name..' {FFFFFF}Теперь сервер {dc4747}не меняет {FFFFFF}вам погоду' or script_name..' {FFFFFF}Теперь сервер {88aa62}меняет {FFFFFF}вам погоду', 3000)
        
            return false
        elseif cmd:find("^"..ini.commands.givemedist.."$") then
            ini.settings.givemedist = not ini.settings.givemedist
            imgui.Notify(ini.settings.givemedist and script_name..' {FFFFFF}Возможность менять прорисовку {88aa62}включена' or script_name..' {FFFFFF}Возможность менять прорисовку {dc4747}выключена', 3000)
            save()
            gotofunc("GivemeDist")
            return false
        elseif cmd:find("^"..ini.commands.givemedistobj.."$") then
            ini.settings.givemedistobj = not ini.settings.givemedistobj
            imgui.Notify(ini.settings.givemedistobj and script_name..' {FFFFFF}Возможность менять дальность видимости объектов {dc4747}выключена' or script_name..' {FFFFFF}Возможность менять дальность видимости объектов {88aa62}включена', 3000)
            save()
            gotofunc("SetDistObjects")
            return false
        elseif cmd:find("^"..ini.commands.drawdistance.." .+") or cmd:find("^"..ini.commands.drawdistance.."$") then
            local drawdist = cmd:match(ini.commands.drawdistance.." (.+)")
            drawdist = tonumber(drawdist)
            if ini.settings.givemedist then
                if type(drawdist) ~= 'number' or drawdist > 2000 or drawdist < 35 then
                    imgui.Notify(script_name.." {FFFFFF}Используйте: {dc4747}"..ini.commands.drawdistance.." [35-2000]", 3000)
                    imgui.Notify(script_name.." {FFFFFF}Текущий параметр: {dc4747}"..ini.settings.drawdist, 3000)
                else
                    ini.settings.drawdist = ("%.1f"):format(drawdist)
                    save()
                    sliders.drawdist[0] = tonumber(ini.settings.drawdist)
                    imgui.Notify(script_name.." {FFFFFF}Установлена дальность прорисовки: {dc4747}"..ini.settings.drawdist, 3000)
                end
            else
                imgui.Notify(script_name.." {FFFFFF}У вас выключена возможность менять прорисовку, включите её: {dc4747}"..ini.commands.givemedist, 3000, 720)
            end
            return false
        elseif cmd:find("^"..ini.commands.drawdistanceair.." .+") or cmd:find("^"..ini.commands.drawdistanceair.."$") then
            local drawdistair = cmd:match(ini.commands.drawdistanceair.." (.+)")
            drawdistair = tonumber(drawdistair)
            if ini.settings.givemedist then
                if type(drawdistair) ~= 'number' or drawdistair > 2000 or drawdistair < 35 then
                    imgui.Notify(script_name.." {FFFFFF}Используйте: {dc4747}"..ini.commands.drawdistanceair.." [35-2000]", 3000)
                    imgui.Notify(script_name.." {FFFFFF}Текущий параметр: {dc4747}"..ini.settings.drawdistair, 3000)
                else
                    ini.settings.drawdistair = ("%.1f"):format(drawdistair)
                    save()
                    sliders.drawdistair[0] = tonumber(ini.settings.drawdistair)
                    imgui.Notify(script_name.." {FFFFFF}Дальность прорисовки в воздушном транспорте установлена на: {dc4747}"..ini.settings.drawdistair, 3000)
                end
            else
                imgui.Notify(script_name.." {FFFFFF}У вас выключена возможность менять прорисовку, включите её: {dc4747}"..ini.commands.givemedist, 3000, 720)
            end
            return false
        elseif cmd:find("^"..ini.commands.drawdistancepara.." .+") or cmd:find("^"..ini.commands.drawdistancepara.."$") then
            local drawdistpara = cmd:match(ini.commands.drawdistancepara.." (.+)")
            drawdistpara = tonumber(drawdistpara)
            if ini.settings.givemedist then
                if type(drawdistpara) ~= 'number' or drawdistpara > 2000 or drawdistpara < 35 then
                    imgui.Notify(script_name.." {FFFFFF}Используйте: {dc4747}"..ini.commands.drawdistancepara.." [35-2000]", 3000)
                    imgui.Notify(script_name.." {FFFFFF}Текущий параметр: {dc4747}"..ini.settings.drawdistpara, 3000)
                else
                    ini.settings.drawdistpara = ("%.1f"):format(drawdistpara)
                    save()
                    sliders.drawdistpara[0] = tonumber(ini.settings.drawdistpara)
                    imgui.Notify(script_name.." {FFFFFF}Дальность прорисовки при использовании парашюта установлена на: {dc4747}"..ini.settings.drawdistpara, 3000)
                end
            else
                imgui.Notify(script_name.." {FFFFFF}У вас выключена возможность менять прорисовку, включите её: {dc4747}"..ini.commands.givemedist, 3000, 720)
            end
            return false
        elseif cmd:find("^"..ini.commands.fogdistance.." .+") or cmd:find("^"..ini.commands.fogdistance.."$") then
            local fogdist = cmd:match(ini.commands.fogdistance.." (.+)")
            fogdist = tonumber(fogdist)
            if ini.settings.givemedist then
                if type(fogdist) ~= 'number' or fogdist > 2000 or fogdist < -2000 then
                    imgui.Notify(script_name.." {FFFFFF}Используйте: {dc4747}"..ini.commands.fogdistance.." [-2000 - 2000]", 3000)
                    imgui.Notify(script_name.." {FFFFFF}Текущий параметр: {dc4747}"..ini.settings.fog, 3000)
                else
                    ini.settings.fog = ("%.1f"):format(fogdist)
                    save()
                    sliders.fog[0] = tonumber(ini.settings.fog)
                    memory_setfloat(13210352, ini.settings.fog, true)
                    imgui.Notify(script_name.." {FFFFFF}Установлена дальность тумана: {dc4747}"..ini.settings.fog, 3000)
                end
            else
                imgui.Notify(script_name.." {FFFFFF}У вас выключена возможность менять прорисовку, включите её: {dc4747}"..ini.commands.givemedist, 3000, 720)
            end
            return false
        elseif cmd:find("^"..ini.commands.loddistance.." .+") or cmd:find("^"..ini.commands.loddistance.."$") then
            local loddist = cmd:match(ini.commands.loddistance.." (.+)")
            loddist = tonumber(loddist)
            if ini.settings.givemedist then
                if type(loddist) ~= 'number' or loddist > 2000 or loddist < 0 then
                    imgui.Notify(script_name.." {FFFFFF}Используйте: {dc4747}"..ini.commands.loddistance.." [0-2000]", 3000)
                    imgui.Notify(script_name.." {FFFFFF}Текущий параметр: {dc4747}"..ini.settings.lod, 3000)
                else
                    ini.settings.lod = ("%.1f"):format(loddist)
                    save()
                    sliders.lod[0] = tonumber(ini.settings.lod)
                    gotofunc("LodDist")
                    imgui.Notify(script_name.." {FFFFFF}Установлена дальность лодов: {dc4747}"..ini.settings.lod, 3000)
                end
            else
                imgui.Notify(script_name.." {FFFFFF}У вас выключена возможность менять прорисовку, включите её: {dc4747}"..ini.commands.givemedist, 3000, 720)
            end
            return false
        elseif cmd:find("^"..ini.commands.shownicks.."$") then
            ini.settings.shownicks = not ini.settings.shownicks
            gotofunc("ShowNICKS")
            save()
            imgui.Notify(ini.settings.shownicks and script_name..' {FFFFFF}Ники игроков {dc4747}выключены' or script_name..' {FFFFFF}Ники игроков {88aa62}включены', 3000)
            return false
        elseif cmd:find("^"..ini.commands.showhp.."$") then
            ini.settings.showhp = not ini.settings.showhp
            save()
            imgui.Notify(ini.settings.showhp and script_name..' {FFFFFF}Полоска ХП игроков {dc4747}отключена' or script_name..' {FFFFFF}Полоска ХП игроков {88aa62}включена', 3000)
            gotofunc("ShowHP")
            return false
        elseif cmd:find("^"..ini.commands.showchat.."$") then
            preset["Other"]["showchat"] = not preset["Other"]["showchat"]
            imgui.Notify(preset["Other"]["showchat"] and script_name..' {FFFFFF}Чат {dc4747}выключен' or script_name..' {FFFFFF}Чат {88aa62}включен', 3000)
            saveJson("preset")
            gotofunc("ShowCHAT")
            return false
        elseif cmd:find("^"..ini.commands.showhud.."$") then
            preset["Other"]["showhud"] = not preset["Other"]["showhud"]
            imgui.Notify(preset["Other"]["showhud"] and script_name..' {FFFFFF}HUD {dc4747}выключен' or script_name..' {FFFFFF}HUD {88aa62}включен', 3000)
            saveJson("preset")
            gotofunc("ShowHUD")
            return false
        elseif cmd:find("^"..ini.commands.fpslock.."$") then
            ini.settings.unlimitfps = not ini.settings.unlimitfps
            imgui.Notify(ini.settings.unlimitfps and script_name..' {FFFFFF}FPS unlock {88aa62}включен' or script_name..' {FFFFFF}FPS unlock {dc4747}выключен', 3000)
            save()
            gotofunc("FPSUnlock")
            return false
        elseif cmd:find("^"..ini.commands.postfx.."$") then
            ini.effects_manager.postfx = not ini.effects_manager.postfx
            imgui.Notify(ini.effects_manager.postfx and script_name..' {FFFFFF}Пост-обработка {dc4747}выключена' or script_name..' {FFFFFF}Пост-обработка {88aa62}включена', 3000)
            save()
            gotofunc("EffectsManager")
            return false
        
        elseif cmd:find("^"..ini.commands.autocleaner.."$") then
            ini.cleaner.autoclean = not ini.cleaner.autoclean
            save()
            imgui.Notify((script_name.."{FFFFFF} Автоматическая очистка памяти %s"):format(ini.cleaner.autoclean and "{88aa62}включена" or "{dc4747}выключена"), 3000)
            return false
        elseif cmd:find("^"..ini.commands.cleanmemory.."$") then
            gotofunc("CleanMemory")
            return false
        elseif cmd:find("^"..ini.commands.cleaninfo.."$") then
            ini.cleaner.cleaninfo = not ini.cleaner.cleaninfo
            save()
            checkboxes.cleaninfo[0] = ini.cleaner.cleaninfo
            imgui.Notify(ini.cleaner.cleaninfo and script_name..' {FFFFFF}Сообщение об очистке памяти {88aa62}включено' or script_name..' {FFFFFF}Сообщение об очистке памяти {dc4747}выключено', 3000)
            return false
        elseif cmd:find("^"..ini.commands.setmbforautocleaner.." .+") or cmd:find("^"..ini.commands.setmbforautocleaner.."$") then
            local setccl = cmd:match(ini.commands.setmbforautocleaner.." (.+)")
            setccl = tonumber(setccl)
            if type(setccl) ~= 'number' or setccl > 3000 or setccl < 0 then
                imgui.Notify(script_name.." {FFFFFF}Используйте: {dc4747}"..ini.commands.setmbforautocleaner.." [0-3000 МБ]", 3000)
                imgui.Notify(script_name.." {FFFFFF}Текущий параметр: {dc4747}"..ini.cleaner.limit.." МБ", 3000)
            else
                ini.cleaner.limit = setccl
                save()
                imgui.Notify(script_name.." {FFFFFF}Авто-очистка памяти установлена на: {dc4747}"..ini.cleaner.limit.." МБ", 3000)
            end
            return false
        
        elseif cmd:find("^"..ini.commands.ntgs.." .+") or cmd:find("^"..ini.commands.ntgs.."$") then
            local param = cmd:match(ini.commands.ntgs.." (.+)")
            param = tonumber(param)
            if ini.settings.givemedistnames then
                
                if readMemory(0xFFFC90, 4, true) ~= 697076735 then
                    if type(param) ~= 'number' or param > tonumber(memory_getfloat(0xFFFC90, true)) or param < 0 then
                        imgui.Notify(script_name.." {FFFFFF}Используйте: {dc4747}"..ini.commands.ntgs.." [0-"..tonumber(memory_getfloat(0xFFFC90, true)).."]", 3000)
                        imgui.Notify(ini.settings.nickdistance >= tonumber(memory_getfloat(0xFFFC90, true)) and script_name.." {FFFFFF}Текущий параметр: {dc4747}серверное значение" or script_name.." {FFFFFF}Текущий параметр: {dc4747}"..ini.settings.nickdistance, 3000)
                    else
                        ini.settings.nickdistance = param
                        save()
                        sliders.nickdistance[0] = ini.settings.nickdistance
                        gotofunc("SetDistNickNames")
                        imgui.Notify(script_name.." {FFFFFF}Дистанция прорисовки никнеймов установлена на: {dc4747}"..ini.settings.nickdistance, 3000)
                    end
                else
                    imgui.Notify(script_name.." {FFFFFF}Не получены настройки сервера. {dc4747}Переподключитесь к серверу!", 3000, 600)
                end
            else
                imgui.Notify(script_name.." {FFFFFF}У вас не включена функция. Введите: {dc4747}/givemedistnames", 3000, 540)
            end
            return false
        elseif cmd:find("^"..ini.commands.givemedistnames.."$") then
            ini.settings.givemedistnames = not ini.settings.givemedistnames
            save()
            imgui.Notify(ini.settings.givemedistnames and script_name..' {FFFFFF}Возможность менять прорисовку никнеймов {88aa62}включена' or script_name..' {FFFFFF}Возможность менять прорисовку никнеймов {dc4747}выключена', 3000)
            gotofunc("SetDistNickNames")
            return false
    
        elseif cmd:find("^"..ini.commands.editcrosshair.." .+%s.+") or cmd:find("^"..ini.commands.editcrosshair.."$") then
            local crX1 = cmd:match(ini.commands.editcrosshair.." (.+)%s.+")
            local crY1 = cmd:match(ini.commands.editcrosshair.." .+%s(.+)")
            crX1 = tonumber(crX1)
            crY1 = tonumber(crY1)
            if type(crY1) ~= 'number' or type(crX1) ~= 'number' or crX1 > 1000 or crX1 < 0 or crY1 > 1000 or crY1 < 0 then
                imgui.Notify(script_name.." {FFFFFF}Используйте: {dc4747}"..ini.commands.editcrosshair.." [X: 0.0-255.0] [Y: 0.0-255.0]", 3000)
                imgui.Notify(script_name.." {FFFFFF}Текущие параметры: {dc4747}X: "..preset["Crosshair"]["crosshairSizeX"].." Y: "..preset["Crosshair"]["crosshairSizeY"], 3000)
            else                         
                preset["Crosshair"]["crosshairSizeX"] = crX1
                preset["Crosshair"]["crosshairSizeY"] = crY1
                buffers.crosshairX[0] = crX1
                buffers.crosshairY[0] = crY1
                saveJson("preset")
                gotofunc("EditCrosshair")
                imgui.Notify(script_name.." {FFFFFF}Установлен размер прицела: {dc4747}X: "..preset["Crosshair"]["crosshairSizeX"].." Y: "..preset["Crosshair"]["crosshairSizeY"], 3000)
            end
            return false
        elseif cmd:find("^"..ini.commands.setfps.." .+") or cmd:find("^"..ini.commands.setfps.."$")then
            local param = cmd:match(ini.commands.setfps.." (.+)")
            param = tonumber(param)
            if type(param) ~= 'number' or param < 5 or param > 300 then
                imgui.Notify(script_name.." {FFFFFF}Используйте: {dc4747}"..ini.commands.setfps.." [5-300]", 3000)
                imgui.Notify(script_name.." {FFFFFF}Текущий параметр: {dc4747}"..ini.smart_fps.pedfps, 3000)
            else
                ini.smart_fps.pedfps = param
                save()
                sliders.pedfps[0] = ini.smart_fps.pedfps
                imgui.Notify(script_name.." {FFFFFF}Фпс с ног установлен на: {dc4747}"..ini.smart_fps.pedfps, 3000)
            end
            return false
        elseif cmd:find("^"..ini.commands.vehfps.." .+") or cmd:find("^"..ini.commands.vehfps.."$")then
            local param = cmd:match(ini.commands.vehfps.." (.+)")
            param = tonumber(param)
            if type(param) ~= 'number' or param < 5 or param > 300 then
                imgui.Notify(script_name.." {FFFFFF}Используйте: {dc4747}"..ini.commands.vehfps.." [5-300]", 3000)
                imgui.Notify(script_name.." {FFFFFF}Текущий параметр: {dc4747}"..ini.smart_fps.vehfps, 3000)
            else
                ini.smart_fps.vehfps = param
                save()
                sliders.vehfps[0] = ini.smart_fps.vehfps
                imgui.Notify(script_name.." {FFFFFF}Фпс в авто установлен на: {dc4747}"..ini.smart_fps.vehfps, 3000)
           
            end
            return false
        elseif cmd:find("^"..ini.commands.motofps.." .+") or cmd:find("^"..ini.commands.motofps.."$")then
            local param = cmd:match(ini.commands.motofps.." (.+)")
            param = tonumber(param)
            if type(param) ~= 'number' or param < 5 or param > 300 then
             
                imgui.Notify(script_name.." {FFFFFF}Используйте: {dc4747}"..ini.commands.motofps.." [5-300]", 3000)
                imgui.Notify(script_name.." {FFFFFF}Текущий параметр: {dc4747}"..ini.smart_fps.motofps, 3000)
            else
                ini.smart_fps.motofps = param
                save()
                sliders.motofps[0] = ini.smart_fps.motofps
                imgui.Notify(script_name.." {FFFFFF}Фпс в мотоциклах установлен на: {dc4747}"..ini.smart_fps.motofps, 3000)
             
            end
            return false
        elseif cmd:find("^"..ini.commands.bikefps.." .+") or cmd:find("^"..ini.commands.bikefps.."$")then
            local param = cmd:match(ini.commands.bikefps.." (.+)")
            param = tonumber(param)
            if type(param) ~= 'number' or param < 5 or param > 300 then
              
                imgui.Notify(script_name.." {FFFFFF}Используйте: {dc4747}"..ini.commands.bikefps.." [5-300]", 3000)
                imgui.Notify(script_name.." {FFFFFF}Текущий параметр: {dc4747}"..ini.smart_fps.bikefps, 3000)
            else
                ini.smart_fps.bikefps = param
                save()
                sliders.bikefps[0] = ini.smart_fps.bikefps
            
                imgui.Notify(script_name.." {FFFFFF}Фпс в велосипедах установлен на: {dc4747}"..ini.smart_fps.bikefps, 3000)
            end
            return false
        elseif cmd:find("^"..ini.commands.boatfps.." .+") or cmd:find("^"..ini.commands.boatfps.."$")then
            local param = cmd:match(ini.commands.boatfps.." (.+)")
            param = tonumber(param)
            if type(param) ~= 'number' or param < 5 or param > 300 then
            
                imgui.Notify(script_name.." {FFFFFF}Используйте: {dc4747}"..ini.commands.boatfps.." [5-300]", 3000)
                imgui.Notify(script_name.." {FFFFFF}Текущий параметр: {dc4747}"..ini.smart_fps.boatfps, 3000)
            else
                ini.smart_fps.boatfps = param
                save()
                sliders.boatfps[0] = ini.smart_fps.boatfps
         
                imgui.Notify(script_name.." {FFFFFF}Фпс в лодках установлен на: {dc4747}"..ini.smart_fps.boatfps, 3000)
            end
            return false
        elseif cmd:find("^"..ini.commands.planefps.." .+") or cmd:find("^"..ini.commands.planefps.."$")then
            local param = cmd:match(ini.commands.planefps.." (.+)")
            param = tonumber(param)
            if type(param) ~= 'number' or param < 5 or param > 300 then
           
                imgui.Notify(script_name.." {FFFFFF}Используйте: {dc4747}"..ini.commands.planefps.." [5-300]", 3000)
                imgui.Notify(script_name.." {FFFFFF}Текущий параметр: {dc4747}"..ini.smart_fps.planefps, 3000)
            else
                ini.smart_fps.planefps = param
                save()
                sliders.planefps[0] = ini.smart_fps.planefps
                imgui.Notify(script_name.." {FFFFFF}Фпс в самолетах установлен на: {dc4747}"..ini.smart_fps.planefps, 3000)
    
            end
            return false
        elseif cmd:find("^"..ini.commands.helifps.." .+") or cmd:find("^"..ini.commands.helifps.."$")then
            local param = cmd:match(ini.commands.helifps.." (.+)")
            param = tonumber(param)
            if type(param) ~= 'number' or param < 5 or param > 300 then
                imgui.Notify(script_name.." {FFFFFF}Используйте: {dc4747}"..ini.commands.helifps.." [5-300]", 3000)
                imgui.Notify(script_name.." {FFFFFF}Текущий параметр: {dc4747}"..ini.smart_fps.helifps, 3000)
    
            else
                ini.smart_fps.helifps = param
                save()
                sliders.helifps[0] = ini.smart_fps.helifps
                imgui.Notify(script_name.." {FFFFFF}Фпс в вертолетах установлен на: {dc4747}"..ini.smart_fps.helifps, 3000)
    
            end
            return false
        elseif cmd:find("^"..ini.commands.swimfps.." .+") or cmd:find("^"..ini.commands.swimfps.."$")then
            local param = cmd:match(ini.commands.swimfps.." (.+)")
            param = tonumber(param)
            if type(param) ~= 'number' or param < 5 or param > 300 then
                imgui.Notify(script_name.." {FFFFFF}Используйте: {dc4747}"..ini.commands.swimfps.." [5-300]", 3000)
                imgui.Notify(script_name.." {FFFFFF}Текущий параметр: {dc4747}"..ini.smart_fps.swimfps, 3000)
    
            else
                ini.smart_fps.swimfps = param
                save()
                sliders.swimfps[0] = ini.smart_fps.swimfps
                imgui.Notify(script_name.." {FFFFFF}Фпс во время плавания установлен на: {dc4747}"..ini.smart_fps.swimfps, 3000)
    
            end
            return false
        elseif cmd:find("^"..ini.commands.snipergunfps.." .+") or cmd:find("^"..ini.commands.snipergunfps.."$")then
            local param = cmd:match(ini.commands.snipergunfps.." (.+)")
            param = tonumber(param)
            if type(param) ~= 'number' or param < 5 or param > 300 then
                imgui.Notify(script_name.." {FFFFFF}Используйте: {dc4747}"..ini.commands.snipergunfps.." [5-300]", 3000)
                imgui.Notify(script_name.." {FFFFFF}Текущий параметр: {dc4747}"..ini.smart_fps.snipergunfps, 3000)
    
            else
                ini.smart_fps.snipergunfps = param
                save()
                sliders.snipergunfps[0] = ini.smart_fps.snipergunfps
                imgui.Notify(script_name.." {FFFFFF}Фпс Sniper Gun установлен на: {dc4747}"..ini.smart_fps.snipergunfps, 3000)
    
            end
            return false
        elseif cmd:find("^"..ini.commands.spraygunfps.." .+") or cmd:find("^"..ini.commands.spraygunfps.."$") then
            local param = cmd:match(ini.commands.spraygunfps.." (.+)")
            param = tonumber(param)
            if type(param) ~= 'number' or param < 5 or param > 300 then
                imgui.Notify(script_name.." {FFFFFF}Используйте: {dc4747}"..ini.commands.spraygunfps.." [5-300]", 3000)
                imgui.Notify(script_name.." {FFFFFF}Текущий параметр: {dc4747}"..ini.smart_fps.spraygunfps, 3000)
    
            else
                ini.smart_fps.spraygunfps = param
                save()
                sliders.spraygunfps[0] = ini.smart_fps.spraygunfps
                imgui.Notify(script_name.." {FFFFFF}Фпс Spray Can установлен на: {dc4747}"..ini.smart_fps.spraygunfps, 3000)
    
            end
            return false
    
        end
    end
end

chatBubbles = chatBubbles or {};

function onReceiveRpc(id, bs)
    if id == 73 and not gameTextUsedServer then
        gameTextUsedServer = true
        lua_thread.create(function()
            wait(3000)
            gameTextUsedServer = false
        end)
    end
    if id == 55 and ini.ugenrl_main.enable and ini.ugenrl_main.kill then
        local killerID = raknetBitStreamReadInt16(bs)
        local playerID = raknetBitStreamReadInt16(bs)
        local reason = raknetBitStreamReadInt8(bs)
        if killerID < 65535 then
            local res, myID = sampGetPlayerIdByCharHandle(PLAYER_PED)
            if killerID == myID then
                playKill = true 
            end
        end
    end
    if id == 36 then
        local TextId = raknetBitStreamReadInt16(bs)
        local Color = raknetBitStreamReadInt32(bs)
        local x = raknetBitStreamReadFloat(bs)
        local y = raknetBitStreamReadFloat(bs)
        local z = raknetBitStreamReadFloat(bs)
        local DrawDistance = raknetBitStreamReadFloat(bs)
        local testLOS = raknetBitStreamReadInt8(bs)
        local attachedPlayer = raknetBitStreamReadInt16(bs)
        local attachedVehicle = raknetBitStreamReadInt16(bs)
        if attachedVehicle < 65535 and ini.settings.no3dTextVehicles then
            return false
        end
        if attachedPlayer < 65535 and ini.settings.no3dTextPlayers then
            return false
        end
    end
	if ini.settings.blocktime and (id == 29 or id == 94 or id == 30) then 
        return false 
    end
    if id == 152 and ini.settings.blockweather then
        return false
    end

    if id == 41 and ini.ugenrl_main.enable then
		return false
	end
    if id == 59 and ini.custom_nametags.status then
        local playerId = raknetBitStreamReadInt16(bs)
        local color = raknetBitStreamReadInt32(bs)
        local dist = raknetBitStreamReadFloat(bs)
        local time = raknetBitStreamReadInt32(bs)
        local len_text = raknetBitStreamReadInt8(bs)
        local text = raknetBitStreamReadString(bs, len_text)


            -- Удаляем предыдущий чат-бабл
        for k, v in pairs(chatBubbles) do
            if v["playerid"] == playerId then
                table.remove(chatBubbles, k)
                break
            end
        end

        -- Создаём новый чат-бабл
        local tbl = {
            ["playerid"] = playerId,
            ["color"] = color,
            ["dist"] = dist,
            ["time"] = os.time() + time / 1000,
            ["text"] = text
        }
        table.insert(chatBubbles, tbl);
        return false
    end
end

function getMDO(id_obj) 
    return callFunction(0x403DA0, 1, 1, id_obj) + 24 -- get mem obj distance 
end


HeaderButton = function(bool, str_id)
    local DL = imgui.GetWindowDrawList()
    local ToU32 = imgui.ColorConvertFloat4ToU32
    local result = false
    local label = string.gsub(str_id, "##.*$", "")
    local duration = { 0.5, 0.3 }
    local cols = {
        idle = imgui.GetStyle().Colors[imgui.Col.TextDisabled],
        hovr = imgui.GetStyle().Colors[imgui.Col.Text],
        slct = imgui.GetStyle().Colors[imgui.Col.FrameBgHovered]
    }

    if not AI_HEADERBUT then AI_HEADERBUT = {} end
     if not AI_HEADERBUT[str_id] then
        AI_HEADERBUT[str_id] = {
            color = bool and cols.slct or cols.idle,
            clock = os.clock() + duration[1],
            h = {
                state = bool,
                alpha = bool and 1.00 or 0.00,
                clock = os.clock() + duration[2],
            }
        }
    end
    local pool = AI_HEADERBUT[str_id]

    local degrade = function(before, after, start_time, duration)
        local result = before
        local timer = os.clock() - start_time
        if timer >= 0.00 then
            local offs = {
                x = after.x - before.x,
                y = after.y - before.y,
                z = after.z - before.z,
                w = after.w - before.w
            }

            result.x = result.x + ( (offs.x / duration) * timer )
            result.y = result.y + ( (offs.y / duration) * timer )
            result.z = result.z + ( (offs.z / duration) * timer )
            result.w = result.w + ( (offs.w / duration) * timer )
        end
        return result
    end

    local pushFloatTo = function(p1, p2, clock, duration)
        local result = p1
        local timer = os.clock() - clock
        if timer >= 0.00 then
            local offs = p2 - p1
            result = result + ((offs / duration) * timer)
        end
        return result
    end

    local set_alpha = function(color, alpha)
        return imgui.ImVec4(color.x, color.y, color.z, alpha or 1.00)
    end

    imgui.BeginGroup()
        local pos = imgui.GetCursorPos()
        local p = imgui.GetCursorScreenPos()
      
        imgui.TextColored(pool.color, label)
        local s = imgui.GetItemRectSize()
        local hovered = imgui.IsItemHovered()
        local clicked = imgui.IsItemClicked()
      
        if pool.h.state ~= hovered and not bool then
            pool.h.state = hovered
            pool.h.clock = os.clock()
        end
      
        if clicked then
            pool.clock = os.clock()
            result = true
        end

        if os.clock() - pool.clock <= duration[1] then
            pool.color = degrade(
                imgui.ImVec4(pool.color),
                bool and cols.slct or (hovered and cols.hovr or cols.idle),
                pool.clock,
                duration[1]
            )
        else
            pool.color = bool and cols.slct or (hovered and cols.hovr or cols.idle)
        end

        if pool.h.clock ~= nil then
            if os.clock() - pool.h.clock <= duration[2] then
                pool.h.alpha = pushFloatTo(
                    pool.h.alpha,
                    pool.h.state and 1.00 or 0.00,
                    pool.h.clock,
                    duration[2]
                )
            else
                pool.h.alpha = pool.h.state and 1.00 or 0.00
                if not pool.h.state then
                    pool.h.clock = nil
                end
            end

            local max = s.x / 2
            local Y = p.y + s.y + 3
            local mid = p.x + max

            DL:AddLine(imgui.ImVec2(mid, Y), imgui.ImVec2(mid + (max * pool.h.alpha), Y), ToU32(set_alpha(pool.color, pool.h.alpha)), 3)
            DL:AddLine(imgui.ImVec2(mid, Y), imgui.ImVec2(mid - (max * pool.h.alpha), Y), ToU32(set_alpha(pool.color, pool.h.alpha)), 3)
        end

    imgui.EndGroup()
    return result
end




function gotofunc(fnc)
    if ini.settings.debug_info then sampfuncsLog("["..os.date("%H:%M:%S").."] {88aa62}"..script_name.."{FFFFFF} Вызов функции: {dc4747}"..fnc) end

    ------------------------------------fixes and other-----------------------------
    if fnc == "all" then
         --------------------------[[fix radio icon in menu pause]]------------------------------
        writeMemory(0xCDCDCD, 4, representFloatAsInt(0.098125), true) -- Y неактив std 0.078125
        writeMemory(0xCDCDDD, 4, representFloatAsInt(0.0546875), true) -- X неактив std 0.0546875
        writeMemory(0xDDDDDD, 4, representFloatAsInt(0.08375), true) -- X актив std 0.09375
        writeMemory(0xCDDDDD, 4, representFloatAsInt(0.14392857), true) -- Y актив std 0.13392857
        writeMemory(0x57473B+2, 4, 0xCDCDCD, true) -- Y неактив 0.078125 
        writeMemory(0x574761+2, 4, 0xCDCDDD, true) -- X неактив 0.0546875
        writeMemory(0x57482F+2, 4, 0xCDDDDD, true) -- Y актив
        writeMemory(0x574857+2, 4, 0xDDDDDD, true) -- X актив
        -----------------------------------------------------------------------------------------

        LoadPatch()
        callFunction(0x7469A0, 0, 0) --mousefix in pause
        --[[
            push = + 1
            fld or fmul or fsub or fadd = + 2
            lea + 3
            mov = + 4
        ]]

        ------------------------------------------
        --sensfix
        memory.write(5382798, 0xB6EC1C, 4, true)
        memory.write(5311528, 0xB6EC1C, 4, true)
        memory.write(5316106, 0xB6EC1C, 4, true)
        ------


        memory.write(0x058E280, 0xEB, 1, true)--white fuck in crosshair

        memory.setint8(0x4414C0, 0xC3, false)--PassingOfTimeOnDeath
        memory.setint8(0x732F5D+1, 0, true) -- fog weapons fix (1 orig)
        memory.setuint32(0x736F88, 0, true)-- AirCraftExplosionFix
        writeMemory(0x8D37D0, 1, 0, true) -- Исправляет падение FPS когда камера направлена на воду.
        
        --------[fix spawn bottle or smoke]----------
        memory.fill(0x4217F4, 0x90, 21, true)
        memory.fill(0x4218D8, 0x90, 17, true)
        memory.fill(0x5F80C0, 0x90, 10, true)
        memory.fill(0x5FBA47, 0x90, 10, true)
        ---------------------------------------------
        writeMemory(0x522DBE, 2, 0x09EB, true)--interior cam fix (thanks air) original (0974) = (09EB)
    end
    -----------------------------------------------------------------------
    if fnc == "OpenMenu" then
        UI.main[0] = not UI.main[0]
	end
    if fnc == "OpenTws" then
        UI.tws[0] = not UI.tws[0]
	end
    if fnc == "OpenTimecycCreator" then
        UI.tcyc[0] = not UI.tcyc[0]
	end

    if fnc == "GTATime" then
        writeMemory(0xB7015C, 4, ini.settings.miliseconds, true)--c ms time
        if ini.settings.gtatime then
            memory.hex2bin("56", 0x52CF10, 1)
        else
            memory.hex2bin("C3", 0x52CF10, 1)
        end
        setTimeOfDay(ini.settings.hours, ini.settings.min)
    end

    if fnc == "GTAWeather" then
        local function getMilliseconds()
            local _, b = math.modf(os.clock())
            return ("%03d"):format(b * 1000)
        end

        if ini.settings.gtaweather then
            math.randomseed(os.time())
            forceWeatherNow(math.random(0, 28))
            writeMemory(0x72A510, 1, 0x66, false)
            -- Отключаем дождливую погоду
            if ini.settings.noRain then
                local offsets = {}
                -- Округ
                offsets = {0x2C, 0x2D, 0x2E, 0x2F}
                for i = 1, 4 do memory.setint8(0x8D5EB0 + offsets[i], 15, true) end
                -- ЛС
                memory.setint8(0x8D5EF0 + 0x2E, 0, true)
                -- СФ
                offsets = {0x12, 0x13, 0x2D, 0x2E}
                for i = 1, 4 do memory.setint8(0x8D5F30 + offsets[i], 7, true) end
            end
            -- Отключаем туманную погоду
            if ini.settings.noFog then
                local offsets = {}
                -- Округ
                offsets = {0xA, 0xB, 0x29, 0x2A}
                for i = 1, 4 do memory.setint8(0x8D5EB0 + offsets[i], 15, true) end
                -- СФ
                offsets = {0x7, 0x8, 0x1E, 0x1F, 0x31, 0x32}
                for i = 1, 6 do memory.setint8(0x8D5F30 + offsets[i], 7, true) end
            end
            -- Отключаем пустынную бурю
            if ini.settings.noSandstorm then
                local offsets = {0x3, 0x4, 0x25, 0x26, 0x27, 0x3C, 0x3D, 0x3E}
                for i = 1, 8 do memory.setint8(0x8D5FB0 + offsets[i], 18, true) end
            end
            CWeather__ReleaseWeather()
            math.randomseed(os.time() * getMilliseconds())
            memory.setint8(0xC81310, math.random(0, 63), false) -- CWeather::WeatherTypeInList
        else
            writeMemory(0x72A510, 1, 0xC3, false)
        end
    end

    
    if fnc == "BlockWeather" or fnc == "all" then
        if get_samp_version() == "r1" then
            if ini.settings.blockweather then
                writeMemory(sampGetBase() + 0x9C130, 4, 0x0004C2, true)
            else
                if fnc ~= "all" then
                    writeMemory(sampGetBase() + 0x9C130, 4, 0x5D418B, true)
                end
            end
        elseif get_samp_version() == "r3" then
            if ini.settings.blockweather then
                writeMemory(sampGetBase() + 0xA0430, 4, 0x0004C2, true)
            else
                if fnc ~= "all" then
                    writeMemory(sampGetBase() + 0xA0430, 4, 0x5D418B, true)
                end
            end
        end
    end
    
    if fnc == "SetTime" or fnc == "all" then
        Im.Hours = ini.settings.hours
        Im.Mins = ini.settings.min

        setTimeOfDay(ini.settings.hours, ini.settings.min)
	end
    if fnc == "SetWeather" or fnc == "all" then
        Im.CurrWeather[0] = ini.settings.weather
        forceWeatherNow(ini.settings.weather)
	end

    if fnc == "SetPlayersDist" or fnc == "all" then
        writeMemory(0xFDFEEC+933, 4, representFloatAsInt(ini.settings.playersDist), true)
        writeMemory(0x73295C + 2, 4, 0xFDFEEC+933, true)
	end

    if fnc == "SetWeaponDist" or fnc == "all" then
        writeMemory(0xDEECAE+350, 4, representFloatAsInt(ini.settings.drawweapondist), true)
        writeMemory(0x7336A8 +2, 4, 0xDEECAE+350, true)
	end
    
    if fnc == "BlockTime" or fnc == "all" then
        if get_samp_version() == "r1" then
            if ini.settings.blocktime then
                writeMemory(sampGetBase() + 0x9C0A0, 4, 0x000008C2, true)
            else
                if fnc ~= "all" then
                    writeMemory(sampGetBase() + 0x9C0A0, 4, 0x0824448B, true)
                end
            end
        elseif get_samp_version() == "r3" then
            if ini.settings.blocktime then
                writeMemory(sampGetBase() + 0xA03A0, 4, 0x000008C2, true)
            else
                if fnc ~= "all" then
                    writeMemory(sampGetBase() + 0xA03A0, 4, 0x0824448B, true)
                end
            end
        end
    end

    if fnc == "FixTimecyc" or fnc == "all" then
        if ini.fixtimecyc.active then
            memory.write(6359759, 144, 1, false)-- вкл
            memory.write(6359760, 144, 1, false)-- вкл
            memory.write(6359761, 144, 1, false)-- вкл
            memory.write(6359762, 144, 1, false)-- вкл
            memory.write(6359763, 144, 1, false)-- вкл
            memory.write(6359764, 144, 1, false)-- вкл
            memory.write(6359778, 144, 1, false)-- вкл
            memory.write(6359779, 144, 1, false)-- вкл
            memory.write(6359780, 144, 1, false)-- вкл
            memory.write(6359781, 144, 1, false)-- вкл
            memory.write(6359782, 144, 1, false)-- вкл
            memory.write(6359783, 144, 1, false)-- вкл
            memory.write(6359784, 144, 1, false)-- вкл
            memory.write(6359785, 144, 1, false)-- вкл
            memory.write(6359786, 144, 1, false)-- вкл
            memory.write(6359787, 144, 1, false)-- вкл
            memory.write(5637016, 12044024, 4, false)-- вкл
            memory.write(5637032, 12044024, 4, false)-- вкл
            memory.write(5637048, 12044024, 4, false)-- вкл
            memory.write(5636920, 12044048, 4, false)-- вкл
            memory.write(5636936, 12044072, 4, false)-- вкл
            memory.write(5636952, 12044096, 4, false)-- вкл

            memory_setfloat(9228384, ini.fixtimecyc.allambient, false)
            memory_setfloat(12044024, ini.fixtimecyc.objambient, false)
            memory_setfloat(12044048, ini.fixtimecyc.worldambientR, false)
            memory_setfloat(12044072, ini.fixtimecyc.worldambientG, false)
            memory_setfloat(12044096, ini.fixtimecyc.worldambientB, false)
        else
            if fnc ~= "all" then
                memory.write(6359759, 217, 1, false)-- выкл
                memory.write(6359760, 21, 1, false)-- выкл
                memory.write(6359761, 96, 1, false)-- выкл
                memory.write(6359762, 208, 1, false)-- выкл
                memory.write(6359763, 140, 1, false)-- выкл
                memory.write(6359764, 0, 1, false)-- выкл
                memory.write(6359778, 199, 1, false)-- выкл
                memory.write(6359779, 5, 1, false)-- выкл
                memory.write(6359780, 96, 1, false)-- выкл
                memory.write(6359781, 208, 1, false)-- выкл
                memory.write(6359782, 140, 1, false)-- выкл
                memory.write(6359783, 0, 1, false)-- выкл
                memory.write(6359784, 0, 1, false)-- выкл
                memory.write(6359785, 0, 1, false)-- выкл
                memory.write(6359786, 128, 1, false)-- выкл
                memory.write(6359787, 63, 1, false)-- выкл
                memory.write(5637016, 12043448, 4, false)-- выкл
                memory.write(5637032, 12043452, 4, false)-- выкл
                memory.write(5637048, 12043456, 4, false)-- выкл
                memory.write(5636920, 12043424, 4, false)-- выкл
                memory.write(5636936, 12043428, 4, false)-- выкл
                memory.write(5636952, 12043432, 4, false)-- выкл
            end
        end
    end
    if fnc == "GivemeDist" or fnc == "all" then
        if ini.settings.givemedist then
            ---------------return original bytes-------
            memory.hex2bin("8B0DF0C4B700", 0x53EA93, 6)
            memory.hex2bin("DEC1D95E54", 0x55FCD9, 5)
            ------------------------------------------

            memory.write(0x53EA95, 0xB7C7F0, 4, true)-- вкл
            memory.write(0x7FE621, 0xC99F68, 4, true)-- вкл
        else
            if fnc ~= "all" then
                memory.write(0x53EA95, 0xB7C4F0, 4, true)-- выкл
                memory.write(0x7FE621, 0xC992F0, 4, true)-- выкл
            end
        end
	end
    if fnc == "LodDist" or fnc == "all" then
        if ini.settings.givemedist then
            memory_setfloat(0xCFFA11, ini.settings.lod, true)
            local aWrites = {
                [1] = 0x555172+2, [2] = 0x555198+2, [3] = 0x5551BB+2, [4] = 0x55522E+2, [5] = 0x555238+2,
                [6] = 0x555242+2, [7] = 0x5552F4+2, [8] = 0x5552FE+2, [9] = 0x555308+2, [10] = 0x555362+2,
                [11] = 0x55537A+2, [12] = 0x555388+2, [13] = 0x555A95+2, [14] = 0x555AB1+2, [15] = 0x555AFB+2,
                [16] = 0x555B05+2, [17] = 0x555B1C+2, [18] = 0x555B2A+2, [19] = 0x555B38+2, [20] = 0x555B82+2,
                [21] = 0x555B8C+2, [22] = 0x555B9A+2, [23] = 0x5545E6+2, [24] = 0x554600+2, [25] = 0x55462A+2,
                [26] = 0x5B527A+2,
            }
            for i = 0, #aWrites do
                writeMemory(aWrites[i], 4, 0xCFFA11, true)
            end
        end
    end
   
    if fnc == "ShadowEdit" or fnc == "all" then
        if ini.settings.shadowedit then
            memory.write(0x55FC61, 0, 1, true)
            memory.write(0x55FCBB, 0, 1, true)
            memory.setint32(0xB7C4E8, ini.settings.shadowcp, true)
            memory.setint32(0xB7C4EC, ini.settings.shadowlight, true)
        else
            if fnc ~= "all" then
                memory.write(0x55FC61, 72, 1, true)
                memory.write(0x55FCBB, 76, 1, true)
            end
        end
	end
    if fnc == "NoShadows" or fnc == "all" then
            --reset shadow for shadow asi shader fix
            memory.hex2bin('E838A21C00', 0x53E0C3, 5)
            memory.hex2bin('E893C81C00', 0x53E0C8, 5)
            memory.hex2bin('E87D9E1C00', 0x53E0BE, 5)

        
            if ini.settings.pedshadows then
                writeMemory(0x707B40, 1, 0xC3, true)--отключает тень под скином
            else
                if fnc ~= "all" then
                    writeMemory(0x707B40, 1, 0x83, true)--включает тень под скином
                end
            end
            if ini.settings.vehshadows then
                --отключает тень под транспортом
                memory.fill(0x6ABCF5, 0x90, 5, true)
                memory.fill(0x6BD667, 0x90, 5, true)
                memory.fill(0x6C0B21, 0x90, 5, true)
                memory.fill(0x6C58A0, 0x90, 5, true)
                memory.fill(0x6CA73A, 0x90, 5, true)
            else
                if fnc ~= "all" then
                    memory.hex2bin('E8A6000600', 0x6ABCF5, 5)
                    memory.hex2bin('E834E70400', 0x6BD667, 5)
                    memory.hex2bin('E87AB20400', 0x6C0B21, 5)
                    memory.hex2bin('E8FB640400', 0x6C58A0, 5)
                    memory.hex2bin('E861160400', 0x6CA73A, 5)
                end
            end
            if ini.settings.poleshadows then
                writeMemory(0x70C750, 1, 0xC3, true)--отключает тени под столбами
            else
                if fnc ~= "all" then
                    writeMemory(0x70C750, 1, 0x83, true)--включает тени под столбами
                end
            end

            if ini.settings.bestshadows then
                writeMemory(0x0053E159, 1, 0xC3, true)
            else
                if fnc ~= "all" then
                    writeMemory(0x0053E159, 1, 0xE9, true)
                end
            end

	end

    if fnc == "FPSUnlock" or fnc == "all" then
        if get_samp_version() == "r1" then
            if ini.settings.unlimitfps then
                memory.write(sampGetBase() + 0x9D9D1, 0x8B, 1, true)
            else
                memory.write(sampGetBase() + 0x9D9D1, 0x9B, 1, true)
            end
        elseif get_samp_version() == "r3" then
            if ini.settings.unlimitfps then
                memory.write(sampGetBase() + 0xA1F60, 0x5051FF15, 4, true)
            else
                memory.write(sampGetBase() + 0xA1F60, 0xFFF57BE8, 4, true) 
            end
        end
	end

    if fnc == "NoWind" or fnc == "all" then
        writeMemory(0x506667+1, 4, ini.settings.nowind and 0xB72914 or 0x8E26DC, true)
        writeMemory(0x505BEB+1, 4, ini.settings.nowind and 0xB72914 or 0x8E26DC, true)
        writeMemory(0x505377+2, 4, ini.settings.nowind and 0xB72914 or 0x8E26DC, true)
    end

    
    if fnc == "EffectsManager" or fnc == "all" then

            memory.hex2bin(ini.effects_manager.MotionBlur and "E811E2FFFF" or "9090909090", 0x704E8A, 5)
            writeMemory(0x8D5104, 1, ini.effects_manager.MotionBlurIntensity, true)

            writeMemory(0xCFEDAF+1384, 4, representFloatAsInt(ini.effects_manager.vehspec and 0.0 or 1.85), true)
            writeMemory(0x5D990A+2, 4, 0xCFEDAF+1384, true)

            if ini.effects_manager.noPointLight then
                writeMemory(0x7000E0, 1, 0xC3, true)
            else
                if fnc ~= "all" then
                    writeMemory(0x7000E0, 1, 0x8B, true)
                end
            end

            if ini.effects_manager.noplaneline then
                memory.fill(0x7178F0, 0x90, 5, true)
            else
                if fnc ~= "all" then
                    memory.hex2bin('E9ABFAFFFF', 0x7178F0, 5)
                end
            end

            if ini.effects_manager.fireworld then
                writeMemory(0x539F00, 4, 0x0024C2, true)-- отключить огонь, вкл 0x6C8B5551
            else
                if fnc ~= "all" then
                    writeMemory(0x539F00, 4, 0x6C8B5551, true)-- отключить огонь, вкл 0x6C8B5551
                end
            end

            if ini.effects_manager.tiretracks then
                memory.fill(0x53E175, 0x90, 5, true)
            else
                if fnc ~= "all" then
                    memory.hex2bin('E8C6241E00', 0x53E175, 5)
                end
            end

            if ini.effects_manager.nobirds then
                memory.fill(0x712833, 0x90, 2, true)
            else
                if fnc ~= "all" then
                    memory.hex2bin('3BC5', 0x712833, 2) --nobirds
                end
            end

            if ini.effects_manager.nocloudbig then
                memory.write(5497268, -1869574000, 4, true)--высокие густые облака выкл
                memory.write(5497272, 144, 1, true)--высокие густые облака выкл
            else
                if fnc ~= "all" then
                    memory.write(5497268, 495044584, 4, true)--высокие густые облака вкл
                    memory.write(5497272, 0, 1, true)--высокие густые облака вкл
                end
            end


            if ini.effects_manager.nocloudsmall then
                memory.fill(5497121, 144, 5, true)--низкие облака выкл
            else
                if fnc ~= "all" then
                    memory.write(5497121, 494111464, 4, true)--низкие облака вкл
                    memory.write(5497125, 0, 1, true)--низкие облака вкл
                end
            end

            if ini.effects_manager.nocloudhorizont then
                writeMemory(0x70EAB0, 1, 0xC3, true)-- disable horizont clouds original byte 0x83
            else
                if fnc ~= "all" then
                    writeMemory(0x70EAB0, 1, 0x83, true)-- disable horizont clouds original byte 0x83
                end
            end

            if ini.effects_manager.postfx then
                memory.write(7358318, 2866, 4, true)--postfx off
                memory.write(7358314, -380152237, 4, true)--postfx off
                writeMemory(0x53E227, 1, 0xC3, true)
            else
                if fnc ~= "all" then
                    memory.write(7358318, 1448280247, 4, true)--postfx on
                    memory.write(7358314, -988281383, 4, true)--postfx on
                    writeMemory(0x53E227, 1, 0xE9, true)
                end
            end

            if ini.effects_manager.reflectionwater then
                memory_setfloat(0xCDFDDA, 0, true)
                writeMemory(0x6FBAE4+2, 4, 0xCDFDDA, true)
            else
                if fnc ~= "all" then
                    memory_setfloat(0xCDFDDA, 0.3, true)
                    writeMemory(0x6FBAE4+2, 4, 0xCDFDDA, true)
                end
            end
            if ini.effects_manager.nomorehaze then
                writeMemory(0x72C1B7, 1, 0xEB, true)
            else
                if fnc ~= "all" then
                    writeMemory(0x72C1B7, 1, 0x7C, true)
                end
            end
            if ini.effects_manager.nosparks then
                writeMemory(0x49F040, 4, 0x0028C2, true) -- отключить искры
            else
                if fnc ~= "all" then
                    writeMemory(0x49F040, 4, 0xF683E7E9, true) -- включить искры
                end
            end
            if ini.effects_manager.nowaterfog then
                writeMemory(0x6E7760, 1, 0xC3, true)
            else
                if fnc ~= "all" then
                    writeMemory(0x6E7760, 1, 0xA0, true)
                end
            end
            if ini.effects_manager.breakobject then
                writeMemory(0x59DE40, 4, 0x0010C2, true) -- отключить пыль при поломке обьектов
            else
                if fnc ~= "all" then
                    writeMemory(0x59DE40, 4, 0x5358EC83, true) -- включить пыль при поломке обьектов
                end
            end
            if ini.effects_manager.nogunfire then
                writeMemory(0x5DF340, 4, 0x0008C2, true)-- отключить огонь при выстрелах
            else
                if fnc ~= "all" then
                    writeMemory(0x5DF340, 4, 0x8BF18B56, true)-- вкючить огонь при выстрелах
                end
            end
            if ini.effects_manager.nogunsmoke then
                writeMemory(0x4A0DE0, 4, 0x0010C2, true) -- отключить дым при выстреле
            else
                if fnc ~= "all" then
                    writeMemory(0x4A0DE0, 4, 0xB6F03CA1, true) -- включить дым при выстреле
                end
            end
            if ini.effects_manager.nofxsystem then
                memory.fill(0x4A125D, 0x90, 8, true) -- 8B 4E 08 E8 47 91 00 00  FxSystem_c::Play(void)
            else
                if fnc ~= "all" then
                    memory.hex2bin('8B4E08E88B900000', 0x4A125D, 8) --FxSystem_c::Play(void)
                end
            end
            if ini.effects_manager.noblood then
                memory.fill(0x49EB23, 0x90, 2, true)-- blood particle
            else
                if fnc ~= "all" then
                    memory.hex2bin('EB05', 0x49EB23, 2)-- blood particle
                end
            end
            if ini.effects_manager.swim then
                memory.write(0x68AA70, 0x0004C2, 4, true) -- process swim effects ped
                memory.write(0x6C399F+1, 0, 4, true)--addsplashparticles
                memory.write(0x6C3606+1, 0, 4, true)-- капли при ходьбе
                memory.write(0x4A1144, 0x0004C2, 4, true)-- брызги воды когда в неё стреляют
                memory.write(0x4A10D4, 0x0004C2, 4, true)-- water_splash
                memory.write(0x4A11B4, 0x0004C2, 4, true)

                writeMemory(0x6DD130, 4, 0x0004C2, true)-- boat splash брызги воды от водного транспорта
                writeMemory(0x6ED9A0, 4, 0xC3, true)--бурун от водного транспорта
            else
                if fnc ~= "all" then
                    memory.write(0x68AA70, -1587216534, 4, true)
                    memory.write(0x6C399F+1, 1053609165, 4, true)
                    memory.write(0x6C3606+1, 1045220557, 4, true)
                    memory.write(0x4A1144, 9603048, 4, true)-- брызги воды когда в неё стреляют
                    memory.write(0x4A10D4, 9631720, 4, true)-- water_splash
                    memory.write(0x4A11B4, 9574376, 4, true)

                    writeMemory(0x6DD130, 4, 0x80EC81, true)-- boat splash брызги воды от водного транспорта
                    writeMemory(0x6ED9A0, 4, 0x83EC8B55, true)--бурун от водного транспорта
                end
            end
            if ini.effects_manager.noexhaust then
                memory.fill(0x6AB344, 0x90, 5, true)
                memory.fill(0x6BD3FF, 0x90, 5, true)
            else
                if fnc ~= "all" then
                    memory.hex2bin("E8F72E0300", 0x6AB344, 5)-- дым из труб транспорта
                    memory.hex2bin("E83C0E0200", 0x6BD3FF, 5)
                end
            end

            if ini.effects_manager.noSmokeCplane then
                writeMemory(0x6CBEFE+1, 4, 0, true)--disable cplane smoke 
            else
                if fnc ~= "all" then
                    writeMemory(0x6CBEFE+1, 4, 0x3E4CCCCD, true)--disable cplane smoke 
                end
            end
            if ini.effects_manager.wheelsand then
                writeMemory(0x4A06F5+1, 4, 0, true) -- песок из под колес
                memory.write(0x4A0630, 0x9090, 2, true)-- песок
            else
                if fnc ~= "all" then
                    writeMemory(0x4A0AA0+1, 4, 0x3F800000, true) -- пыль из под колес
                    memory.write(0x4A0630, 0x05EB, 2, true)-- песок
                end
            end
            if ini.effects_manager.wheeldust then
                writeMemory(0x6DEF50+1, 4, 0, true) -- пыль из под колес
                memory.write(0x4A09E0, 0x9090, 2, true)-- пыль
            else
                if fnc ~= "all" then
                    writeMemory(0x6DEF50+1, 4, 0x9A99993E, true) -- пыль из под колес
                    memory.write(0x4A09E0, 0x05EB, 2, true)-- пыль
                end
            end
            if ini.effects_manager.wheelmud then
                writeMemory(0x4A0003+1, 4, 0, true) -- грязь из под колес
                writeMemory(0x4A04A3+1, 4, 0, true) -- грязь из под колес x2
                memory.write(0x4A040E, 0x9090, 2, true) -- грязь
            else
                if fnc ~= "all" then
                    writeMemory(0x4A0003+1, 4, 0x3F800000, true) -- грязь из под колес
                    writeMemory(0x4A04A3+1, 4, 0x3F800000, true) -- грязь из под колес x2
                    memory.write(0x4A040E, 0x05EB, 2, true) -- грязь
                end
            end
            if ini.effects_manager.wheelgravel then
                writeMemory(0x4A0253+1, 4, 0, true) -- гравий из под колес
                memory.write(0x4A01BE, 0x9090, 2, true) -- гравий
            else
                if fnc ~= "all" then
                    writeMemory(0x4A0253+1, 4, 0x3F800000, true) -- гравий из под колес
                    memory.write(0x4A01BE, 0x05EB, 2, true) -- гравий
                end
            end
            if ini.effects_manager.wheelgrass then
                memory.write(0x49FF6E, 0x9090, 2, true) -- трава
            else
                if fnc ~= "all" then
                    memory.write(0x49FF6E, 0x05EB, 2, true) -- трава
                end
            end
            if ini.effects_manager.wheelspray then
                memory.write(0x49FB50, 0x9090, 2, true) -- дым
                writeMemory(0x6DF1C3+1, 4, 0, true) -- дым из под колес
                writeMemory(0x6DF1BE+1, 4, 0, true) -- дым из под колес
                writeMemory(0x6DED24+1, 4, 0, true) -- дым при дрифте, W+S
                writeMemory(0x6DED1A+1, 4, 0, true)
            else
                if fnc ~= "all" then
                    memory.write(0x49FB50, 0x05EB, 2, true) -- дым
                    writeMemory(0x6DF1C3+1, 4, 0x3F800000, true) -- дым из под колес
                    writeMemory(0x6DF1BE+1, 4, 0x3F000000, true) -- дым из под колес
                    writeMemory(0x6DED24+1, 4, 0x3F333333, true) -- дым при дрифте, W+S
                    writeMemory(0x6DED1A+1, 4, 0x3E99999A, true)
                end
            end
            if ini.effects_manager.vehsparks then
                memory_setfloat(0xCB0870, -99.9, true) -- искры при царапании транспорта
                memory.write(0x5458DA+2, 0xCB0870, 4, true)
            else
                if fnc ~= "all" then
                    memory_setfloat(0xCB0870, 0.0000118509, true) -- искры при царапании транспорта
                    memory.write(0x5458DA+2, 0xCB0870, 4, true)
                end
            end
            if ini.effects_manager.vehdust then
                writeMemory(0x6C9FAF+1, 4, 0, true)-- пыль при взлете от воздушного транспотрта plane
                writeMemory(0x6C55F4+1, 4, 0, true)--пыль при взлете от воздушного транспотрта heli
            else
                if fnc ~= "all" then
                    writeMemory(0x6C9FAF+1, 4, 0x40000000, true)-- пыль при взлете от воздушного транспотрта plane
                    writeMemory(0x6C55F4+1, 4, 0x3F800000, true)--пыль при взлете от воздушного транспотрта heli
                end
            end
            if ini.effects_manager.vehdmgdust then
                writeMemory(0x6A6E93+1, 4, 0, true)--пыль при столкновении транспорта с объектами
            else
                if fnc ~= "all" then
                    writeMemory(0x6A6E93+1, 4, 0x3DCCCCCD, true)--пыль при столкновении транспорта с объектами
                end
            end
            if ini.effects_manager.footdust then
                writeMemory(0x5E3811+1, 4, 0, true)--foot dust
                writeMemory(0x5458E0+1, 4, 0, true)
            else
                if fnc ~= "all" then
                    writeMemory(0x5E3811+1, 4, 0x3E19999A, true)--foot dust
                    writeMemory(0x5458E0+1, 4, 0x3DCCCCCD, true)
                end
            end
            if ini.effects_manager.nodust then
                writeMemory(0x49F57D+1, 4, 0, true) -- пыль при выстреле в песок
                writeMemory(0x49F49D+1, 4, 0, true) -- пыль при столкновении пули с поверхностью, бетон, дорога и т.д
            else
                if fnc ~= "all" then
                    writeMemory(0x49F57D+1, 4, 0x3ECCCCCD, true) -- пыль при выстреле в песок
                    writeMemory(0x49F49D+1, 4, 0x3D99999A, true) -- пыль при столкновении пули с поверхностью, бетон, дорога и т.д
                end
            end
            if ini.effects_manager.gunshell then
                writeMemory(0x73A40A, 2, 0x9090, true)--гильзы
            else
                if fnc ~= "all" then
                    writeMemory(0x73A40A, 2, 0x0375, true)--гильзы
                end
            end
            if ini.effects_manager.teargas then
                writeMemory(0x00872BF0, 1, 0xC3, false)
            else
                if fnc ~= "all" then
                    writeMemory(0x00872BF0, 1, 0x74, false)
                end
            end
            if ini.effects_manager.footprints then
                writeMemory(0x005E559C+1, 4, -1, true)-- следы ног на песке (footprints in the sand)
            else
                if fnc ~= "all" then
                    writeMemory(0x005E559C+1, 4, 0x40800000, true)-- следы ног на песке (footprints in the sand)
                end
            end
            if ini.effects_manager.vehdmgsmoke then
                writeMemory(0x6D2A80, 4, 0xC3, true)--smoke dmg vehicles
            else
                if fnc ~= "all" then
                    writeMemory(0x6D2A80, 4, 0x5618EC83, true)--smoke dmg vehicles
                end
            end
            if ini.effects_manager.vehtaxilight then
                memory.write(12697552, 0, 1, true)--выключает свечение шашки такси
            else
                if fnc ~= "all" then
                    memory.write(12697552, 1, 1, true)--включает свечение шашки такси
                end
            end
            checkboxes.vehtaxilight[0] = ini.effects_manager.vehtaxilight
    end
    if fnc == "ShowHUD" or fnc == "all" then
        if preset["Other"]["showhud"] then
            displayHud(false)
            memory.setint8(0xBA676C, 2)
        else
            if fnc ~= "all" then
                displayHud(true)
                memory.setint8(0xBA676C, 0)
            end
        end
	end
    if fnc == "ScreenOptions" or fnc == "all" then
        if ini.settings.aspectratio_status then
            writeMemory(0xFCFAED, 4, representFloatAsInt(ini.settings.aspectratio, false))
            writeMemory(0x6FF43F+2, 4, 0xFCFAED, false)
            writeMemory(0x6FF43D, 2, 0x9090, false)
        else
            writeMemory(0x6FF43F+2, 4, 0x008595F0, false)
        end


    end
    if fnc == "FixLoadMap" or fnc == "all" then
        --[[
        00584C6D  3B D0                                   cmp     edx, eax
        00584C6F  7C 64                                   jl      short loc_584CD5
        00584C71  41                                      inc     ecx
        00584C72  3B D1                                   cmp     edx, ecx
        00584C74  7F 5F                                   jg      short loc_584CD5
        00584C76  8B 44 24 1C                             mov     eax, [esp+14h+arg_4]
        00584C7A  8D 48 FF                                lea     ecx, [eax-1]
        00584C7D  3B D9                                   cmp     ebx, ecx
        00584C7F  7C 54                                   jl      short loc_584CD5
        00584C81  40                                      inc     eax
        00584C82  3B D8                                   cmp     ebx, eax
        00584C84  7F 4F
        ]]
        if preset["MenuPause"]["fixloadmap"] then
            memory.fill(0x584C6D, 0x90, 0x19, true)-- fixloadmap
        else
            if fnc ~= "all" then
                memory.hex2bin('3BD07C64413BD17F5F8B44241C8D48FF3BD97C54403BD87F4F', 0x584C6D, 0x19)
            end
        end
    end
    if fnc == "ShowCHAT" or fnc == "all" then
        if get_samp_version() == "r1" then
            if preset["Other"]["showchat"] then
                memory.write(sampGetBase() + 0x7140F, 1, 1, true)
                sampSetChatDisplayMode(0)
            else
                memory.write(sampGetBase() + 0x7140F, 0, 1, true)
                sampSetChatDisplayMode(3)
            end
        elseif get_samp_version() == "r3" then
            if preset["Other"]["showchat"] then
                memory.write(sampGetBase() + 0x752FF, 1, 1, true)
                sampSetChatDisplayMode(0)
            else
                memory.write(sampGetBase() + 0x752FF, 0, 1, true)
                sampSetChatDisplayMode(3)
            end
        end
	end
    if fnc == "ShowHP" or fnc == "all" then
        if get_samp_version() == "r1" then
            if ini.settings.showhp then
                memory.setint16(sampGetBase() + 0x6FC30, 0xC390, true)
            else
                memory.setint16(sampGetBase() + 0x6FC30, 0x8B55, true)
            end
        elseif get_samp_version() == "r3" then 
            if ini.settings.showhp then
                memory.setint16(sampGetBase() + 0x73B20, 0xC390, true)
            else
                memory.setint16(sampGetBase() + 0x73B20, 0x8B55, true)
            end
        end
	end
    if fnc == "ShowNICKS" or fnc == "all" then
        if get_samp_version() == "r1" then
            if ini.settings.shownicks then
                memory.setint16(sampGetBase() + 0x70D40, 0xC390, true)
            else
                memory.setint16(sampGetBase() + 0x70D40, 0x8B55, true)
            end
        elseif get_samp_version() == "r3" then
            if ini.settings.shownicks then
                memory.setint16(sampGetBase() + 0x74C30, 0xC390, true)
            else
                memory.setint16(sampGetBase() + 0x74C30, 0x8B55, true)
            end
        end
	end
    if fnc == "InteriorRun" or fnc == "all" then
        if ini.settings.intrun then
            memory.write(5630064, -1027591322, 4, true)
            memory.write(5630068, 4, 2, true)
        else
            memory.write(5630064, 69485707, 4, true)
            memory.write(5630068, 1165, 2, true)
        end
        checkboxes.intrun[0] = ini.settings.intrun
	end
    if fnc == "FixWaterQuadro" or fnc == "all" then
        if ini.settings.waterfixquadro then
            memory_setfloat(13101856, 0.0, true)
            memory.write(7249056, 13101856, 4, true)
            memory.write(7249115, 13101856, 4, true)
            memory.write(7249175, 13101856, 4, true)
            memory.write(7249235, 13101856, 4, true)
        else
            memory.write(7249056, 8752012, 4, true)
            memory.write(7249115, 8752012, 4, true)
            memory.write(7249175, 8752012, 4, true)
            memory.write(7249235, 8752012, 4, true)
        end
        checkboxes.waterfixquadro[0] = ini.settings.waterfixquadro
	end
    if fnc == "FixLongArm" or fnc == "all" then
        if ini.settings.longarmfix then
            memory.write(7045634, 33807, 2, true)
            memory.write(7046489, 33807, 2, true)
        else
            memory.write(7045634, 59792, 2, true)
            memory.write(7046489, 59792, 2, true)
        end
        checkboxes.longarmfix[0] = ini.settings.longarmfix
	end
    if fnc == "FixBlackRoads" or fnc == "all" then
        if ini.settings.fixblackroads then
            memory.write(8931716, 0, 4, true)
        else
            memory.write(8931716, 2, 4, true)
        end
        checkboxes.fixblackroads[0] = ini.settings.fixblackroads
	end
    if fnc == "AudioStream" or fnc == "all" then
        if get_samp_version() == "r1" then
            if ini.settings.audiostream then
                memory.write(sampGetBase() + 104848, 9449, 2, true)-- включает аудиострим
            else
                memory.write(sampGetBase() + 104848, 50064, 2, true)-- выключает аудиострим
            end
        elseif get_samp_version() == "r3" then
            if ini.settings.audiostream then
                memory.write(sampGetBase() + 0x661F3, 14708, 2, true)-- включает аудиострим
            else
                memory.write(sampGetBase() + 0x661F3, 50064, 2, true)-- выключает аудиострим
            end
        end
	end
    if fnc == "InteriorMusic" or fnc == "all" then
        if ini.settings.intmusic then
            memory.write(5276752, -591647351, 4, true)
            memory.write(5276756, 182, 2, true)
            memory.write(5277719, -591647351, 4, true)
            memory.write(5277723, 182, 2, true)
        else
            memory.fill(5276752, 144, 6, true)
            memory.fill(5277719, 144, 6, true)
        end
	end
    if fnc == "NoSounds" or fnc == "all" then
        if ini.settings.sounds then
            callFunction(0x507440, 0, 0)
            writeMemory(0x4D89DB, 4, 0x498D03EB, true)--on sounds 
        else
            callFunction(0x507430, 0, 0)
            writeMemory(0x4D89DB, 4, 0x3B1E9, true)--off sounds
            local bs = raknetNewBitStream()
            raknetEmulRpcReceiveBitStream(42, bs)
            raknetDeleteBitStream(bs)
        end
    end
    if fnc == "NoRadio" or fnc == "all" then
        if ini.settings.noradio then
            memory.write(5159328, -1947628715, 4, true)
        else
            memory.write(5159328, -1962933054, 4, true)
        end
	end
    if fnc == "BlockSampKeys" or fnc == "all" then

        if ini.nop_samp_keys.key_F1 then
            writeMemory(sampGetBase() + ((get_samp_version() == "r1") and 0x713DF+1 or 0x752CF+1), 1, 0, true)--disa f1 0.3.7 R1 original byte 0x70
        else
            writeMemory(sampGetBase() + ((get_samp_version() == "r1") and 0x713DF+1 or 0x752CF+1), 1, 0x70, true)--disa f1 0.3.7 R1 original byte 0x70
        end

        if ini.nop_samp_keys.key_PgUp_PgDn then
            writeMemory(sampGetBase() + ((get_samp_version() == "r1") and 0x63700 or 0x66B50), 1, 0xC3, true)
        else
            writeMemory(sampGetBase() + ((get_samp_version() == "r1") and 0x63700 or 0x66B50), 1, 0x56, true)
        end

       
        if ini.nop_samp_keys.key_F4 then
            memory.setint8(sampGetBase() + ((get_samp_version() == "r1") and 0x797E or 0x79A4), 0, true)
        else
            memory.setint8(sampGetBase() + ((get_samp_version() == "r1") and 0x797E or 0x79A4), 115, true)
        end
        if ini.nop_samp_keys.key_F7 then
            memory.fill(sampGetBase() + ((get_samp_version() == "r1") and 0x5D8AD or 0x60C4D), 0xC3, 1, true)
        else
            memory.write(sampGetBase() + ((get_samp_version() == "r1") and 0x5D8AD or 0x60C4D), 0x8B, 1, true)
        end
        if ini.nop_samp_keys.key_T then
            memory.setint8(sampGetBase() + ((get_samp_version() == "r1") and 0x5DB04 or 0x60EA4), 0xC3, true)
            memory.setint8(sampGetBase() + ((get_samp_version() == "r1") and 0x5DAFA or 0x60E9A), 0xC3, true)
        else
            memory.setint8(sampGetBase() + ((get_samp_version() == "r1") and 0x5DB04 or 0x60EA4), 0x852F7574, true)
            memory.setint8(sampGetBase() + ((get_samp_version() == "r1") and 0x5DAFA or 0x60E9A), 0x900A7490, true)
        end
	end
    if fnc == "SunFix" or fnc == "all" then
        if ini.settings.sunfix then
            memory.hex2bin("E865041C00", 0x53C136, 5)
        else
            memory.fill(0x53C136, 0x90, 5, true)
        end
        checkboxes.sunfix[0] = ini.settings.sunfix
    end

    if fnc == "VehicleNames" or fnc == "all" then
        if ini.settings.vehiclenames then
            memory.hex2bin("E8B2B2FFFF", 0x58FBE9, 5) --return draw vehicle names
        else
            memory.hex2bin("9090909090", 0x58FBE9, 5) --return draw vehicle names
        end
    end

    if fnc == "AreaNames" or fnc == "all" then
        if ini.settings.areanames then
            memory.hex2bin('E876FEFFFF', 0x5720A5, 5)
            writeMemory(0x58D540, 1, 0x74, true)
        else
            memory.hex2bin('9090909090', 0x5720A5, 5)
        end
    end

    if fnc == "Reflections" or fnc == "all" then
        if ini.settings.reflections then
            writeMemory(0xC7C724, 4, 0x0, true)
            memory.fill(0x555854, 0x90, 5, true) --InterioRreflections
        else
            memory.hex2bin('E897151D00', 0x555854, 5)
            writeMemory(0x7230C6, 2, 0x9090, true)--nop call    _ZN4Fx_c12GetFxQualityEv
        end
    end

    if fnc == "TargetBlip" or fnc == "all" then
        if ini.settings.targetblip then
            memory.write(5497324, 116, 1, true)
        else
            memory.write(5497324, 235, 1, true)
        end
    end
    if fnc == "CleanMemory" then
        local oldram = ("%d"):format(tonumber(get_memory()))
        callFunction(0x53C500, 1, 1, 1, 1)
        --callFunction(0x40D7C0, 1, 1, -1) --restream
        callFunction(0x53C810, 1, 1, 1)
        callFunction(0x40CF80, 0, 0)
        callFunction(0x4090A0, 0, 0)
        callFunction(0x5A18B0, 0, 0)
        callFunction(0x707770, 0, 0)
        callFunction(0x40CFD0, 0, 0)

        
        local newram = ("%d"):format(tonumber(get_memory()))
        if ini.cleaner.cleaninfo then
            imgui.Notify(script_name.."{FFFFFF} Памяти до: {dc4747}"..oldram.." МБ. {FFFFFF}Памяти после: {dc4747}"..newram.." МБ. {FFFFFF}Очищено: {dc4747}"..oldram - newram.." МБ.", 3000, 560)
            --sampAddChatMessage(script_name.."{FFFFFF} Памяти до: {dc4747}"..oldram.." МБ. {FFFFFF}Памяти после: {dc4747}"..newram.." МБ. {FFFFFF}Очищено: {dc4747}"..oldram - newram.." МБ.", 3000)
        end
    end
    if fnc == "ForceAniso" or fnc == "all" then
        if ini.settings.forceaniso then
            if readMemory(0x730F9C, 1, true) ~= 0 then
                writeMemory(0x730F9C, 1, 0, true)
            end
        else
            if readMemory(0x730F9C, 1, true) ~= 1 then
                writeMemory(0x730F9C, 1, 1, true)
            end
        end
        checkboxes.forceaniso[0] = ini.settings.forceaniso
    end
    if fnc == "SetBrightness" or fnc == "all" then
        if ini.settings.givemebrightness then
            memory.hex2bin("E9D200000090", 0x0074721C, 5)--gamma nop (улучшает четкость текстур за счет правильного применения яркости)
            memory.setint32(0xBA6784, ini.settings.brightness, true)
            local brightness = ffi.cast("float", readMemory(0xBA6784, 4, true) * 0.001953125)
            local CGamma__setGamma = ffi.cast("char (__thiscall*)(void*, float, char)", 0x747200)
            CGamma__setGamma(ffi.cast("void*", 0xC92134), brightness, true)
        end
    end
    if fnc == "SetDistNickNames" then
        if ini.settings.givemedistnames then
            if tonumber(ini.settings.nickdistance) > tonumber(memory_getfloat(0xFFFC90, true)) then
                memory_setfloat(sampGetServerSettingsPtr() + 39, memory_getfloat(0xFFFC90, true), true)
            else
                memory_setfloat(sampGetServerSettingsPtr() + 39, ini.settings.nickdistance)
            end
        else
            memory_setfloat(sampGetServerSettingsPtr() + 39, memory_getfloat(0xFFFC90, true), true)
        end
    end

    if fnc == "SetDistObjects" or fnc == "all" then
        local obj_list = {
            stolbs_and_fonars = {
                [1] = { id = 1283, sdist = 85 },
                [2] = { id = 1262, sdist = 45 },
                [3] = { id = 3516, sdist = 85 },
                [4] = { id = 3855, sdist = 50 },
                [5] = { id = 1278, sdist = 150 },
                [6] = { id = 1290, sdist = 150 },
                [7] = { id = 1307, sdist = 100 },
                [8] = { id = 1308, sdist = 100 },
                [9] = { id = 3459, sdist = 100 },
                [10] = { id = 3463, sdist = 62 },
                [11] = { id = 3503, sdist = 50 },
                [12] = { id = 3854, sdist = 100 },
                [13] = { id = 1226, sdist = 62 },
                [14] = { id = 1223, sdist = 53 },
                [15] = { id = 1231, sdist = 55 },
                [16] = { id = 1232, sdist = 55 },
                [17] = { id = 1284, sdist = 85 },
                [18] = { id = 1294, sdist = 55 },
                [19] = { id = 1315, sdist = 64 },
                [20] = { id = 1350, sdist = 60 },
                [21] = { id = 3853, sdist = 62 },
                [22] = { id = 3875, sdist = 100 },
                [23] = { id = 3460, sdist = 62 },
                [24] = { id = 1297, sdist = 59 },
            },
            musor = {
                [1] = { id = 1265, sdist = 45 },
                [2] = { id = 1440, sdist = 50 },
                [3] = { id = 1230, sdist = 40 },
                [4] = { id = 1438, sdist = 50 },
                [5] = { id = 1220, sdist = 40 },
                [6] = { id = 1221, sdist = 40 },
                [7] = { id = 1264, sdist = 45 },
                [8] = { id = 1224, sdist = 41 },
                [9] = { id = 910, sdist = 30 },
                [10] = { id = 926, sdist = 30 },
                [11] = { id = 928, sdist = 30 },
                [12] = { id = 1372, sdist = 70 },
                [13] = { id = 1357, sdist = 60 },
                [14] = { id = 3594, sdist = 80 },
                [15] = { id = 3593, sdist = 80 },
                [16] = { id = 955, sdist = 30 },
                [17] = { id = 760, sdist = 50 },
                [18] = { id = 682, sdist = 80 },
                [19] = { id = 17592, sdist = 80 },
                [20] = { id = 1415, sdist = 50 },
            },
        }
    
        if ini.settings.givemedistobj then
            for k, v in pairs(obj_list.stolbs_and_fonars) do
                memory_setfloat(getMDO(obj_list.stolbs_and_fonars[k]["id"]), ini.settings.distobjects_stolb_fonars, true)
            end
            for k, v in pairs(obj_list.musor) do
                memory_setfloat(getMDO(obj_list.musor[k]["id"]), ini.settings.distobjects_musor, true)
            end

            for k, v in pairs(objdists) do
                if v ~= nil then
                    local id_obj = v:match("^(%d+).-$")
                    local dist_obj = v:match("^.-([-+]?%d+)$")

                    memory_setfloat(getMDO(tonumber(id_obj)), tonumber(dist_obj), true)
                end
            end

        else
            for k, v in pairs(obj_list.stolbs_and_fonars) do
                memory_setfloat(getMDO(obj_list.stolbs_and_fonars[k]["id"]), obj_list.stolbs_and_fonars[k]["sdist"], true)
            end
            for k, v in pairs(obj_list.musor) do
                memory_setfloat(getMDO(obj_list.musor[k]["id"]), obj_list.musor[k]["sdist"], true)
            end
        end
    end
    if fnc == "MenuImage" or fnc == "all" then
        if preset["MenuPause"]["fullmenuimage"] then
            memory_setfloat(0x57B7EF, preset["MenuPause"]["fullmenuwidth"], true)
            memory_setfloat(0x57B80B, preset["MenuPause"]["fullmenuheight"], true)
            memory_setfloat(0x57B852, preset["MenuPause"]["fullmenuwidth"], true)
            memory_setfloat(0x57B862, preset["MenuPause"]["fullmenuheight"], true)
            memory_setfloat(0x57B877, preset["MenuPause"]["fullmenuwidth"], true)
            memory_setfloat(0x57B88F, 320.0, true)
            memory_setfloat(0x57B8A9, preset["MenuPause"]["fullmenuwidth"], true)
            memory_setfloat(0x57B8BD, preset["MenuPause"]["fullmenuwidth"], true)
            memory_setfloat(0x57B8D5, preset["MenuPause"]["fullmenuheight"], true)
            memory_setfloat(0x57B917, preset["MenuPause"]["fullmenuwidth"], true)
            memory_setfloat(0x57B927, preset["MenuPause"]["fullmenuheight"], true)
        else
            memory_setfloat(0x57B7EF, 256.0, true)
            memory_setfloat(0x57B80B, 256.0, true)
            memory_setfloat(0x57B852, 256.0, true)
            memory_setfloat(0x57B862, 256.0, true)
            memory_setfloat(0x57B877, 128.0, true)
            memory_setfloat(0x57B88F, 128.0, true)
            memory_setfloat(0x57B8A9, 256.0, true)
            memory_setfloat(0x57B8BD, 256.0, true)
            memory_setfloat(0x57B8D5, 256.0, true)
            memory_setfloat(0x57B917, 300.0, true)
            memory_setfloat(0x57B927, 200.0, true)
        end
    end
    if fnc == "FixBloodWood" or fnc == "all" then
        if ini.settings.fixbloodwood then
            writeMemory(0x49EE63+1, 4, 0, true)--fix blood wood
        else
            writeMemory(0x49EE63+1, 4, 0x3F800000, true)--fix blood wood
        end
    end
    if fnc == "EditCrosshair" or fnc == "all" then
        if preset["Crosshair"]["nocrosshaireditsize"] then
            writeMemory(0x609D80, 2, 0x9090, true)
        else
            writeMemory(0x609D80, 2, 0x087A, true)
        end
        writeMemory(0xCADEDE+1083, 4, representFloatAsInt(preset["Crosshair"]["crosshairSizeX"]), true)
        writeMemory(0xCADEDE+1088, 4, representFloatAsInt(preset["Crosshair"]["crosshairSizeY"]), true)
        writeMemory(0x58E307,4, 0xCADEDE+1083, true)
        writeMemory(0x58E321,4, 0xCADEDE+1088, true)
    end
    if fnc == "SetDistLodVeh" or fnc == "all" then
        memory_setfloat(0xCB0900, ini.settings.vehloddist, true)
        memory.write(0x732924+2, 0xCB0900, 4, true)
    end
    if fnc == "HelpText" or fnc == "all" then
        if preset["MenuPause"]["helptext"] then
            memory.fill(0x57E3AE, 0x90, 5, true)-- подсказки
        else
            memory.hex2bin("E86DC41900", 0x57E3AE, 5)
        end
    end
    if fnc == "BeginMenu" or fnc == "all" then
        if preset["MenuPause"]["beginmenu"] then
            memory.fill(0x579698, 0x90, 5, true)
        else
            memory.hex2bin("E863101A00", 0x579698, 5)
        end
    end
    if fnc == "TreePitching" or fnc == "all" then
        if ini.settings.treepitching then
            memory.fill(0x535030, 0x90, 5, true) -- disable wind effects
        else
            memory.hex2bin("E8DBB82B00", 0x535030, 5)
        end
    end
    if fnc == "OvalityCorrection" or fnc == "all" then
        writeMemory(0x70CEEF, 1, ini.settings.ovalityCorrection and 1 or 0, true)-- фиксит луну и прочую фигню что должно быть круглым.
    end

    if fnc == "SwingingFix" or fnc == "all" then
        if ini.settings.swingingfix then
            writeMemory(0x6AC0F0, 2, 0x9090, true)--0x0575
        else
            if fnc ~= "all" then
                writeMemory(0x6AC0F0, 2, 0x0575, true)--0x0575
            end
        end

    end
    if fnc == "UgenrlMode" or fnc == "all" then
        if ini.ugenrl_main.enable then
            if ini.ugenrl_main.mode == 0 then
                memory.hex2bin("752D", 0x503D34, 2)
                callFunction(0x507430, 0, 0)
                writeMemory(0x4D89DB, 4, 0x3B1E9, true)--off sounds
                
                local bs = raknetNewBitStream()
                raknetEmulRpcReceiveBitStream(42, bs)
                raknetDeleteBitStream(bs)
                writeMemory(0x5030D0, 1, 0xC3, true)
            elseif ini.ugenrl_main.mode == 1 then
                memory.fill(0x503D34, 0x90, 2, true)
                writeMemory(0x4D89DB, 4, 0x498D03EB, true)--on sounds
                callFunction(0x507430, 0, 0)
            elseif ini.ugenrl_main.mode == 2 then
                memory.hex2bin("752D", 0x503D34, 2)
                writeMemory(0x4D89DB, 4, 0x498D03EB, true)--on sounds
                callFunction(0x507430, 0, 0)
            end
        end
    end
    
    if fnc == "Recolorer" or fnc == "all" then
            if preset["Recolorer"]["Recolorer"] then

                local function convert_color(value)
                    local a, r, g, b = explode_argb(value)
                    return tonumber(("0xFF%06X"):format(join_argb(0, b, g, r)))  -- Формируем новое значение в формате ABGR с фиксированным альфа-каналом
                end
                
                memory.write(0xBAB22C, convert_color(preset["Recolorer"]["Health"]), 4, false)
                memory.write(0xBAB230, convert_color(preset["Recolorer"]["Money"]), 4, false)
                memory.write(0xBAB244, convert_color(preset["Recolorer"]["Stars"]), 4, false)
                memory.write(0xBAB23C, convert_color(preset["Recolorer"]["Armor"]), 4, false)
                memory.write(0xBAB238, convert_color(preset["Recolorer"]["Patrons"]), 4, false)

                memory.write(sampGetBase() + ((get_samp_version() == "r1") and 0x68B0C or 0x6CA7C), preset["Recolorer"]["PlayerHealth"], 4, true)
                memory.write(sampGetBase() + ((get_samp_version() == "r1") and 0x68B33 or 0x6CAA3), preset["Recolorer"]["PlayerHealth2"], 4, true)

                memory.write(sampGetBase() + ((get_samp_version() == "r1") and 0x68DD5 or 0x6CD45), preset["Recolorer"]["PlayerArmor"], 4, true)
                memory.write(sampGetBase() + ((get_samp_version() == "r1") and 0x68E00 or 0x6CD70), preset["Recolorer"]["PlayerArmor2"], 4, true)

            
            else
                if fnc ~= "all" then
                    writeMemory(0xBAB22C, 4, -14870092, true)
                    writeMemory(0xBAB230, 4, -13866954, true)
                    writeMemory(0xBAB244, 4, -15703408, true)
                    writeMemory(0xBAB23C, 4, -1973791, true)
                    writeMemory(0xBAB238, 4, -930900, true)

                    writeMemory(sampGetBase() + ((get_samp_version() == "r1") and 0x68B0C or 0x6CA7C), 4, -2088157, true)
                    writeMemory(sampGetBase() + ((get_samp_version() == "r1") and 0x68B33 or 0x6CAA3), 4, -2109489, true)
                end
            end
    end



    if fnc == "PatchDuck" or fnc == "all" then
        if ini.settings.patchduck then
            writeMemory(0x692649+1, 1, 6, true)--patch anim duck
        else
            writeMemory(0x692649+1, 1, 8, true)--patch anim duck
        end
    end
    if fnc == "AntiCrash" or fnc == "all" then
        if ini.settings.anticrash then
            if get_samp_version() == "r1" then
                local base = sampGetBase() + 0x5CF2C
                writeMemory(base, 4, 0x90909090, true)
                base = base + 4
                writeMemory(base, 1, 0x90, true)
                base = base + 9
                writeMemory(base, 4, 0x90909090, true)
                base = base + 4
                writeMemory(base, 1, 0x90, true)
            elseif get_samp_version() == "r3" then
                local base = sampGetBase() + 0x602CC
                writeMemory(base, 4, 0x90909090, true)
                base = base + 4
                writeMemory(base, 1, 0x90, true)
                base = base + 9
                writeMemory(base, 4, 0x90909090, true)
                base = base + 4
                writeMemory(base, 1, 0x90, true)
            end
        end
    end
    if fnc == "FixArrowPassMotoBike" or fnc == "all" then
        if ini.settings.FixArrowPassMotoBike then
            memory.fill(0x6B795F, 0x90, 20, true)
        else
            if fnc ~= "all" then
                memory.hex2bin("0F84FF0200008B866404000085C00F85F1020000", 0x6B795F, 20)
            end
        end
    end
    if fnc == "InterfaceElementEditor" or fnc == "all" then
        writeMemory(0xEDDFAF, 4, representFloatAsInt(preset["MenuPause"]["speedinputsmap"]), true)
        local MapOptionInputs = {
            [1] = 0x577679+2, [2] = 0x5779A8+2,
            [3] = 0x577E70+2, [4] = 0x578320+2,
            [5] = 0x5784B5+2, [6] = 0x578650+2
        }
        for i = 1, #MapOptionInputs do
            writeMemory(MapOptionInputs[i], 4, 0xEDDFAF, true)
        end

        if preset["MenuPause"]["mapzoom"] then
            memory_setfloat(5719357, tonumber(preset["MenuPause"]["mapzoomvalue"]), true)
        else
            memory_setfloat(5719357, 1000.0, true)
        end

        if preset["MenuPause"]["arrowicon_menu"] then
            writeMemory(0x57A5B7, 4, 0x00, true)
        else
            writeMemory(0x57A5B7, 4, 0xFF, true)--disable arrow menu icon left
        end

        writeMemory(0x5799AC+1, 1, preset["MenuPause"]["fontmenubasestyle"], true) -- стиль основного шрифта меню
        writeMemory(0x573F6D+1, 1, preset["MenuPause"]["fontmenubasestyle"], true) -- стиль основного шрифта меню
        writeMemory(0x57958A+1, 1, preset["MenuPause"]["fontmenuheaderstyle"], true) -- стиль шрифта заголовка меню
        writeMemory(0x57A20A+1, 1, preset["MenuPause"]["fontmenutumblerstyle"], true) -- стиль шрифта тумблеров в меню



        if preset["MenuPause"]["gxtEntryEditor"] then
            local RusToGame = function(text)
                local convtbl = {[230]=155,[231]=159,[247]=164,[234]=107,[250]=144,[251]=168,[254]=171,[253]=170,[255]=172,[224]=97,[240]=112,[241]=99,[226]=162,[228]=154,[225]=151,[227]=153,[248]=165,[243]=121,[184]=101,[235]=158,[238]=111,[245]=120,[233]=157,[242]=166,[239]=163,[244]=63,[237]=174,[229]=101,[246]=160,[236]=175,[232]=156,[249]=161,[252]=169,[215]=141,[202]=75,[204]=77,[220]=146,[221]=147,[222]=148,[192]=65,[193]=128,[209]=67,[194]=139,[195]=130,[197]=69,[206]=79,[213]=88,[168]=69,[223]=149,[207]=140,[203]=135,[201]=133,[199]=136,[196]=131,[208]=80,[200]=133,[198]=132,[210]=143,[211]=89,[216]=142,[212]=129,[214]=137,[205]=72,[217]=138,[218]=167,[219]=145}
                local result = {}
                for i = 1, #text do
                    local c = text:byte(i)
                    result[i] = string.char(convtbl[c] or c)
                end
                return table.concat(result)
            end
            
            local beginText = preset["MenuPause"]["useMynameInBeginMenu"] and sampGetPlayerNickname(select(2, sampGetPlayerIdByCharHandle(PLAYER_PED))) or preset["MenuPause"]["beginText"]
            setGxtEntry("FET_PAU", RusToGame(beginText))
            setGxtEntry("FEP_RES", RusToGame(preset["MenuPause"]["resume"]))
            setGxtEntry("FEH_SGA", RusToGame(preset["MenuPause"]["start_new_game"]))
            setGxtEntry("FEH_MAP", RusToGame(preset["MenuPause"]["map"]))
            setGxtEntry("FEP_STA", RusToGame(preset["MenuPause"]["stats"]))
            setGxtEntry("FEH_BRI", RusToGame(preset["MenuPause"]["brief"]))
            setGxtEntry("FEP_OPT", RusToGame(preset["MenuPause"]["settings"]))
            setGxtEntry("FEP_QUI", RusToGame(preset["MenuPause"]["quitGame"]))
        end
        

        local sizeiconmap = {
            [1] = { mem = 0x586047, nmem = 0xCB0650, val = preset["Radar"]["osnov_icon"], sval = 8.0 }, --Иконки
            [2] = { mem = 0x586060, nmem = 0xCB0655, val = preset["Radar"]["osnov_icon"], sval = 8.0 }, --Иконки
            [3] = { mem = 0x584192, nmem = 0xCB0665, val = 0.0015625 / preset["Radar"]["quadro_icon_size"], sval = 0.0015625 }, -- X  Квадртаные игроки
            [4] = { mem = 0x5841B2, nmem = 0xCB0670, val = 0.00203125 / preset["Radar"]["quadro_icon_size"], sval = 0.00203125 }, -- Y Квадртаные игроки
            [5] = { mem = 0x58410D, nmem = 0xCB0675, val = 0.0016471354 / preset["Radar"]["quadro_icon_border"], sval = 0.0016471354}, -- Обводка X Квадртаные игроки
            [6] = { mem = 0x58412D, nmem = 0xCB0680, val = 0.00214843762 / preset["Radar"]["quadro_icon_border"], sval = 0.00214843762}, -- Обводка Y Квадртаные игроки
            [7] = { mem = 0x5842E8, nmem = 0xCB0685, val = 0.0015625 / preset["Radar"]["trianglen_icon_size"], sval = 0.0015625 }, -- Треугольные игроки вниз X
            [8] = { mem = 0x5842C8, nmem = 0xCB0690, val = 0.00203125 / preset["Radar"]["trianglen_icon_size"], sval = 0.00203125 }, -- Треугольные игроки вниз Y
            [9] = { mem = 0x58424B, nmem = 0xCB0695, val = 0.0016471354 / preset["Radar"]["trianglen_icon_border"], sval = 0.0016471354}, -- Обводка X Треугольные игроки вниз
            [10] = { mem = 0x584209, nmem = 0xCB0700, val = 0.00214843762 / preset["Radar"]["trianglen_icon_border"], sval = 0.00214843762}, -- Обводка Y Треугольные игроки вниз
            [11] = { mem = 0x584436, nmem = 0xCB0705, val = 0.0015625 / preset["Radar"]["trianglev_icon_size"], sval = 0.0015625 }, -- Треугольные игроки вверх X
            [12] = { mem = 0x58440E, nmem = 0xCB0710, val = 0.00203125 / preset["Radar"]["trianglev_icon_size"], sval = 0.00203125}, -- Треугольные игроки вверх Y
            [13] = { mem = 0x58439E, nmem = 0xCB0715, val = 0.0016471354 / preset["Radar"]["trianglev_icon_border"], sval = 0.0016471354}, -- Треугольные игроки вверх  Обводка X
            [14] = { mem = 0x584348, nmem = 0xCB0720, val = 0.00214843762 / preset["Radar"]["trianglev_icon_border"], sval = 0.00214843762}, -- Треугольные игроки вверх  Обводка Y
            [15] = { mem = 0x5886DC, nmem = 0xCB0725, val = preset["Radar"]["player_icon_size"], sval = 8.0 }, --Игрок на карте
            [16] = { mem = 0x584A02, nmem = 0xCB0730, val = preset["Radar"]["arrowmap_size"], sval = 25.0 }, --иконка arrow X 25 std
            [17] = { mem = 0x584A1A, nmem = 0xCB0735, val = preset["Radar"]["arrowmap_size"], sval = 25.0 }, --иконка arrow Y 25 std
        }
        if preset["Radar"]["smalliconsradar"] then
            for i = 1, #sizeiconmap do
                memory_setfloat(sizeiconmap[i]["nmem"], sizeiconmap[i]["val"], true)-- пишем значение в свободную память
                memory.write(sizeiconmap[i]["mem"], sizeiconmap[i]["nmem"], 4, true)--переврайт на свободную память
            end
        else
            for i = 1, #sizeiconmap do
                memory_setfloat(sizeiconmap[i]["nmem"], sizeiconmap[i]["sval"], true)-- пишем значение в свободную память
                memory.write(sizeiconmap[i]["mem"], sizeiconmap[i]["nmem"], 4, true)--переврайт на свободную память
            end
        end

        if preset["Radar"]["radrarnorth"] then
            memory.fill(0x588188, 0x90, 5, true)
        else
            memory.hex2bin('E863DEFFFF', 0x588188, 5)
        end

        writeMemory(0x58F57E+1, 1, preset["Money"]["fontmoneystyle"], true)

        writeMemory(0x58F58D, 1, preset["Money"]["fontmoneyborder"], true)

        if preset["Money"]["animmoney"] == 0 then
            memory.write(5707667, 138, 1, true)
        elseif preset["Money"]["animmoney"] == 1 then
            memory.write(5707667, 137, 1, true)
        elseif preset["Money"]["animmoney"] == 2 then
            memory.write(5707667, 139, 1, true)
        end

        if preset["Money"]["moneyzerofix"] then
            memory.copy(0x866C94, memory.strptr('$%d'), 6, true)
            memory.copy(0x866C8C, memory.strptr('$-%d'), 6, true)
        else
            memory.copy(0x866C94, memory.strptr('$%08d'), 6, true)
            memory.copy(0x866C8C, memory.strptr('-$%08d'), 6, true)
        end
        
        
        if preset["Patrons"]["EditPatrons"] then
            memory_setfloat(0xCF1010, preset["Patrons"]["posPatronsX"], true) -- pos patrons x 47.0
            memory.write(0x58FA10 + 2, 0xCF1010, 4, true) -- pos patrons x 47.0

            memory_setfloat(0xCF1035, preset["Patrons"]["posPatronsY"], true) -- pos patrons Y 43.0
            memory.write(0x58F9E4+2, 0xCF1035, 4, true)

            memory_setfloat(0xCF1230, preset["Patrons"]["sizePatronsX"], true) -- длинна патрон 0.30000001
            memory.write(0x5894CB+2, 0xCF1230, 4, true)

            memory_setfloat(0xCF2125, preset["Patrons"]["sizePatronsY"], true) -- высота патрон 0.7
            memory.write(0x5894B5+2, 0xCF2125, 4, true)
            

            if preset["Patrons"]["renderammo"] then
                writeMemory(0x589477, 2, 0x5150, true)
            else
                writeMemory(0x589477, 2, 0x5051, true)
            end

            if preset["Patrons"]["singleclip"] then
                writeMemory(0x5893DF, 4, 0x90909090, true)
            else
                writeMemory(0x5893DF, 4, 0x2040BF0F, true)
            end

            if preset["Patrons"]["EternalPatrons"] then
                writeMemory(0x5895EB, 2, 0x9090, true)
                memory.fill(0x589591, 0x90, 6, true)
                
            else
                writeMemory(0x5895EB, 2, 0x557E, true)
                memory.hex2bin("0F84AB000000", 0x589591, 6)
            end
            


            writeMemory(0x58952A+1, 1, preset["Patrons"]["fontammostyle"], true)

        else
            if fnc ~= "all" then
                memory_setfloat(0xCF1010, 47.0, true) -- pos patrons x 47.0
                memory.write(0x58FA10+2, 0xCF1010, 4, true) -- pos patrons x 47.0
    
                memory_setfloat(0xCF1035, 43.0, true) -- pos patrons Y 43.0
                memory.write(0x58F9E4+2, 0xCF1035, 4, true)
    
                memory_setfloat(0xCF1230, 0.30, true) -- длинна патрон 0.30000001
                memory.write(0x5894CD, 0xCF1230, 4, true)
    
                memory_setfloat(0xCF2125, 0.70, true) -- высота патрон 0.7
                memory.write(0x5894B5+2, 0xCF2125, 4, true)
                writeMemory(0x58952A+1, 1, 1, true)
                writeMemory(0x589477, 2, 0x5051, true)
            end
        end
        if preset["Health"]["EditHealth"] then

           

            if preset["Health"]["nohealthflick"] then
                writeMemory(0x5892AB, 1, 0, true) --  0 on 10 off
            else
                writeMemory(0x5892AB, 1, 10, true) --  0 on 10 off
            end

            if preset["Health"]["oneHundredAndSixtyHPbar"] then
                writeMemory(0xB793E0, 4, representFloatAsInt(915.0), true)
            else
                writeMemory(0xB793E0, 4, representFloatAsInt(569.0), true)
            end
            memory_setfloat(0xCF1045, -preset["Health"]["posHealthX"], true) -- pos health bar X 141.0
            memory.write(0x58EE85+2, 0xCF1045, 4, true)
    
            memory_setfloat(0xCF1050, preset["Health"]["posHealthY"], true) -- pos health bar Y 77.0
            memory.write(0x58EE66+2, 0xCF1050, 4, true)
    
            memory_setfloat(0xCF1055, preset["Health"]["sizeHealthX"], true) -- длинна полоски хп 109.0
            memory.write(0x5892D8, 0xCF1055, 4, true)
    
            memory_setfloat(0xCF1060, preset["Health"]["sizeHealthY"], true) -- высота полоски хп 9.0
            memory.write(0x589358, 0xCF1060, 4, true)

            memory.write(0x589352+1, preset["Health"]["healthborder"] and 1 or 0--[[ 1 on 0 off]], 1, true) -- обводка здоровья
        else
            if fnc ~= "all" then
                memory_setfloat(0xCF1045, 141.0, true) -- pos health bar X 141.0
                memory.write(0x58EE85+2, 0xCF1045, 4, true)
        
                memory_setfloat(0xCF1050, 77.0, true) -- pos health bar Y 77.0
                memory.write(0x58EE66+2, 0xCF1050, 4, true)
        
                memory_setfloat(0xCF1055, 109.0, true) -- длинна полоски хп 109.0
                memory.write(0x5892D8, 0xCF1055, 4, true)
        
                memory_setfloat(0xCF1060, 9.0, true) -- высота полоски хп 9.0
                memory.write(0x589358, 0xCF1060, 4, true)
                memory.write(0x589352+1, 1--[[ 1 on 0 off]], 1, true) -- обводка здоровья
            end
        end
        
        if preset["Money"]["EditMoney"] then
            
            
            memory_setfloat(0xCF1105, -preset["Money"]["posMoneyX"], true) -- позиция денег X 32.0
            memory.write(0x58F5FA+2, 0xCF1105, 4, true)
    
            memory_setfloat(0xCF1110, preset["Money"]["posMoneyY"], true) -- позиция денег Y 89.0
            memory.write(0x58F5DA+2, 0xCF1110, 4, true)
    
            memory_setfloat(0xCF1115, preset["Money"]["sizeMoneyX"], true) -- длинна денег 0.55000001  
            memory.write(0x58F562+2, 0xCF1115, 4, true)
    
            memory_setfloat(0xCF1120, preset["Money"]["sizeMoneyY"], true) -- высота денег 1.1
            memory.write(0x58F54C+2, 0xCF1120, 4, true)

           
        else
            if fnc ~= "all" then
                memory_setfloat(0xCF1105, 32.0, true) -- позиция денег X 32.0
                memory.write(0x58F5FA+2, 0xCF1105, 4, true)
        
                memory_setfloat(0xCF1110, 89.0, true) -- позиция денег Y 89.0
                memory.write(0x58F5DA+2, 0xCF1110, 4, true)
        
                memory_setfloat(0xCF1115, 0.550, true) -- длинна денег 0.55000001  
                memory.write(0x58F562+2, 0xCF1115, 4, true)
        
                memory_setfloat(0xCF1120, 1.1, true) -- высота денег 1.1
                memory.write(0x58F54C+2, 0xCF1120, 4, true)
            end
        end
        
        if preset["Breath"]["EditBreath"] then
            memory_setfloat(0xCF1125, -preset["Breath"]["posBreathX"], true) -- позиция кислорода X 94.0
            memory.write(0x58F11D+2, 0xCF1125, 4, true)

            memory_setfloat(0xCF1130, preset["Breath"]["posBreathY"], true) -- позиция кислорода Y 62.0
            memory.write(0x58F0FE+2, 0xCF1130, 4, true)

            memory_setfloat(0xCF1135, preset["Breath"]["sizeBreathX"], true) -- размер кислорода X 62.0
            memory.write(0x589233+2, 0xCF1135, 4, true)

            memory_setfloat(0xCF1140, preset["Breath"]["sizeBreathY"], true) -- размер кислорода Y 9.0
            memory.write(0x58921C+2, 0xCF1140, 4, true)
            
            memory.write(0x589206+1, preset["Breath"]["breathborder"] and 1 or 0--[[ 1 on 0 off]], 1, true) -- обводка кислорода

            writeMemory(0x58F0D9, 2, preset["Breath"]["eternalBreath"] and 0x9090 or 0x6474, true) -- вечный кислород
        else
            if fnc ~= "all" then
                memory_setfloat(0xCF1130, 94.0, true) -- позиция кислорода X 94.0
                memory.write(0x58F11D+2, 0xCF1130, 4, true)

                memory_setfloat(0xCF1135, 62.0, true) -- позиция кислорода Y 62.0
                memory.write(0x58F0FE+2, 0xCF1135, 4, true)

                memory_setfloat(0xCF1140, 9.0, true) -- размер кислорода Y 9.0
                memory.write(0x58921C+2, 0xCF1140, 4, true)
            end
        end
        
        if preset["Armor"]["EditArmor"] then

            if preset["Armor"]["eternalArmor"] then
                memory.fill(0x5890DC, 0x90, 6, true)
            else
                if fnc ~= "all" then
                    memory.hex2bin("0F85A1000000", 0x5890DC, 6)
                end
            end

           

            memory_setfloat(0xCF1145, -preset["Armor"]["posArmorX"], true) -- позиция брони X 94.0
            memory.write(0x58EF57+2, 0xCF1145, 4, true)

            memory_setfloat(0xCF1150, preset["Armor"]["posArmorY"], true) -- позиция брони Y 48.0
            memory.write(0x58EF38+2, 0xCF1150, 4, true)

            memory_setfloat(0xCF1155, preset["Armor"]["sizeArmorX"], true) -- размер брони X 62.0
            memory.write(0x58915B+2, 0xCF1155, 4, true)

            memory_setfloat(0xCF1160, preset["Armor"]["sizeArmorY"], true) -- размер брони Y 9.0
            memory.write(0x589144+2, 0xCF1160, 4, true)

            memory.write(0x589122+1, preset["Armor"]["armorborder"] and 1 or 0--[[ 1 on 0 off]], 1, true) -- обводка брони
        else
            if fnc ~= "all" then
                memory_setfloat(0xCF1145, 94.0, true) -- позиция брони X 94.0
                memory.write(0x58EF57+2, 0xCF1145, 4, true)
    
                memory_setfloat(0xCF1150, 48.0, true) -- позиция брони Y 48.0
                memory.write(0x58EF38+2, 0xCF1150, 4, true)

                memory_setfloat(0xCF1155, 62.0, true) -- размер брони X 62.0
                memory.write(0x58915B+2, 0xCF1155, 4, true)

                memory_setfloat(0xCF1160, 9.0, true) -- размер брони Y 9.0
                memory.write(0x589144+2, 0xCF1160, 4, true)
            end
        end
        
        if preset["Weapon"]["EditWeapon"] then
            memory_setfloat(0xCF1000, preset["Weapon"]["sizeWeaponX"], true) -- weapon icon size X 47.0
            memory_setfloat(0xCF1005, preset["Weapon"]["sizeWeaponY"], true) -- weapon icon size Y 58.0
            memory.write(0x58D8C9 + 2, 0xCF1000, 4, true) -- weapon icon size X
            memory.write(0x58D894 + 2, 0xCF1005, 4, true) -- weapon icon size Y
            memory.write(0x58D933 + 2, 0xCF1000, 4, true) -- size icon fist x 47.0
            memory.write(0x58D94B + 2, 0xCF1005, 4, true) -- size icon fist y 58.0
            
            memory_setfloat(0xCF1025, -preset["Weapon"]["posWeaponX"], true) -- pos weapon&fist X 32.0
            memory.write(0x58F925+2, 0xCF1025, 4, true)
    
            memory_setfloat(0xCF1030, preset["Weapon"]["posWeaponY"], true) --  pos weapon&fist Y 20.0
            memory.write(0x58F911+2, 0xCF1030, 4, true)
        else
            if fnc ~= "all" then
                memory_setfloat(0xCF1025, 32.0, true) -- pos weapon&fist X 32.0
                memory.write(0x58F925+2, 0xCF1025, 4, true)
        
                memory_setfloat(0xCF1030, 20.0, true) --  pos weapon&fist Y 20.0
                memory.write(0x58F911+2, 0xCF1030, 4, true)

                memory_setfloat(0xCF1000, 47.0, true) -- weapon icon size X 47.0
                memory_setfloat(0xCF1005, 58.0, true) -- weapon icon size Y 58.0
                memory.write(0x58D8C9 + 2, 0xCF1000, 4, true) -- weapon icon size X
                memory.write(0x58D894 + 2, 0xCF1005, 4, true) -- weapon icon size Y
                memory.write(0x58D933 + 2, 0xCF1000, 4, true) -- size icon fist x 47.0
                memory.write(0x58D94B + 2, 0xCF1005, 4, true) -- size icon fist y 58.0


            end
        end
        
        if preset["Wanted"]["EditWanted"] then
            if preset["Wanted"]["eternalwanted"] then
                writeMemory(0x58DD1B, 2, 0x9090, true)
            else
                if fnc ~= "all" then
                    writeMemory(0x58DD1B, 2, 0x097E, true)
                end
            end

            memory_setfloat(0xCAECFA, preset["Wanted"]["spaceWanted"], true)
            writeMemory(0x58DFEB+2, 4, 0xCAECFA, true)
            

            memory_setfloat(0xCF1250, -preset["Wanted"]["posWantedX"], true) -- позиция розыска X 29.0
            memory.write(0x58DD0D+2, 0xCF1250, 4, true)

            memory_setfloat(0xCF1255, preset["Wanted"]["posWantedY"], true) -- позиция розыска Y 114.0
            memory.write(0x58DDFA+2, 0xCF1255, 4, true)
            memory.write(0x58DFB1+2, 0xCF1255, 4, true)

           


            memory_setfloat(0xCF1260, preset["Wanted"]["sizeWantedX"], true) -- размер розыска X 0.60
            memory.write(0x58DD84+2, 0xCF1260, 4, true)
            memory.write(0x58DF77+2, 0xCF1260, 4, true)
            
           
            

            memory_setfloat(0xCF1265, preset["Wanted"]["sizeWantedY"], true) -- размер розыска Y 1.21
            memory.write(0x58DD6E+2, 0xCF1265, 4, true)
            memory.write(0x58DF5B+2, 0xCF1265, 4, true)

        else
            if fnc ~= "all" then
                memory_setfloat(0xCF1250, 29.0, true) -- позиция розыска X 29.0
                memory.write(0x58DD0D+2, 0xCF1250, 4, true)

                memory_setfloat(0xCF1255, 114.0, true) -- позиция розыска Y 114.0
                memory.write(0x58DDFA+2, 0xCF1255, 4, true)

                memory_setfloat(0xCF1275, 12.0, true) -- позиция пустого розыска Y 12.0
                memory.write(0x58DF29+2, 0xCF1275, 4, true)
                

                memory_setfloat(0xCF1260, 0.60, true) -- размер розыска X 0.60
                memory.write(0x58DD84+2, 0xCF1260, 4, true)

                memory_setfloat(0xCF1265, 1.21, true) -- размер розыска Y 1.21
                memory.write(0x58DD6E+2, 0xCF1265, 4, true)
    
            end
        end
        
        if preset["Clock"]["EditClock"] then
            if preset["Clock"]["DrawClock"] then
                memory.hex2bin("253032643A2530326400", 0x859A6C, 10)
                memory.hex2bin("E8DABA1800", 0x58EC21, 5)
            else
                if fnc ~= "all" then
                    memory.hex2bin("00000000000000000000", 0x859A6C, 10)
                    memory.fill(0x58EC21, 0x90, 5, true)
                end
            end
            memory_setfloat(0xCF1280, -preset["Clock"]["posClockX"], true) -- позиция X 32.0
            memory.write(0x58EC14+2, 0xCF1280, 4, true)

            memory_setfloat(0xCF1285, preset["Clock"]["posClockY"], true) -- позиция Y 22.0
            memory.write(0x58EC02+2, 0xCF1285, 4, true)

            memory_setfloat(0xCF1290, preset["Clock"]["sizeClockY"], true) -- размер Y 0.55
            memory.write(0x58EB2F+2, 0xCF1290, 4, true)

            memory_setfloat(0xCF1295, preset["Clock"]["sizeClockX"], true) -- размер X 1.1
            memory.write(0x58EB45+2, 0xCF1295, 4, true)


            writeMemory(0x58EB5A+1, 1, preset["Clock"]["fontstyleclock"], true)-- font style clock

            writeMemory(0x58EB6F+1, 1, preset["Clock"]["fontoutlineclock"], true)

            writeMemory(0x0058EB53+1, 1, 1, true)

    
        else
            if fnc ~= "all" then
                memory_setfloat(0xCF1280, 32.0, true) -- позиция X 32.0
                memory.write(0x58EC14+2, 0xCF1280, 4, true)

                memory_setfloat(0xCF1285, 22.0, true) -- позиция Y 22.0
                memory.write(0x58EC02+2, 0xCF1285, 4, true)

                memory_setfloat(0xCF1290, 1.1, true) -- размер Y 0.55
                memory.write(0x58EB2F+2, 0xCF1290, 4, true)
    
                memory_setfloat(0xCF1295, 0.55, true) -- размер X 1.1
                memory.write(0x58EB45+2, 0xCF1295, 4, true)

            end
        end
        writeMemory(0x5864BC+1, 1, preset["Radar"]["radaralpha"], true)

        if preset["Radar"]["radar_color_fix"] then
            memory.write(0x58A798, 255, 1, true)
            memory.write(0x58A790, 255, 1, true)
            memory.write(0x58A78E, 255, 1, true)
            memory.write(0x58A89A, 255, 1, true)
            memory.write(0x58A896, 255, 1, true)
            memory.write(0x58A894, 255, 1, true)
            memory.write(0x58A8EE, 255, 1, true)
            memory.write(0x58A8E6, 255, 1, true)
            memory.write(0x58A8DE, 255, 1, true)
            memory.write(0x58A9A2, 255, 1, true)
            memory.write(0x58A99A, 255, 1, true)
            memory.write(0x58A996, 255, 1, true)
        else
            if fnc ~= "all" then
                memory.write(0x58A798, 0, 1, true)
                memory.write(0x58A790, 0, 1, true)
                memory.write(0x58A78E, 0, 1, true)
                memory.write(0x58A89A, 0, 1, true)
                memory.write(0x58A896, 0, 1, true)
                memory.write(0x58A894, 0, 1, true)
                memory.write(0x58A8EE, 0, 1, true)
                memory.write(0x58A8E6, 0, 1, true)
                memory.write(0x58A8DE, 0, 1, true)
                memory.write(0x58A9A2, 0, 1, true)
                memory.write(0x58A99A, 0, 1, true)
                memory.write(0x58A996, 0, 1, true)
            end
        end

        if preset["Radar"]["radardisc"] then
            writeMemory(0x58A788+1, 1, 0, true)
            writeMemory(0x58A8D8+1, 1, 0, true)
            writeMemory(0x58A88E+1, 1, 0, true)
            writeMemory(0X58A98E+1, 1, 0, true)
        else
            if fnc ~= "all" then
                writeMemory(0x58A788+1, 1, 0xFF, true)
                writeMemory(0x58A8D8+1, 1, 0xFF, true)
                writeMemory(0x58A88E+1, 1, 0xFF, true)
                writeMemory(0X58A98E+1, 1, 0xFF, true)
            end
        end

        if preset["Radar"]["radarfix"] then
            --fix rounded blips in radar
            local screenX = readMemory(0xC17044, 2, true)
            local screenY = readMemory(0xC17048, 2, true)
            local resolution = getScreenResolution() * 0.0015625;
            local sizeBlips = 1.0
            local constMemX = 0xFFACFF + 15
            local constMemY = 0xFFACFF + 20

            local idealX = (sizeBlips / screenX) * resolution * 1.0
            local idealY = (sizeBlips / screenY) * resolution * 1.0
            writeMemory(constMemX, 4, representFloatAsInt(idealX), false)
            writeMemory(constMemY, 4, representFloatAsInt(idealY), false)

            --[[writeMemory(0x5876D4+2, 4, constMemX, true)--Blips X
            writeMemory(0x58774B+2, 4, constMemX, true)--Blips X
            writeMemory(0x58780A+2, 4, constMemX, true)--Blips X
            writeMemory(0x58788F+2, 4, constMemX, true)--Blips X
            writeMemory(0x58792E+2, 4, constMemX, true)--Blips X
            writeMemory(0x587A1A+2, 4, constMemX, true)--Blips X
            writeMemory(0x587AAA+2, 4, constMemX, true)--Blips X]]
            writeMemory(0x58808D+2, 4, constMemX, true)--Blips X
            writeMemory(0x5886CC+2, 4, constMemX, true)--Blips X

            --[[writeMemory(0x5876BC+2, 4, constMemY, true)--Blips Y
            writeMemory(0x587733+2, 4, constMemY, true)--Blips Y
            writeMemory(0x587916+2, 4, constMemY, true)--Blips Y
            writeMemory(0x587A02+2, 4, constMemY, true)--Blips Y
            writeMemory(0x587A92+2, 4, constMemY, true)--Blips Y
            writeMemory(0x588060+2, 4, constMemY, true)--Blips Y
            writeMemory(0x588294+2, 4, constMemY, true)--Blips Y]]
            writeMemory(0x58603F+2, 4, constMemX, true)--Blips X
            writeMemory(0x586058+2, 4, constMemY, true)--Blips Y


            --=========================================
            memory_setfloat(0xCAE000, preset["Radar"]["radarPosX"], true)
            local radarPosX = {
                [1] = 0x58A79B, [2] = 0x5834D4, [3] =0x58A836, [4] = 0x58A8E9, [5] = 0x58A98A,
                [6] = 0x58A469, [7] = 0x58A5E2, [8] = 0x58A6E6, [9] = 0x58A467+2,
            }
            for i = 0, #radarPosX do
                writeMemory(radarPosX[i], 4, 0xCAE000, true)
            end

            memory_setfloat(0xCAE005, preset["Radar"]["radarPosY"], true)
            local radarPosY = {
                [1] = 0x58A7C7, [2] = 0x58A868, [3] = 0x58A913, [4] = 0x58A9C7, [5] = 0x583500,
                [6] = 0x58A499, [7] = 0x58A60E, [8] = 0x58A71E, [9] = 0x58A497+2,
            }
            for i = 0, #radarPosY do
                writeMemory(radarPosY[i], 4, 0xCAE005, true)
            end

            if preset["Radar"]["Type"] ~= 1 then
                memory_setfloat(0xCAE010, preset["Radar"]["radarWidth"], true)
                local radarWidth = {
                    [1] = 0x58A47D, [2] = 0x58A632, [3] = 0x58A6AB, [4] = 0x58A70E, [5] = 0x58A801,
                    [6] = 0x58A8AB, [7] = 0x58A921, [8] = 0x58A9D5, [9] = 0x5834F6, [10] = 0x58A47B+2,
                }
                for i = 0, #radarWidth do
                    writeMemory(radarWidth[i], 4, 0xCAE010, true)
                end

                memory_setfloat(0xCAE015, preset["Radar"]["radarHeight"], true)
                local radarHeight = {
                    [1] = 0x5834C2, [2] = 0x58A449, [3] = 0x58A7E9, [4] = 0x58A840, [5] = 0x58A943,
                    [6] = 0x58A99D, [7] = 0x58A447+2
                }
                for i = 0, #radarHeight do
                    writeMemory(radarHeight[i], 4, 0xCAE015, true)
                end

                local constMemX = 0xFFACEF
                writeMemory(constMemX, 4, representFloatAsInt(0.0015625), false)
                writeMemory(0x5834BC, 4, constMemX, false)
                writeMemory(0x58A443, 4, constMemX, false)
                writeMemory(0x58A5DA, 4, constMemX, false)
                writeMemory(0x58A6E0, 4, constMemX, false)
                writeMemory(0x58A793, 4, constMemX, false)
                writeMemory(0x58A830, 4, constMemX, false)
                writeMemory(0x58A8E1, 4, constMemX, false)
                writeMemory(0x58A984, 4, constMemX, false)
                writeMemory(0x58A984, 4, constMemX, false)

                local constMemY = 0xFFACEF + 5
                writeMemory(constMemY, 4, representFloatAsInt(0.002232143), false)
                writeMemory(0x5834EC+2, 4, constMemY, false)
                writeMemory(0x58A473+2, 4, constMemY, false)
                writeMemory(0x58A600+2, 4, constMemY, false)
                writeMemory(0x58A69E+2, 4, constMemY, false)
                writeMemory(0x58A704+2, 4, constMemY, false)
                writeMemory(0x58A7B9+2, 4, constMemY, false)
                writeMemory(0x58A85A+2, 4, constMemY, false)
                writeMemory(0x58A909+2, 4, constMemY, false)
                writeMemory(0x58A9BD+2, 4, constMemY, false)
                writeMemory(0x58A9BD+2, 4, constMemY, false)
                --=====================================================================================
            end
            if preset["Radar"]["Type"] == 2 then
                writeMemory(0x58585A, 4, 0x40180DD8, true)
            else
                writeMemory(0x58585A, 4, 0x8F1C0DD8, true)
            end

            if preset["Radar"]["Type"] == 1 then
                local screenX, screenY = getScreenResolution()
                local resolution = getScreenResolution() * 0.0015625;





                --================================ [ Radar ] ============================================

                local idealX = (preset["Radar"]["roundedRadarSize"] / screenX) * resolution * 0.8
                local constMemX = 0xFFACEF
                writeMemory(constMemX, 4, representFloatAsInt(idealX), false)
                writeMemory(0x5834BC, 4, constMemX, false)
                writeMemory(0x58A443, 4, constMemX, false)
                writeMemory(0x58A5DA, 4, constMemX, false)
                writeMemory(0x58A6E0, 4, constMemX, false)
                writeMemory(0x58A793, 4, constMemX, false)
                writeMemory(0x58A830, 4, constMemX, false)
                writeMemory(0x58A8E1, 4, constMemX, false)
                writeMemory(0x58A984, 4, constMemX, false)
                writeMemory(0x58A984, 4, constMemX, false)

                local constMemY = 0xFFACEF + 5
                local idealY = (preset["Radar"]["roundedRadarSize"] / screenY) * resolution * 1
                writeMemory(constMemY, 4, representFloatAsInt(idealY), false)
                writeMemory(0x5834EC+2, 4, constMemY, false)
                writeMemory(0x58A473+2, 4, constMemY, false)
                writeMemory(0x58A600+2, 4, constMemY, false)
                writeMemory(0x58A69E+2, 4, constMemY, false)
                writeMemory(0x58A704+2, 4, constMemY, false)
                writeMemory(0x58A7B9+2, 4, constMemY, false)
                writeMemory(0x58A85A+2, 4, constMemY, false)
                writeMemory(0x58A909+2, 4, constMemY, false)
                writeMemory(0x58A9BD+2, 4, constMemY, false)
                writeMemory(0x58A9BD+2, 4, constMemY, false)
                --=====================================================================================

                memory_setfloat(0xCAE010, 76.0, true)
                local radarWidth = {
                    [1] = 0x58A47D, [2] = 0x58A632, [3] = 0x58A6AB, [4] = 0x58A70E, [5] = 0x58A801,
                    [6] = 0x58A8AB, [7] = 0x58A921, [8] = 0x58A9D5, [9] = 0x5834F6, [10] = 0x58A47B+2,
                }
                for i = 0, #radarWidth do
                    writeMemory(radarWidth[i], 4, 0xCAE010, true)
                end

                memory_setfloat(0xCAE015, 94.0, true)
                local radarHeight = {
                    [1] = 0x5834C2, [2] = 0x58A449, [3] = 0x58A7E9, [4] = 0x58A840, [5] = 0x58A943,
                    [6] = 0x58A99D, [7] = 0x58A447+2
                }
                for i = 0, #radarHeight do
                    writeMemory(radarHeight[i], 4, 0xCAE015, true)
                end

            end
        

        else
            if fnc ~= "all" then

                memory_setfloat(0xCAE000, 40.0, true)
                local radarPosX = {
                    [1] = 0x58A79B, [2] = 0x5834D4, [3] = 0x58A836, [4] = 0x58A8E9, [5] = 0x58A98A,
                    [6] = 0x58A469, [7] = 0x58A5E2, [8] = 0x58A6E6, [9] = 0x58A467+2,
                }
                for i = 0, #radarPosX do
                    writeMemory(radarPosX[i], 4, 0xCAE000, true)
                end

                memory_setfloat(0xCAE005, 104.0, true)
                local radarPosY = {
                    [1] = 0x58A7C7, [2] = 0x58A868, [3] = 0x58A913, [4] = 0x58A9C7, [5] = 0x583500,
                    [6] = 0x58A499, [7] = 0x58A60E, [8] = 0x58A71E, [9] = 0x58A497+2,
                }
                for i = 0, #radarPosY do
                    writeMemory(radarPosY[i], 4, 0xCAE005, true)
                end

                memory_setfloat(0xCAE010, 76.0, true)
                local radarWidth = {
                    [1] = 0x58A47D, [2] = 0x58A632, [3] = 0x58A6AB, [4] = 0x58A70E, [5] = 0x58A801,
                    [6] = 0x58A8AB, [7] = 0x58A921, [8] = 0x58A9D5, [9] = 0x5834F6, [10] = 0x58A47B+2,
                }
                for i = 0, #radarWidth do
                    writeMemory(radarWidth[i], 4, 0xCAE010, true)
                end

                memory_setfloat(0xCAE015, 94.0, true)
                local radarHeight = {
                    [1] = 0x5834C2, [2] = 0x58A449, [3] = 0x58A7E9, [4] = 0x58A840, [5] = 0x58A943,
                    [6] = 0x58A99D, [7] = 0x58A447+2
                }
                for i = 0, #radarHeight do
                    writeMemory(radarHeight[i], 4, 0xCAE015, true)
                end
    
            end
        end
        checkboxes.radarfix[0] = preset["Radar"]["radarfix"]
    end

    
end

------------------------------------
function imgui.NewInputText(lable, val, width, hint, hintpos)
    local hint = hint and hint or ''
    local hintpos = tonumber(hintpos) and tonumber(hintpos) or 1
    local cPos = imgui.GetCursorPos()
    imgui.PushItemWidth(width)
    local result = imgui.InputText(lable, val, sizeof(val))
    if #str(val) == 0 then
        local hintSize = imgui.CalcTextSize(hint)
        if hintpos == 2 then imgui.SameLine(cPos.x + (width - hintSize.x) / 2)
        elseif hintpos == 3 then imgui.SameLine(cPos.x + (width - hintSize.x - 5))
        else imgui.SameLine(cPos.x + 5) end
        imgui.TextColored(imgui.ImVec4(1.00, 1.00, 1.00, 0.40), tostring(hint))
    end
    imgui.PopItemWidth()
    return result
end

function imgui.Link(link, text)
    text = text or link
    local tSize = imgui.CalcTextSize(text)
    local p = imgui.GetCursorScreenPos()
    local DL = imgui.GetWindowDrawList()
    local col = { imgui.GetColorU32Vec4(imgui.GetStyle().Colors[imgui.Col.Button]), imgui.GetColorU32Vec4(imgui.GetStyle().Colors[imgui.Col.ButtonHovered]) }
    if imgui.InvisibleButton("##" .. link, tSize) then os.execute("explorer " .. link) end
    local color = imgui.IsItemHovered() and col[1] or col[2]
    DL:AddText(p, color, text)
    DL:AddLine(imgui.ImVec2(p.x, p.y + tSize.y), imgui.ImVec2(p.x + tSize.x, p.y + tSize.y), color)
end

-- labels - Array - названия элементов меню
-- selected - imgui.ImInt() - выбранный пункт меню
-- size - imgui.ImVec2() - размер элементов
-- speed - float - скорость анимации выбора элемента (необязательно, по стандарту - 0.2)
-- centering - bool - центрирование текста в элементе (необязательно, по стандарту - false)
function imgui.CustomMenu(labels, selected, size, speed, centering)
    local bool = false
    speed = speed and speed or 0.500
    local radius = size.y * 0.50
    local draw_list = imgui.GetWindowDrawList()
    if LastActiveTime == nil then LastActiveTime = {} end
    if LastActive == nil then LastActive = {} end
    local function ImSaturate(f)
        return f < 0.0 and 0.0 or (f > 1.0 and 1.0 or f)
    end
    for i, v in ipairs(labels) do
        local c = imgui.GetCursorPos()
        local p = imgui.GetCursorScreenPos()
        if imgui.InvisibleButton(v..'##'..i, size) then
            selected[0] = i
            LastActiveTime[v] = os.clock()
            LastActive[v] = true
            bool = true
        end
        imgui.SetCursorPos(c)
        local t = selected[0] == i and 1.0 or 0.0
        if LastActive[v] then
            local time = os.clock() - LastActiveTime[v]
            if time <= 0.3 then
                local t_anim = ImSaturate(time / speed)
                t = selected[0] == i and t_anim or 1.0 - t_anim
            else
                LastActive[v] = false
            end
        end
        local col_bg = imgui.GetColorU32Vec4(selected[0] == i and imgui.ImVec4(0.10, 0.10, 0.10, 0.60) or imgui.ImVec4(0,0,0,0))
        local col_box = imgui.GetColorU32Vec4(selected[0] == i and imgui.ImVec4(ini.logocolor.r, ini.logocolor.g, ini.logocolor.b, ini.logocolor.a) or imgui.ImVec4(0,0,0,0))
        local col_hovered = imgui.GetStyle().Colors[imgui.Col.ButtonHovered]
        local col_hovered = imgui.GetColorU32Vec4(imgui.ImVec4(col_hovered.x, col_hovered.y, col_hovered.z, (imgui.IsItemHovered() and 0.2 or 0)))
        
        if selected[0] == i then draw_list:AddRectFilledMultiColor(imgui.ImVec2(p.x-size.x/6, p.y), imgui.ImVec2(p.x + (radius * 0.65) + t * size.x, p.y + size.y), imgui.GetColorU32Vec4(imgui.ImVec4(icolors.PLeftUp[0], icolors.PLeftUp[1], icolors.PLeftUp[2], icolors.PLeftUp[3])), imgui.GetColorU32Vec4(imgui.ImVec4(icolors.PRightUp[0], icolors.PRightUp[1], icolors.PRightUp[2], icolors.PRightUp[3])), imgui.GetColorU32Vec4(imgui.ImVec4(icolors.PRightDown[0], icolors.PRightDown[1], icolors.PRightDown[2], icolors.PRightDown[3])), imgui.GetColorU32Vec4(imgui.ImVec4(icolors.PLeftDown[0], icolors.PLeftDown[1], icolors.PLeftDown[2], icolors.PLeftDown[3]))) end
        draw_list:AddRectFilled(imgui.ImVec2(p.x-size.x/6, p.y), imgui.ImVec2(p.x + (radius * 0.65) + size.x, p.y + size.y), col_hovered, 0.0)
        imgui.SetCursorPos(imgui.ImVec2(c.x+(centering and (size.x-imgui.CalcTextSize(v).x)/2 or 15), c.y+(size.y-imgui.CalcTextSize(v).y)/2))
        if selected[0] == i then 
            imgui.TextColored(imgui.ImVec4(icolors.ActiveText[0], icolors.ActiveText[1], icolors.ActiveText[2], icolors.ActiveText[3]), v)
        else
            imgui.TextColored(imgui.ImVec4(icolors.PassiveText[0], icolors.PassiveText[1], icolors.PassiveText[2], icolors.PassiveText[3]), v)
        end
        draw_list:AddRectFilled(imgui.ImVec2(p.x, p.y), imgui.ImVec2(p.x+3.5, p.y + size.y), col_box)
        imgui.SetCursorPos(imgui.ImVec2(c.x, c.y+size.y))
    end
    return bool
end


function imgui.CustomSelectable(labels, selected, size, speed, centering)
    local bool = false
    speed = speed and speed or 0.500
    local radius = size.y * 0.50
    local draw_list = imgui.GetWindowDrawList()
    if LastActiveTime == nil then LastActiveTime = {} end
    if LastActive == nil then LastActive = {} end
    local function ImSaturate(f)
        return f < 0.0 and 0.0 or (f > 1.0 and 1.0 or f)
    end
    for i, v in ipairs(labels) do
        local c = imgui.GetCursorPos()
        local p = imgui.GetCursorScreenPos()
        if imgui.InvisibleButton(v..'##'..i, size) then
            selected[0] = i
            LastActiveTime[v] = os.clock()
            LastActive[v] = true
            bool = true
        end
        imgui.SetCursorPos(c)
        local t = selected[0] == i and 1.0 or 0.0
        if LastActive[v] then
            local time = os.clock() - LastActiveTime[v]
            if time <= 0.3 then
                local t_anim = ImSaturate(time / speed)
                t = selected[0] == i and t_anim or 1.0 - t_anim
            else
                LastActive[v] = false
            end
        end
            local col_bg = imgui.GetColorU32Vec4(selected[0] == i and imgui.ImVec4(0.10, 0.10, 0.10, 0.60) or imgui.ImVec4(0,0,0,0))
            local col_box = imgui.GetColorU32Vec4(selected[0] == i and imgui.ImVec4(icolors.ActiveText[0], icolors.ActiveText[1], icolors.ActiveText[2], icolors.ActiveText[3]) or imgui.ImVec4(0,0,0,0))
            local col_hovered = imgui.GetStyle().Colors[imgui.Col.ButtonHovered]
            local col_hovered = imgui.GetColorU32Vec4(imgui.ImVec4(col_hovered.x, col_hovered.y, col_hovered.z, (imgui.IsItemHovered() and 0.2 or 0)))
            
            if selected[0] == i then draw_list:AddRectFilledMultiColor(imgui.ImVec2(p.x-size.x/6, p.y), imgui.ImVec2(p.x + (radius * 0.65) + t * size.x, p.y + size.y), imgui.GetColorU32Vec4(imgui.GetStyle().Colors[imgui.Col.Button]), imgui.GetColorU32Vec4(imgui.GetStyle().Colors[imgui.Col.Button]), imgui.GetColorU32Vec4(imgui.GetStyle().Colors[imgui.Col.Button]), imgui.GetColorU32Vec4(imgui.GetStyle().Colors[imgui.Col.Button])) end
            --if selected[0] == i then draw_list:AddRectFilled(imgui.ImVec2(p.x-size.x, p.y), imgui.ImVec2(p.x + size.x, p.y + size.y), imgui.GetColorU32Vec4(imgui.GetStyle().Colors[imgui.Col.Button]), 0.0) end
            draw_list:AddRectFilled(imgui.ImVec2(p.x-size.x/6, p.y), imgui.ImVec2(p.x + size.x+10, p.y + size.y), col_hovered, 0.0)
            imgui.SetCursorPos(imgui.ImVec2(c.x+(centering and (size.x-imgui.CalcTextSize(v).x)/2 or 15), c.y+(size.y-imgui.CalcTextSize(v).y)/2))
            imgui.TextColored(imgui.ImVec4(imgui.GetStyle().Colors[imgui.Col.Text]), v)
            --draw_list:AddRectFilled(imgui.ImVec2(p.x, p.y), imgui.ImVec2(p.x+3.5, p.y + size.y), col_box)
            imgui.SetCursorPos(imgui.ImVec2(c.x, c.y+size.y))
    end
    return bool
end

function imgui.MainBox(str_id, size, rounding)
    local ImVec2 = imgui.ImVec2
    local DL = imgui.GetWindowDrawList()
    local posS = imgui.GetCursorScreenPos()
    local title = str_id:gsub('##.+$', '')
    local sizeT = imgui.CalcTextSize(title)
    local bgColor = imgui.GetStyle().Colors[imgui.Col.Button]
    local bgColorHover = imgui.GetColorU32Vec4(imgui.ImVec4(bgColor.x, bgColor.y, bgColor.z, 0.7))
    local bgColorNormal = imgui.GetColorU32Vec4(imgui.ImVec4(bgColor.x, bgColor.y, bgColor.z, 0.7))

    imgui.PushStyleColor(imgui.Col.ChildBg, imgui.ImVec4(0, 0, 0, 0))
    imgui.PushStyleVarFloat(imgui.StyleVar.ChildRounding, rounding)
    imgui.PushStyleColor(imgui.Col.Border, imgui.ImVec4(0, 0, 0, 0))

    local posE = ImVec2(posS.x + size.x, posS.y + size.y)
    local mousePos = imgui.GetMousePos()


    DL:AddRectFilledMultiColor(posS, ImVec2(posS.x + size.x, posS.y + size.y),
    imgui.GetColorU32Vec4(imgui.ImVec4(ini.mainBoxColorUP.r, ini.mainBoxColorUP.g, ini.mainBoxColorUP.b, ini.mainBoxColorUP.a)),
    imgui.GetColorU32Vec4(imgui.ImVec4(ini.mainBoxColorUP.r, ini.mainBoxColorUP.g, ini.mainBoxColorUP.b, ini.mainBoxColorUP.a)),
    imgui.GetColorU32Vec4(imgui.ImVec4(ini.mainBoxColor.r, ini.mainBoxColor.g, ini.mainBoxColor.b, ini.mainBoxColor.a)),
    imgui.GetColorU32Vec4(imgui.ImVec4(ini.mainBoxColor.r, ini.mainBoxColor.g, ini.mainBoxColor.b, ini.mainBoxColor.a)))

    

    imgui.BeginChild(str_id, size, true)
    imgui.PopStyleColor(2)
    imgui.PopStyleVar()
end


local active_slider_id, alt_active_slider_id = nil, nil

function imgui.CustomSlider(str_id, value, min, max, sformat, width)
    local width = width or 100
    local DL = imgui.GetWindowDrawList()
    local p = imgui.GetCursorScreenPos()

    local function bringVec4To(from, to, start_time, duration)
        local timer = os.clock() - start_time
        if timer <= duration then
            local count = timer / (duration / 100)
            return imgui.ImVec4(
                from.x + (count * (to.x - from.x) / 100),
                from.y + (count * (to.y - from.y) / 100),
                from.z + (count * (to.z - from.z) / 100),
                from.w + (count * (to.w - from.w) / 100)
            ), true
        end
        return to, false
    end

    UI_CUSTOM_SLIDER = UI_CUSTOM_SLIDER or {}
    UI_CUSTOM_SLIDER[str_id] = UI_CUSTOM_SLIDER[str_id] or {active = false, hovered = false, start = 0}

    imgui.InvisibleButton(str_id, imgui.ImVec2(width, 20))
    local isActive, isHovered = imgui.IsItemActive(), imgui.IsItemHovered()
    UI_CUSTOM_SLIDER[str_id].active, UI_CUSTOM_SLIDER[str_id].hovered = isActive, isHovered

    if isActive then
        if imgui.GetIO().KeyAlt then alt_active_slider_id = str_id else active_slider_id = str_id end
    else
        if active_slider_id == str_id then active_slider_id = nil end
        if alt_active_slider_id == str_id and not imgui.GetIO().KeyAlt then alt_active_slider_id = nil end
    end

    local colorPadding = bringVec4To(
        isHovered and imgui.ImVec4(0.3, 0.3, 0.3, 0.8) or imgui.ImVec4(0.95, 0.95, 0.95, 0.8),
        isHovered and imgui.ImVec4(0.95, 0.95, 0.95, 0.8) or imgui.ImVec4(0.3, 0.3, 0.3, 0.8),
        UI_CUSTOM_SLIDER[str_id].start, 0.2
    )

    local isAltPressed, mouseDown = imgui.GetIO().KeyAlt, imgui.IsMouseDown(0)
    local isInteger, step = (math.floor(min) == min) and (math.floor(max) == max), (max - min) / (width * 80)
    if isInteger then step = 1 end

    if ((str_id == active_slider_id and not isAltPressed) or (str_id == alt_active_slider_id and isAltPressed)) and mouseDown then
        local c, delta = imgui.GetMousePos(), imgui.GetIO().MouseDelta.x
        if isAltPressed then
            local v = value[0] + delta * step
            value[0] = math.max(min, math.min(max, isInteger and math.floor(v + 0.5) or v))
        else
            if c.x - p.x >= 0 and c.x - p.x <= width then
                local s, pr, step = c.x - p.x - 10, (c.x - p.x - 10) / (width - 20), (max - min) / (width * 100)
                local v = min + math.floor((max - min) * pr / step + 0.5) * step
                value[0] = math.max(min, math.min(max, isInteger and math.floor(v + 0.5) or v))
            end
        end
    end

    local posCircleX = p.x + 7.5 + (width - 10) / (max - min) * (value[0] - min)
    local eCol, brightness = imgui.GetStyle().Colors[imgui.Col.FrameBg], 0.05
    local triangleColor = imgui.ImVec4(eCol.x, eCol.y, eCol.z, 1.0)
    if isHovered then triangleColor = imgui.ImVec4(eCol.x + brightness, eCol.y + brightness, eCol.z + brightness, 1.0) end

    if (str_id == active_slider_id and isAltPressed) or (str_id == alt_active_slider_id and isAltPressed) then
        DL:AddRectFilledMultiColor(
            imgui.ImVec2(p.x, p.y + 7), imgui.ImVec2(p.x + width, p.y + 14), 
            imgui.GetColorU32Vec4(imgui.GetStyle().Colors[imgui.Col.Button]), 
            imgui.GetColorU32Vec4(imgui.GetStyle().Colors[imgui.Col.Button]), 
            imgui.GetColorU32Vec4(imgui.GetStyle().Colors[imgui.Col.Button]), 
            imgui.GetColorU32Vec4(imgui.GetStyle().Colors[imgui.Col.Button])
        )
        local arrowSize, halfArrowSize, midY, leftX, rightX = 10, 5, p.y + 10, p.x, p.x + width

        DL:AddLine(imgui.ImVec2(leftX, midY - halfArrowSize), imgui.ImVec2(leftX + arrowSize, midY), imgui.GetColorU32Vec4(triangleColor), 1)
        DL:AddLine(imgui.ImVec2(leftX, midY + halfArrowSize), imgui.ImVec2(leftX + arrowSize, midY), imgui.GetColorU32Vec4(triangleColor), 1)
        DL:AddLine(imgui.ImVec2(leftX, midY - halfArrowSize), imgui.ImVec2(leftX, midY + halfArrowSize), imgui.GetColorU32Vec4(triangleColor), 1)
        DL:AddLine(imgui.ImVec2(rightX, midY - halfArrowSize), imgui.ImVec2(rightX - arrowSize, midY), imgui.GetColorU32Vec4(triangleColor), 1)
        DL:AddLine(imgui.ImVec2(rightX, midY + halfArrowSize), imgui.ImVec2(rightX - arrowSize, midY), imgui.GetColorU32Vec4(triangleColor), 1)
        DL:AddLine(imgui.ImVec2(rightX, midY - halfArrowSize), imgui.ImVec2(rightX, midY + halfArrowSize), imgui.GetColorU32Vec4(triangleColor), 1)
    else
        DL:AddRectFilledMultiColor(
            imgui.ImVec2(p.x, p.y + 7), imgui.ImVec2(p.x + width, p.y + 14), 
            imgui.GetColorU32Vec4(imgui.GetStyle().Colors[imgui.Col.Button]), 
            imgui.GetColorU32Vec4(imgui.GetStyle().Colors[imgui.Col.FrameBg]), 
            imgui.GetColorU32Vec4(imgui.GetStyle().Colors[imgui.Col.FrameBg]), 
            imgui.GetColorU32Vec4(imgui.GetStyle().Colors[imgui.Col.Button])
        )
        -- Параметры круга
        local circleRadius = 10 -- Радиус круга
        local circleSegments = 256 -- Количество сегментов для сглаживания круга
        local outlineThickness = 1 -- Толщина обводки

        -- Рисуем основное тело круга
        DL:AddCircleFilled(
            imgui.ImVec2(posCircleX, p.y + 10), -- Позиция круга (по центру высоты слайдера)
            circleRadius, -- Радиус круга
            imgui.GetColorU32Vec4(triangleColor), -- Цвет круга
            circleSegments -- Количество сегментов для сглаживания
        )

        -- Рисуем обводку
        DL:AddCircle(
            imgui.ImVec2(posCircleX, p.y + 10), -- Позиция круга
            circleRadius, -- Радиус круга
            imgui.GetColorU32Vec4(imgui.GetStyle().Colors[imgui.Col.WindowBg]), -- Цвет обводки
            circleSegments, -- Количество сегментов
            outlineThickness -- Толщина обводки
        )
    end

    DL:AddText(imgui.ImVec2(p.x + width + 10, p.y), imgui.GetColorU32Vec4(imgui.GetStyle().Colors[imgui.Col.Text]), string.format(sformat, value[0]))
    return UI_CUSTOM_SLIDER[str_id].active
end



CloseButton = function(text, value, pos)
    imgui.SetCursorPos(pos)
	local result = imgui.InvisibleButton("##texthyeta", imgui.ImVec2(20, 20))
	if result then
		value[0] = false
	end
	local hovered = imgui.IsItemHovered()
    local col = hovered and imgui.GetStyle().Colors[imgui.Col.Button] or imgui.GetStyle().Colors[imgui.Col.Text]
    imgui.SetCursorPos(pos)
    imgui.PushFont(fonts[28])
    imgui.PushFont(iconFont)
    imgui.PushStyleColor(imgui.Col.Text, col)
    imgui.Text(fa.ICON_FA_SIGN_OUT_ALT)

    imgui.PopStyleColor()
    imgui.PopFont()
    imgui.PopFont()

	return result
end

function imgui.Hint(text, delay, action)
    if imgui.IsItemHovered() then
        if go_hint == nil then go_hint = os.clock() + (delay and delay or 0.0) end
        local alpha = (os.clock() - go_hint) * 5
        if os.clock() >= go_hint then
            imgui.PushStyleVarVec2(imgui.StyleVar.WindowPadding, imgui.ImVec2(10, 10))
            imgui.PushStyleVarFloat(imgui.StyleVar.Alpha, (alpha <= 1.0 and alpha or 1.0))
                imgui.PushStyleColor(imgui.Col.PopupBg, imgui.ImVec4(0.11, 0.11, 0.11, 1.00))
                    imgui.BeginTooltip()
                    imgui.PushTextWrapPos(460)
                    imgui.PushFont(fonts[18])
                    imgui.TextColored(imgui.GetStyle().Colors[imgui.Col.ButtonHovered], u8'Подсказка:')
                   
                    imgui.TextUnformatted(text)
                    if action ~= nil then
                        imgui.TextColored(imgui.GetStyle().Colors[imgui.Col.TextDisabled], u8'\n '..action)
                    end
                    if not imgui.IsItemVisible() and imgui.GetStyle().Alpha == 1.0 then go_hint = nil end
                    imgui.PopTextWrapPos()
                    imgui.PopFont()
                    imgui.EndTooltip()
                imgui.PopStyleColor()
            imgui.PopStyleVar(2)
        end
    end
end

function Im_Update()
	local i = NUMWEATHERS * CTimeCycle.GetCurrentHourTimeId() + CurrWeather[0]
	Im.Hours 					= new.int(Hours[0])
	Im.Mins 					= new.int(Minutes[0])
	Im.Seconds 					= new.int(Seconds[0])
	Im.TimeScale 				= new.int(TimeScale[0])
	Im.AmbRGB 					= imgui.new.float[3](CTimeCycle.m_nAmbientRed[i] /255, CTimeCycle.m_nAmbientGreen[i] /255, CTimeCycle.m_nAmbientBlue[i] /255)
	Im.AmbObjRGB 				= imgui.new.float[3](CTimeCycle.m_nAmbientRed_Obj[i] / 255, CTimeCycle.m_nAmbientGreen_Obj[i] / 255, CTimeCycle.m_nAmbientBlue_Obj[i] / 255)
	Im.SkyTopRGB 				= imgui.new.float[3](CTimeCycle.m_nSkyTopRed[i] / 255, CTimeCycle.m_nSkyTopGreen[i] / 255, CTimeCycle.m_nSkyTopBlue[i] / 255)
	Im.SkyBottomRGB 			= imgui.new.float[3](CTimeCycle.m_nSkyBottomRed[i] / 255, CTimeCycle.m_nSkyBottomGreen[i] / 255, CTimeCycle.m_nSkyBottomBlue[i] / 255)
	Im.SunCoreRGB 				= imgui.new.float[3](CTimeCycle.m_nSunCoreRed[i] / 255, CTimeCycle.m_nSunCoreGreen[i] / 255, CTimeCycle.m_nSunCoreBlue[i] / 255)
	Im.SunCoronaRGB 			= imgui.new.float[3](CTimeCycle.m_nSunCoronaRed[i] / 255, CTimeCycle.m_nSunCoronaGreen[i] / 255, CTimeCycle.m_nSunCoronaBlue[i] / 255)
	Im.SunSz 					= new.int(CTimeCycle.m_fSunSize[i])
	Im.SpriteSz 				= new.int(CTimeCycle.m_fSpriteSize[i])
	Im.SpriteBrght 				= new.int(CTimeCycle.m_fSpriteBrightness[i])
	Im.ShadowStr 				= new.int(CTimeCycle.m_nShadowStrength[i])
	Im.PoleShadowStr 			= new.int(CTimeCycle.m_nPoleShadowStrength[i])
	Im.LightShadowStrength 		= new.int(CTimeCycle.m_nLightShadowStrength[i])
	Im.FarClip 					= new.int(CTimeCycle.m_fFarClip[i])
	Im.FogStart 				= new.int(CTimeCycle.m_fFogStart[i])
	Im.LightsOnGroundBrightness = new.int(CTimeCycle.m_fLightsOnGroundBrightness[i])
	Im.LowCloudsRGB 			= imgui.new.float[3](CTimeCycle.m_nLowCloudsRed[i] / 255, CTimeCycle.m_nLowCloudsGreen[i] / 255, CTimeCycle.m_nLowCloudsBlue[i] / 255)
	Im.FluffyCloudsBotttomRGB 	= imgui.new.float[3](CTimeCycle.m_nFluffyCloudsBottomRed[i] / 255, CTimeCycle.m_nFluffyCloudsBottomGreen[i] / 255, CTimeCycle.m_nFluffyCloudsBottomBlue[i] / 255)
	Im.WaterRGBA 				= imgui.new.float[4](CTimeCycle.m_fWaterRed[i] / 255, CTimeCycle.m_fWaterGreen[i] / 255, CTimeCycle.m_fWaterBlue[i] / 255, CTimeCycle.m_fWaterAlpha[i] / 255)
	Im.PostFx1RGBA 				= imgui.new.float[4](CTimeCycle.m_fPostFx1Red[i] / 255, CTimeCycle.m_fPostFx1Green[i] / 255, CTimeCycle.m_fPostFx1Blue[i] / 255, CTimeCycle.m_fPostFx1Alpha[i] / 255)
	Im.PostFx2RGBA 				= imgui.new.float[4](CTimeCycle.m_fPostFx2Red[i] / 255, CTimeCycle.m_fPostFx2Green[i] / 255, CTimeCycle.m_fPostFx2Blue[i] / 255, CTimeCycle.m_fPostFx2Alpha[i] / 255)
	Im.CloudAlpha 				= new.int(CTimeCycle.m_fCloudAlpha[i])
	Im.HighLightMinIntensity 	= new.int(CTimeCycle.m_nHighLightMinIntensity[i])
	Im.WaterFogAlpha 			= new.int(CTimeCycle.m_nWaterFogAlpha[i])
	Im.DirectionalMult 			= new.int(CTimeCycle.m_nDirectionalMult[i])
end

-- Timecyc Stuff
function CTimeCycle.GetCurrentHourTimeId()
	local h = Hours[0]
	local id = nil
	if bTimecyc24h then return h end

	if h < 5 then  id = 0 end
	if h == 5 then  id = 1 end
	if h == 6 then  id = 2 end
	if 7 <= h and h < 12 then  id = 3 end
	if 12 <= h and h < 19 then  id = 4 end
	if h == 19 then  id = 5 end
	if h == 20 or h == 21 then  id = 6 end
	if h == 22 or h == 23 then  id = 7 end
	return id
end


function CTimeCycle.SaveToFile(filename)
    if not doesDirectoryExist(getWorkingDirectory().."\\GameTweaker\\timecyc") then
        createDirectory(getWorkingDirectory().."\\GameTweaker\\timecyc")
    end
	local timecycdat = io.open(getWorkingDirectory().."\\GameTweaker\\timecyc/"..filename .. ".dat", "w")
	local tc = CTimeCycle
	-- timecycdat:write("// TimeCycle created using Timecyc24h Editor\n// Be sure to check "..URL.." for updates!\n")

	for w = 0, NUMWEATHERS - 1 do
		timecycdat:write("//\n" .. "///////////////////////////////////////////" .. weather[w] .. " \n" .. "//\n")

		for h = 0, NUMHOURS - 1 do
			local i = NUMWEATHERS * h + w

			if bTimecyc24h then
				if (h >= 12) then
					if (h == 12) then
						timecycdat:write("// Midday \n")
					else
						timecycdat:write("// " .. (h - 12) .. "PM \n")
					end
				else
					if h == 0 then
						timecycdat:write("// Midnight \n")
					else
						timecycdat:write("// " .. h .. "AM \n")
					end
				end
			else
				if h == 0 then timecycdat:write("// Midnight\n") end
				if h == 1 then timecycdat:write("// 5 AM\n") end
				if h == 2 then timecycdat:write("// 6 AM\n") end
				if h == 3 then timecycdat:write("// 7 AM\n") end
				if h == 4 then timecycdat:write("// Midday\n") end
				if h == 5 then timecycdat:write("// 7 PM\n") end
				if h == 6 then timecycdat:write("// 8 PM\n") end
				if h == 7 then timecycdat:write("// 10 PM\n") end
			end


			-- timecycdat:write("// "..j.." \n")

			if (h == 0 or h == 12 and not bTimecyc24h) then
				timecycdat:write("//\tAmb\t\t\t\t\tAmb_Obj \t\t\t\tDir \t\t\t\t\tSky top\t\t\t\tSky bot\t\t\t\tSunCore\t\t\tSunCorona\t\t\tSunSz\t\tSprSz\tSprBght\t\tShdw\t\t\tLightShd\t\t\tPoleShd\t\t\tFarClp\t\t\tFogSt\t\t\tLightOnGround\t\t\tLowCloudsRGB\t\t\tBottomCloudRGB\t\t\tWaterRGBA\t\t\tAlpha1    RGB1\t\t\tAlpha2    RGB2\t\t\tCloudAlpha\t\t\tIntensityLimit\t\t\tWaterFogAlpha\t\t\tDirMult \n")
			end
			timecycdat:write(
				string.format(
					"\t%d %d %d \t\t" .. -- AmbRGB
					"\t%d %d %d \t\t" .. -- AmbObjRGB
					"\t%d %d %d \t\t" .. -- DirRGB (unused?)
					"\t%d %d %d \t\t" .. -- SkyTopRGB
					"\t%d %d %d \t\t" .. -- SkyBotRGB
					"\t%d %d %d \t\t" .. -- SunCore RGB
					"\t%d %d %d \t\t" .. -- SunCorona RGB
					"\t%.1f\t\t%.1f\t\t%.1f\t\t" .. -- SunSz, SpriteSz, SpriteBrightness
					"\t%d %d %d\t\t" .. -- ShadStrenght, LightShadStreght, PoleShadStrenght
					"\t%.1f\t\t%.1f\t\t%.1f\t\t" .. -- fFarClip, fFogStart, fLightsOnGroundBrightness
					"\t%d %d %d\t\t" .. -- LowCloudsRGB
					"\t%d %d %d\t\t" .. -- FluffyCloudsRGB
					"\t%d %d %d %d\t\t" .. -- WaterRGBA
					"\t%d %d %d %d\t\t" .. -- PostFx1ARGB
					"\t%d %d %d %d\t\t" .. -- PostFx2ARGB
					"\t%d\t%d\t%d\t%.2f\t\t\n", -- CloudAlpha HiLiMinIntensity WaterFogAlpha DirectionalMult
					tc.m_nAmbientRed[i], tc.m_nAmbientGreen[i],	tc.m_nAmbientBlue[i],
					tc.m_nAmbientRed_Obj[i], tc.m_nAmbientGreen_Obj[i],	tc.m_nAmbientBlue_Obj[i],
					255, 255, 255,
					tc.m_nSkyTopRed[i],	tc.m_nSkyTopGreen[i], tc.m_nSkyTopBlue[i],
					tc.m_nSkyBottomRed[i], tc.m_nSkyBottomGreen[i],	tc.m_nSkyBottomBlue[i],
					tc.m_nSunCoreRed[i],tc.m_nSunCoreGreen[i],tc.m_nSunCoreBlue[i],
					tc.m_nSunCoronaRed[i], tc.m_nSunCoronaGreen[i], tc.m_nSunCoronaBlue[i],
					(tc.m_fSunSize[i] - 0.5) / 10.0,(tc.m_fSpriteSize[i] - 0.5) / 10.0,(tc.m_fSpriteBrightness[i] - 0.5) / 10.0,
					tc.m_nShadowStrength[i],tc.m_nLightShadowStrength[i],tc.m_nPoleShadowStrength[i],
					tc.m_fFarClip[i],tc.m_fFogStart[i],	(tc.m_fLightsOnGroundBrightness[i] - 0.5) / 10.0,
					tc.m_nLowCloudsRed[i],tc.m_nLowCloudsGreen[i],tc.m_nLowCloudsBlue[i],
					tc.m_nFluffyCloudsBottomRed[i],tc.m_nFluffyCloudsBottomGreen[i],tc.m_nFluffyCloudsBottomBlue[i],
					tc.m_fWaterRed[i],tc.m_fWaterGreen[i],tc.m_fWaterBlue[i],tc.m_fWaterAlpha[i],
					tc.m_fPostFx1Alpha[i],tc.m_fPostFx1Red[i],tc.m_fPostFx1Green[i],tc.m_fPostFx1Blue[i],
					tc.m_fPostFx2Alpha[i],tc.m_fPostFx2Red[i],tc.m_fPostFx2Green[i],tc.m_fPostFx2Blue[i],
					tc.m_fCloudAlpha[i],tc.m_nHighLightMinIntensity[i],	tc.m_nWaterFogAlpha[i],	tc.m_nDirectionalMult[i] / 100.0
				)
			)
		end
	end
	io.close(timecycdat)
end



function SwitchTheStyle(param)
    param = param or "init"
    imgui.SwitchContext()

    local style = imgui.GetStyle()
    local colors = style.Colors
    local clr = imgui.Col
    local ImVec4 = imgui.ImVec4
    local ImVec2 = imgui.ImVec2
    if param ~= "change" then
        --==[ STYLE ]==--
        imgui.GetStyle().WindowPadding = imgui.ImVec2(3, 3)
        imgui.GetStyle().FramePadding = imgui.ImVec2(3, 3)
        imgui.GetStyle().ItemSpacing = imgui.ImVec2(5, 5)
        imgui.GetStyle().ItemInnerSpacing = imgui.ImVec2(4, 4)
        imgui.GetStyle().TouchExtraPadding = imgui.ImVec2(4, 4)
        imgui.GetStyle().IndentSpacing = 2
        imgui.GetStyle().ScrollbarSize = 10
        imgui.GetStyle().GrabMinSize = 15

        style.AntiAliasedLines = true
        style.AntiAliasedFill = true
        --==[ BORDER ]==--
        imgui.GetStyle().WindowBorderSize = 0
        imgui.GetStyle().ChildBorderSize = 2
        imgui.GetStyle().PopupBorderSize = 1
        imgui.GetStyle().FrameBorderSize = 0
        imgui.GetStyle().TabBorderSize = 1

        --==[ ROUNDING ]==--
        imgui.GetStyle().WindowRounding = 0
        imgui.GetStyle().ChildRounding = 0
        imgui.GetStyle().FrameRounding = 0
        imgui.GetStyle().PopupRounding = 0
        imgui.GetStyle().ScrollbarRounding = 0
        imgui.GetStyle().GrabRounding = 0
        imgui.GetStyle().TabRounding = 0
        --==[ ALIGN ]==--
        imgui.GetStyle().WindowTitleAlign = imgui.ImVec2(0.5, 0.5)
        imgui.GetStyle().ButtonTextAlign = imgui.ImVec2(0.5, 0.5)
        imgui.GetStyle().SelectableTextAlign = imgui.ImVec2(0.5, 0.5)
    end
    
    local eColor = imgui.GetStyle().Colors[imgui.Col.WindowBg]
    --local eColor = imgui.GetColorU32Vec4(imgui.ImVec4(ini.BaseColor.r, ini.BaseColor.g, ini.BaseColor.b, eColor.w))

    colors[clr.WindowBg]               = ImVec4(ini.WindowBG.r, ini.WindowBG.g, ini.WindowBG.b, ini.WindowBG.a)
    colors[clr.FrameBg]                = ImVec4(ini.BaseColor.r, ini.BaseColor.g, ini.BaseColor.b, 0.80)
    colors[clr.FrameBgHovered]         = ImVec4(ini.BaseColor.r, ini.BaseColor.g, ini.BaseColor.b, 0.90)
    colors[clr.FrameBgActive]          = ImVec4(ini.BaseColor.r, ini.BaseColor.g, ini.BaseColor.b, 1.00)
    colors[clr.CheckMark]              = ImVec4(ini.ColorText.r, ini.ColorText.g, ini.ColorText.b, ini.ColorText.a)
    colors[clr.SliderGrab]             = ImVec4(ini.BaseColor.r, ini.BaseColor.g, ini.BaseColor.b, 1.80)
    colors[clr.SliderGrabActive]       = ImVec4(ini.BaseColor.r, ini.BaseColor.g, ini.BaseColor.b, 1.00)
    colors[clr.Button]                 = ImVec4(ini.BaseColor.r, ini.BaseColor.g, ini.BaseColor.b, 0.40)
    colors[clr.ButtonHovered]          = ImVec4(ini.BaseColor.r, ini.BaseColor.g, ini.BaseColor.b, 0.50)
    colors[clr.ButtonActive]           = ImVec4(ini.BaseColor.r, ini.BaseColor.g, ini.BaseColor.b, 0.70)
    colors[clr.Header]                 = ImVec4(ini.BaseColor.r, ini.BaseColor.g, ini.BaseColor.b, 0.80)
    colors[clr.HeaderHovered]          = ImVec4(ini.BaseColor.r, ini.BaseColor.g, ini.BaseColor.b, 0.90)
    colors[clr.HeaderActive]           = ImVec4(ini.BaseColor.r, ini.BaseColor.g, ini.BaseColor.b, 1.0)
    colors[clr.Separator]              = colors[clr.Border]
    colors[clr.SeparatorHovered]       = ImVec4(0.26, 0.59, 0.98, 0.78)
    colors[clr.SeparatorActive]        = ImVec4(0.26, 0.59, 0.98, 1.00)
    colors[clr.ResizeGrip]             = ImVec4(0.26, 0.59, 0.98, 0.25)
    colors[clr.ResizeGripHovered]      = ImVec4(0.26, 0.59, 0.98, 0.67)
    colors[clr.ResizeGripActive]       = ImVec4(0.26, 0.59, 0.98, 0.95)
    colors[clr.TextSelectedBg]         = ImVec4(0.26, 0.59, 0.98, 0.35)
    colors[clr.Text]                   = ImVec4(ini.ColorText.r, ini.ColorText.g, ini.ColorText.b, ini.ColorText.a)
    colors[clr.TextDisabled]           = ImVec4(0.50, 0.50, 0.50, 1.00)
    colors[clr.ChildBg]                = ImVec4(0,0,0,0)
    colors[clr.PopupBg]                = ImVec4(0.08, 0.08, 0.08, 0.94)
    colors[clr.Border]                 = ImVec4(1.0, 1.0, 1.0, 0.10)
    colors[clr.BorderShadow]           = ImVec4(1.00, 1.00, 1.00, 0.07)
    colors[clr.MenuBarBg]              = ImVec4(0.14, 0.14, 0.14, 1.00)
    colors[clr.ScrollbarBg]            = ImVec4(ini.BaseColor.r, ini.BaseColor.g, ini.BaseColor.b, 0.1)
    colors[clr.ScrollbarGrab]          = ImVec4(ini.BaseColor.r, ini.BaseColor.g, ini.BaseColor.b, 0.4)
    colors[clr.ScrollbarGrabHovered]   = ImVec4(ini.BaseColor.r, ini.BaseColor.g, ini.BaseColor.b, 0.5)
    colors[clr.ScrollbarGrabActive]    = ImVec4(ini.BaseColor.r, ini.BaseColor.g, ini.BaseColor.b, 0.7)
    colors[clr.PlotLines]              = ImVec4(ini.ColorNavi.r, ini.ColorNavi.g, ini.ColorNavi.b, ini.ColorNavi.a)
    colors[clr.PlotLinesHovered]       = ImVec4(ini.ColorNavi.r, ini.ColorNavi.g, ini.ColorNavi.b, ini.ColorNavi.a) --ImVec4(ini.СolorFoneImg.r, ini.СolorFoneImg.g, ini.СolorFoneImg.b, ini.СolorFoneImg.a)
    colors[clr.PlotHistogram]          = ImVec4(ini.СolorChildMenu.r, ini.СolorChildMenu.g, ini.СolorChildMenu.b, ini.СolorChildMenu.a)
    colors[clr.PlotHistogramHovered]   = ImVec4(1.00, 0.80, 0.00, 1.00)
   
end

function onD3DDeviceLost()
    if ini.settings.refreshratefix then
       writeMemory(0xC9C040+0x30, 4, -1, true)
    end

    if isSampAvailable() then
        gotofunc("Reflections")
        gotofunc("InterfaceElementEditor")
    end
end