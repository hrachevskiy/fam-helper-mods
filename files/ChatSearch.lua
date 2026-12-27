script_name("ChatSearch")

local ffi = require("ffi")
local memory = require("memory")
local bit = require("bit")
local encoding = require("encoding")

local u8 = encoding.UTF8
local native = {}
local at = {}
local patches = {}
local active = false
local focus = false
local ready = false
local controls_width = 0
local button_ids = {"###chat_search_toggle", "###chat_search_prev", "###chat_search_next"}
local query = ffi.new("char[4096]")
local query_changed = false
local query_id = "###chat_search"
local insert_type = ffi.typeof("void (*)(const char*, uint32_t, int)")
local zero_size = ffi.new("float[2]")
local hint = u8:encode("Введите для поиска..", "CP1251")
local active_result_color = 0xff9dff00
local secondary_result_color = 0xe349e2a2
local history = {}
local results = {}
local rows = {}
local selected = 0
local drawing
local badge_bounds
local rect_type = ffi.typeof("void (__thiscall *)(uint32_t, float*, float*, uint32_t, float, int)")
local mention_type = ffi.typeof("float (__thiscall *)(void*, float*)")
local badge_type = ffi.typeof("struct { uint32_t vtable; union { char small[16]; const char* data; } text; uint32_t length; uint32_t capacity; float width; }")
local font_type = "void (__thiscall *)(uint32_t, uint32_t, float, float*, uint32_t, const char*, const char*, float, uint32_t, int, int)"
local input_type = "bool (*)(const char*, uint32_t, int, uint32_t, uint32_t)"
local row_type = ffi.typeof("void (__thiscall *)(uint32_t, float*)")
local signatures = {
	emoji_insert = "6A 01 8D 45 F4 83 EC 08 8B D4 8B C8 89 02 8D 59 01 8A 01 41 84 C0 75 F9 2B CB 89 4A 04 E8 ?? ?? ?? ?? 83 C4 0C",
	item_insert = "0F B7 07 05 00 00 05 00 6A 01 50 E8 ?? ?? ?? ?? 8B C8 51 8B D4 8D 79 01 89 0A 8A 01 41 84 C0 75 F9 2B CF 89 4A 04 E8 ?? ?? ?? ?? 83 C4 0C",
	control_position = "F3 0F 11 45 C4 F3 0F 11 4D C8 E8 ?? ?? ?? ?? A1 ?? ?? ?? ?? 83 C4 0C 3B 05 ?? ?? ?? ??",
	archive_button = "0F 84 ?? ?? ?? ?? E8 ?? ?? ?? ?? D9 5D D8 E8 ?? ?? ?? ?? F3 0F 10 45 D8 8D 45 C4 50 68 ?? ?? ?? ?? D9 5D C4 F3 0F 11 45 C8 E8 ?? ?? ?? ?? 83 C4 08 84 C0",
	mention = "55 8B EC 83 EC 18 8B 45 08 53 56 57 8B 3D ?? ?? ?? ?? 8B F1 F3 0F 10 50 04 F3 0F 10 9F 9C 00 00 00 F3 0F 58 18 F3 0F 11 18 F3 0F 58 97 84 00 00 00",
	mention_fill = "51 8B CB F3 0F 10 40 44 8D 45 F0 F3 0F 11 04 24 68 00 E0 FF FF 50 8D 45 F8 50 E8 ?? ?? ?? ??",
	room = "8B 15 ?? ?? ?? ?? 03 15 ?? ?? ?? ?? A1 ?? ?? ?? ?? 8B CA 48 C1 E9 02 23 C8 83 E2 03 A1 ?? ?? ?? ?? 68 ?? ?? ?? ?? 8B 04 88 8B 0C 90 8B 01 FF 50 0C",
	input = "68 ?? ?? ?? ?? E8 ?? ?? ?? ?? F3 0F 10 05 ?? ?? ?? ?? 83 C4 08 F3 0F 5C 05 ?? ?? ?? ?? F3 0F 11 04 24 E8 ?? ?? ?? ?? 6A 00 68 ?? ?? ?? ?? 68 A0 03 08 00 68 ?? ?? ?? ?? 68 ?? ?? ?? ?? E8 ?? ?? ?? ?? 6A 02",
	plain = "FF 75 14 50 FF 75 10 FF 75 0C 6A 00 FF 75 08 E8 ?? ?? ?? ?? 83 C4 20",
	focus = "84 C0 75 12 38 05 ?? ?? ?? ?? 75 0A 6A 00 E8 ?? ?? ?? ?? 83 C4 04",
	room_layout = "8B 47 3C 48 3B C8 0F 47 C8 8B 47 2C 8B 7F 3C 89 45 D4 2B F9 8B 45 FC 03 78 38 8D 57 FF 89 55 F0",
	row = "8B 41 08 48 D1 EA 23 D0 8B 41 04 8B 4D F0 83 E1 01 56 8B 04 90 8D 04 C8 8B 08 89 45 E4 8B 01 FF 50 04 80 3D ?? ?? ?? ?? 00",
	scroll = "83 7F 3C 00 C7 47 24 00 00 00 00 0F 84 ?? ?? ?? ?? 80 3D ?? ?? ?? ?? 00 8D 77 44 89 75 F4 75 09 83 3E 00",
	page = "8B 47 48 83 C4 0C 89 45 F0 8B 47 3C 2B 05 ?? ?? ?? ?? 85 C0 7E 2B 68 80 00 00 00",
	message = "8B 06 83 C0 24 C7 45 FC 00 00 00 00 83 78 14 0F 8B 48 10 76 08",
	width_of = "8B CA C7 44 24 08 00 00 80 BF C7 44 24 04 FF FF 7F 7F F3 0F 11 0C 24 FF 75 08 E8 ?? ?? ?? ?? 8B 45 08 5D",
	font = "F3 0F 11 0C 24 8B CB FF 35 ?? ?? ?? ?? E8 ?? ?? ?? ?? 5F 5E 5B 8B",
	draw_list = "8B F8 89 7D E8 E8 ?? ?? ?? ?? 8B D8 6A 00 89 5D D8 89 1D ?? ?? ?? ?? E8 ?? ?? ?? ?? 83 C4 10",
	refresh = "E8 ?? ?? ?? ?? 80 3D ?? ?? ?? ?? 00 74 05 E8 ?? ?? ?? ?? 8B 3D ?? ?? ?? ??",
	badge = "8B CB C7 04 24 00 00 00 00 FF 70 08 E8 ?? ?? ?? ?? 80 3D ?? ?? ?? ?? 00 0F",
	badge2 = "8B 40 3C C7 04 24 00 00 00 00 FF 70 08 E8 ?? ?? ?? ?? A1 ?? ?? ?? ?? F3",
	styled = "50 52 FF 75 0C FF 75 08 51 8B 4D FC F3 0F 11 0C 24 FF 76 04 E8 ?? ?? ?? ?? 5E 5B 8B E5 5D C2 1C 00",
	draw_room = "53 8B DC 83 EC 08 83 E4 F8 83 C4 04 55 8B 6B 04 89 6C 24 04 8B EC 83 EC 30 56 57 8B F9 89 7D FC 83 7F 3C 00",
	line = "80 79 28 00 74 25 F3 0F 10 45 14 51 8B 0D ?? ?? ?? ??",
	rect = "80 79 28 00 74 27 F3 0F 10 45 14 6A 00 51 8B 0D ?? ?? ?? ??",
}

