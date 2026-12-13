-- Shows a menu of saved equipment sets while in custody.
local function open_custody_loadout_menu()
	if not managers.multi_profile then return end

	local dialog_data = {
		title = "Switch Loadout",
		text = "Select a new set or cancel.\nThe change only takes effect on the next spawn.",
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
					managers.chat:feed_system_message(ChatManager.GAME, "New set selected: " .. name)
				end
			end
		})
	end

	-- Cancel button
	table.insert(dialog_data.button_list, {
		text = "Cancel (keep current set)",
		cancel_button = true
	})

	managers.system_menu:show_buttons(dialog_data)
end

-- Opens the menu automatically when entering custody.
Hooks:PostHook(IngameWaitingForRespawnState, "at_enter", "CustodyLoadoutSwitch_AutoMenu", function(self)
	-- Short delay so the custody UI can finish loading
	DelayedCalls:Add("CustodyLoadoutSwitch_OpenMenu", 0.8, function()
		if game_state_machine:current_state_name() == "ingame_waiting_for_respawn" then
			open_custody_loadout_menu()
		end
	end)
end)