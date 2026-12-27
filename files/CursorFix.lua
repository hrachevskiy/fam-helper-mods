script_name('Cursor Fix')
script_author('Double Tap Inside')
script_version('1.0-pf1')
-- Arizona Launcher Cursor FIX. Правка для Fam Helper: проверка 10 раз в секунду, а не каждый кадр.

local ffi = require 'ffi'
ffi.cdef [[
    typedef struct { long x, y; } PF_POINT;
    typedef struct { unsigned long cbSize, flags; void* hCursor; PF_POINT pt; } PF_CURSORINFO;
    int __stdcall GetCursorInfo(PF_CURSORINFO*);
]]

function main()
    while not isSampAvailable() do wait(100) end
    local ci = ffi.new('PF_CURSORINFO[1]')
    while true do
        wait(100)
        ci[0].cbSize = ffi.sizeof('PF_CURSORINFO')
        -- игра ждёт курсор, а Windows его прячет: включаем заново
        if sampIsCursorActive() and ffi.C.GetCursorInfo(ci) ~= 0 and ci[0].flags == 0 then
            local mode = sampGetCursorMode()
            sampSetCursorMode(4)
            sampSetCursorMode(mode)
        end
    end
end
