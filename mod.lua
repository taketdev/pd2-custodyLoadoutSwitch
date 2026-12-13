local function open_custody_loadout_menu()
	if not managers.multi_profile then return end

	local dialog_data = {
		title = "Loadout wechseln",
		text = "Wähle ein neues Set oder breche ab.\nDer Wechsel gilt erst beim nächsten Spawn.",
		button_list = {},
		id = "custody_loadout_switch"
	}

	local current_index = managers.multi_profile:current_profile_index()

	for i = 1, managers.multi_profile:profile_count() do
		local name = managers.multi_profile:profile_name(i)
		local is_current = (i == current_index)

		table.insert(dialog_data.button_list, {
			text = (is_current and "» " or "") .. name,
			callback_func = function()
				if i ~= current_index then
					managers.multi_profile:set_current_profile(i)
					managers.chat:feed_system_message(ChatManager.GAME, "Neues Set ausgewählt: " .. name)
				end
			end
		})
	end

	-- Abbrechen-Button
	table.insert(dialog_data.button_list, {
		text = "Abbrechen (aktuelles Set behalten)",
		cancel_button = true
	})

	managers.system_menu:show_buttons(dialog_data)
end