function main()
	while getModuleHandle("_chat.asi") == 0 do
		wait(100)
	end

	local ok, reason = pcall(installSearch, getModuleHandle("_chat.asi"))
	if not ok then
		restoreSearch()
		print("Поиск по чату отключён. " .. tostring(reason))
		return
	end
	ready = true
	wait(-1)
end

function onScriptTerminate(script)
	if script == thisScript() then
		restoreSearch()
	end
end

function restoreSearch()
	ready = false
	for i = #patches, 1, -1 do
		local patch = patches[i]
		if memory.tostring(patch.site, 5, false) == patch.code then
			memory.copy(patch.site, memory.strptr(patch.original), 5, true)
		end
	end
end

function addressOf(value)
	return tonumber(ffi.cast("uintptr_t", value))
end

function targetOf(site)
	return site + 5 + memory.getint32(site + 1, false)
end

function bindCall(kind, site)
	return ffi.cast(kind, targetOf(site))
end

function replaceCall(site, kind, handler)
	local callback = ffi.cast(kind, handler)
	local offset = ffi.new("int32_t[1]", addressOf(callback) - site - 5)
	local code = string.char(232) .. ffi.string(offset, 4)
	local original = memory.tostring(site, 5, false)
	table.insert(patches, {site = site, code = code, original = original, callback = callback})
	memory.copy(site, memory.strptr(code), 5, true)
