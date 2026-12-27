script_name('AutoShar')
script_author('Cosmo')
-- by Cosmo with <3
-- ѕравки дл€ Fam Helper: большие пакеты интерфейса не разбираютс€, позици€ чтени€ возвращаетс€ на место.
local state = false

function onReceivePacket(id, bs)
	if id == 220 then
		raknetBitStreamResetReadPointer(bs)
		raknetBitStreamIgnoreBits(bs, 8)
		local p_type = raknetBitStreamReadInt8(bs)
		if p_type == 17 then
			raknetBitStreamIgnoreBits(bs, 32)
			local len = raknetBitStreamReadInt16(bs)
			local enc = raknetBitStreamReadInt8(bs)

			if len <= 0 or len > 512 then raknetBitStreamResetReadPointer(bs) return end
			local command = (enc ~= 0)
				and raknetBitStreamDecodeString(bs, len + enc)
				or raknetBitStreamReadString(bs, len)
			raknetBitStreamResetReadPointer(bs)

			local event_name, event_data = string.match(command, "^window%.executeEvent%('(.-)', [`'](%b[])[`']%);$")
			if event_name == "event.setActiveView" then
				state = false
				local data = decodeJson(event_data)
				if type(data) == "table" then
					for _, veiw in ipairs(data) do
						if veiw == "Clicker" then
							state = true
							break
						end
					end
				end
			end
		end
	end
end

function main()
	while not isSampAvailable() do wait(100) end
	while true do
		if state and sampGetGamestate() == 3 then
			local command = "clickMinigame"
			local bs = raknetNewBitStream()
			raknetBitStreamWriteInt8(bs, 220)
			raknetBitStreamWriteInt8(bs, 18)
			raknetBitStreamWriteInt16(bs, #command)
			raknetBitStreamWriteString(bs, command)
			raknetBitStreamWriteInt32(bs, 0)
			raknetSendBitStream(bs)
			raknetDeleteBitStream(bs)
		end
		wait(state and 0 or 100)
	end
end