end

function readWord(ptr)
	return memory.getuint32(ptr, false)
end

function findSignatures(base)
	local pe = base + readWord(base + 60)
	local section = pe + 24 + memory.getuint16(pe + 20, false)
	local code
	local start
	for i = 1, memory.getuint16(pe + 6, false) do
		if memory.tostring(section, 5, false) == ".text" then
			start = base + readWord(section + 12)
			code = memory.tostring(start, readWord(section + 8), false)
			break
		end
		section = section + 40
	end
	assert(code, "Не найдена секция кода чата.")
	for name, signature in pairs(signatures) do
		local pattern = {}
		for token in signature:gmatch("%S+") do
			if token == "??" then
				table.insert(pattern, ".")
			else
				if token == "00" then
					table.insert(pattern, "%z")
				else
					local byte = string.char(tonumber(token, 16))
					table.insert(pattern, (byte:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1")))
				end
			end
		end
		pattern = table.concat(pattern)
		local pos = code:find(pattern)
		assert(pos and not code:find(pattern, pos + 1), "Не удалось однозначно определить участок " .. name)
		at[name] = start + pos - 1
	end
end

function installSearch(base)
	findSignatures(base)
	local emoji_site = at.emoji_insert + 29
	local item_site = at.item_insert + 38
	assert(targetOf(emoji_site) == targetOf(item_site), "Изменилась вставка предметов и эмодзи.")
	native.insert = bindCall(insert_type, emoji_site)
	local input = at.input
	local label = readWord(input + 57)
	assert(memory.tostring(label, 9, false) == "###input" .. string.char(0), "Не найдено поле ввода чата.")
	native.position = readWord(input + 1)
	native.field_width = readWord(input + 14)
	native.accessory_width = readWord(input + 25)
	local archive = at.archive_button + 6
	native.frame_height = bindCall("float (*)()", archive)
	native.button = bindCall("bool (*)(const char*, const float*)", archive + 35)
	native.set_cursor = bindCall("void (*)(const float*)", at.control_position + 10)
	local archive_label = readWord(archive + 23)
	assert(memory.tostring(archive_label, 8, false) == "###ITM_B", "Не найдена кнопка архива чата.")
	native.draw_list = readWord(at.draw_list + 19)
	native.open = readWord(at.scroll + 19)
	native.page = readWord(at.page + 14)
	native.width = bindCall("void (*)(float)", input + 34)
	native.input = bindCall(input_type, input + 61)
	native.edit = bindCall("bool (*)(const char*, const char*, char*, int, float*, int, void*, void*)", at.plain + 15)
	native.focus = bindCall("void (*)(int)", at.focus + 14)
	native.line = bindCall("void (__thiscall *)(uint32_t, float*, float*, uint32_t, float)", at.line + 0x26)
	native.rect = bindCall(rect_type, at.mention_fill + 26)
	native.mention = ffi.cast(mention_type, at.mention)
	native.settings = readWord(at.mention + 14)
	assert(targetOf(at.mention_fill + 26) == targetOf(at.rect + 0x28), "Изменилась отрисовка фона упоминаний.")
	native.measure = bindCall("void (__thiscall *)(uint32_t, float*, float, float, float, const char*, const char*, void*, int)", at.width_of + 26)
	native.text = bindCall(font_type, at.font + 13)
	native.frame = bindCall("void (*)()", at.refresh)
	for _, site in ipairs({at.badge + 12, at.badge2 + 13, at.styled + 20}) do
		assert(targetOf(site) == targetOf(at.font + 13), "Изменилась отрисовка текста чата.")
	end
	replaceCall(at.refresh, "void (*)()", renderFrame)
	replaceCall(input + 34, "void (*)(float)", setInputWidth)
	replaceCall(input + 61, input_type, drawInput)
	replaceCall(at.row + 29, row_type, drawRow)
	for _, site in ipairs({at.font + 13, at.badge + 12, at.badge2 + 13, at.styled + 20}) do
		replaceCall(site, font_type, drawText)
	end
	replaceCall(at.mention_fill + 26, rect_type, drawMentionBackground)
	replaceCall(at.control_position + 10, "void (*)(const float*)", drawControls)
	replaceCall(emoji_site, insert_type, function(token, length, append)
		insertFromPicker(token, length, append, true)
	end)
	replaceCall(item_site, insert_type, insertFromPicker)
end

function currentRoom()
	local first = readWord(readWord(at.room + 2))
	local index = readWord(readWord(at.room + 8))
	local size = readWord(readWord(at.room + 13))
	local map = readWord(readWord(at.room + 29))
	if size == 0 or map == 0 then
		return
	end
	local slot = first + index
	local block = readWord(map + 4 * bit.band(math.floor(slot / 4), size - 1))
	local room = readWord(block + 4 * bit.band(slot, 3))
	if room ~= 0 and readWord(readWord(room) + 12) == at.draw_room then
		return room
	end
end

function lineAt(room, index)
	local slot = readWord(room + 0x38) + index
	local mask = readWord(room + 0x34) - 1
	local block = readWord(readWord(room + 0x30) + 4 * bit.band(math.floor(slot / 2), mask))
	return readWord(block + 8 * bit.band(slot, 1))
end

function lineText(line)
	local str = line + memory.getuint8(at.message + 4, false)
	local length = readWord(str + 16)
	if length == 0 then
		return ""
	end
	if readWord(str + 20) > 15 then
		str = readWord(str)
	end
	return visibleText(memory.tostring(str, length, false))
end

function visibleText(text)
	return (text:gsub("{%x%x%x%x%x%x}", ""))
end

function foldText(text)
	text = text:gsub("[A-Z]", string.lower)
	return (text:gsub("[\208\209][\128-\191]", function(letter)
		local a, b = letter:byte(1, 2)
		if a == 208 then
			if b == 129 then
				return string.char(209, 145)
			elseif b >= 144 and b <= 159 then
				return string.char(208, b + 32)
			elseif b >= 160 and b <= 175 then
				return string.char(209, b - 32)
			end
		end
		return letter
	end))
end

function scrollToResult()
	local match = results[selected]
	if match == nil or history.room == nil then
		return
	end
	local page = math.max(1, readWord(native.page))
	local distance = history.count - match.index - 1
	local scroll = readWord(history.room + 0x44)
	if distance < scroll or distance >= scroll + page then
		scroll = math.min(math.max(0, history.count - page), math.max(0, distance - math.floor(page / 2)))
		memory.setuint32(history.room + 0x44, scroll, false)
	end
end

function refreshResults()
	local needle = foldText(ffi.string(query))
	local room = currentRoom()
	local count = 0
	local last = 0
	local first = 0
	if room ~= nil then
		count = readWord(room + 0x3c)
		if count > 0 then
			first = lineAt(room, 0)
			last = lineAt(room, count - 1)
		end
	end
	if history.room == room and history.count == count and history.first == first and history.last == last and history.needle == needle then
		return
	end
	local previous
	if history.room == room and history.needle == needle then
		previous = results[selected]
	end
	history = {room = room, count = count, first = first, last = last, needle = needle}
	rows = {}
	results = {}
	selected = 0
	if needle == "" then
		return
	end
	for index = 0, count - 1 do
		local line = lineAt(room, index)
		local text = foldText(lineText(line))
		local start = 1
		while true do
			local left, right = text:find(needle, start, true)
			if left == nil then
				break
			end
			local match = {line = line, index = index, left = left, right = right}
			table.insert(results, match)
			if rows[line] == nil then
				rows[line] = {text = text, matches = {}}
			end
			table.insert(rows[line].matches, match)
			if previous and previous.line == line and previous.left == left then
				selected = #results
			end
			start = right + 1
		end
	end
	if selected == 0 then
		selected = #results
		scrollToResult()
	end
end

function changeResult(step)
	refreshResults()
	if #results > 0 then
		selected = (selected - 1 + step) % #results + 1
		scrollToResult()
	end
end

function toggleSearch()
	if active then
		local room = currentRoom()
		if room ~= nil then
			memory.setuint32(room + 0x44, 0, false)
		end
	end

	active = not active
	focus = true
	query[0] = 0
	query_changed = false
	history = {}
	rows = {}
	results = {}
	selected = 0
end

function renderFrame()
	if active then
		if memory.getuint8(native.open, false) == 0 then
			toggleSearch()
			focus = false
		else
			refreshResults()
		end
	end
	native.frame()
end

function insertFromPicker(token, length, append, keep_popup)
	if not active then
		native.insert(token, length, append)
		return
	end

	local used = #ffi.string(query)
	if used + length >= ffi.sizeof(query) then
		return
	end
	ffi.copy(query + used, token, length)
	query[used + length] = 0
	query_changed = true
	focus = not keep_popup
end

function drawInput(label, buffer, flags, callback, data)
	if query_changed then
		-- Новый ID заставляет ImGui принять обновлённый текст даже при активном поле.
		query_id = query_id == "###chat_search" and "###chat_search_alt" or "###chat_search"
		query_changed = false
	end
	if focus then
		native.focus(0)
		focus = false
	end
	if active then
		return native.edit(query_id, hint, query, ffi.sizeof(query), zero_size, 0, nil, nil)
	end
	return native.input(label, buffer, flags, callback, data)
end

function drawRow(line, pos)
	drawing = rows[line]
	if drawing then
		drawing.cursor = 1
		drawing.timestamp = line + 0x18
	end
	local draw = ffi.cast(row_type, readWord(readWord(line) + 4))
	draw(line, pos)
	drawing = nil
end

function measureText(font, size, str, length)
	if length <= 0 then
		return 0
	end
	local bounds = ffi.new("float[2]")
	native.measure(font, bounds, size, 3.4028e38, -1, str, str + length, nil, 0)
	return bounds[0]
end

function drawMentionBackground(list, left, right, color, rounding, flags)
	if badge_bounds ~= nil then
		local a = ffi.new("float[2]", badge_bounds.left, left[1])
		local b = ffi.new("float[2]", badge_bounds.right, right[1])
		native.rect(list, a, b, badge_bounds.color, rounding, flags)
	else
		native.rect(list, left, right, color, rounding, flags)
	end
end

function drawSearchMention(text, x1, x2, y, color, font, size)
	local badge = badge_type()
	badge.length = #text
	badge.width = x2 - x1
	if #text <= 15 then
		badge.capacity = 15
		ffi.copy(badge.text.small, text, #text)
	else
		badge.capacity = #text
		badge.text.data = text
	end

	local settings = readWord(native.settings)
	local margin = memory.getfloat(settings + 0x9c, false)
	local padding = memory.getfloat(settings + 0x84, false)
	local pos = ffi.new("float[2]", x1 - margin - padding, y)
	badge_bounds = {left = x1, right = x2, color = color, font = font, size = size, y = y}
	native.mention(badge, pos)
	badge_bounds = nil
end

function drawText(list, font, size, pos, color, str, tail, wrap, clip, flag1, flag2)
	if badge_bounds ~= nil then
		local origin = ffi.new("float[2]", badge_bounds.left, badge_bounds.y)
		native.text(list, badge_bounds.font, badge_bounds.size, origin, color, str, tail, wrap, clip, flag1, flag2)
		return
	end
	native.text(list, font, size, pos, color, str, tail, wrap, clip, flag1, flag2)
	if drawing == nil or str == nil or addressOf(str) == drawing.timestamp then
		return
	end

	local part
	if tail ~= nil then
		part = visibleText(ffi.string(str, tonumber(tail - str)))
	else
		part = visibleText(ffi.string(str))
	end
	if #part == 0 then
		return
	end
	local start, finish = drawing.text:find(foldText(part), drawing.cursor, true)
	if start == nil then
		return
	end
	drawing.cursor = finish + 1

	if font == 0 then
		local shared = readWord(list + 0x2c)
		font = readWord(shared + 8)
		if size <= 0 then
			size = memory.getfloat(shared + 12, false)
		end
	end
	if size <= 0 then
		size = memory.getfloat(font + 0x10, false)
	end
	local chars = ffi.cast("const char*", part)
	for _, match in ipairs(drawing.matches) do
		local left = math.max(match.left, start)
		local right = math.min(match.right, finish)
		if left <= right then
			local x1 = pos[0] + measureText(font, size, chars, left - start)
			local x2 = pos[0] + measureText(font, size, chars, right - start + 1)
			local fill = secondary_result_color
			if match == results[selected] then
				fill = active_result_color
			end
			drawSearchMention(part:sub(left - start + 1, right - start + 1), x1, x2, pos[1], fill, font, size)
		end
	end
end

function setInputWidth(width)
	native.width(math.max(1, width - controls_width))
end

function drawControls(archive_pos)
	local list = readWord(native.draw_list)
	local size = native.frame_height()
	local dimensions = ffi.new("float[2]", size, size)
	local input_end = memory.getfloat(native.position, false) + memory.getfloat(native.field_width, false) - memory.getfloat(native.accessory_width, false)
	local step = size + archive_pos[0] - input_end
	local count = active and 3 or 1
	controls_width = step * count
	local left = archive_pos[0] - controls_width
	local y = archive_pos[1] + size / 2
	for button = 1, count do
		local x = left + step * (button - 1)
		local mid = x + size / 2
		if button == 1 or #results > 0 then
			native.set_cursor(ffi.new("float[2]", x, archive_pos[1]))
			if native.button(button_ids[button], dimensions) then
				if button == 1 then
					toggleSearch()
				else
					changeResult(button == 2 and -1 or 1)
					focus = true
				end
			end
		end
		local color = 0xfff5f5f5
		if button == 1 and active then
			color = 0xff65e6a5
		elseif button > 1 and #results == 0 then
			color = 0x66ffffff
		end
		local function stroke(x1, y1, x2, y2)
			local a = ffi.new("float[2]", mid + x1 * size, y + y1 * size)
			local b = ffi.new("float[2]", mid + x2 * size, y + y2 * size)
			native.line(list, a, b, color, math.max(1, size * 0.075))
		end
		if button == 1 then
			for i = 1, 14 do
				local a = 2 * math.pi * (i - 1) / 14
				local b = 2 * math.pi * i / 14
				stroke(-0.06 + 0.2 * math.cos(a), -0.06 + 0.2 * math.sin(a), -0.06 + 0.2 * math.cos(b), -0.06 + 0.2 * math.sin(b))
			end
			stroke(0.08, 0.08, 0.28, 0.28)
		else
			local direction = button == 2 and -1 or 1
			local tip = 0.105 * direction
			stroke(-0.21, -tip, 0, tip)
			stroke(0, tip, 0.21, -tip)
		end
	end
	native.set_cursor(archive_pos)
end

function onWindowMessage(msg, key, param)
	if not ready or memory.getuint8(native.open, false) == 0 then
		return
	end
	local ctrl = isKeyDown(0x11)
	if msg == 0x0102 and (key == 6 or active and (key == 13 or key == 10)) then
		consumeWindowMessage(true, false)
	elseif msg == 0x0100 or msg == 0x0101 then
		if key == 0x46 and ctrl then
			if msg == 0x0100 and bit.band(param, 0x40000000) == 0 then
				toggleSearch()
			end
			consumeWindowMessage(true, false)
		elseif active and key == 13 then
			if msg == 0x0100 then
				changeResult(ctrl and 1 or -1)
			end
			consumeWindowMessage(true, false)
		end
	end
end

jit.off(true, true)
