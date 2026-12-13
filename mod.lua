-- Shows a menu of saved equipment sets while in custody.
local function open_custody_loadout_menu()
	if not managers.multi_profile then return end

	local settings = CustodyLoadoutSwitch and CustodyLoadoutSwitch.settings or {}

	local dialog_data = {
		title = "Switch Loadout",
		text = "Select a new set or cancel.\nThe change only takes effect on the next spawn.",
		button_list = {},
		id = "custody_loadout_switch"
	}

	local current_index = managers.multi_profile:current_profile_index()
	local profile_count = managers.multi_profile:profile_count()
	local max_displayed = math.floor(tonumber(settings.max_displayed_sets) or 30)
	if max_displayed < 1 then
		max_displayed = 1
	end
	local display_count = math.min(profile_count, max_displayed)

	for i = 1, display_count do
		local name = managers.multi_profile:profile_name(i)
		local is_current = (i == current_index)
		local mark_current = settings.mark_current_set ~= false

		table.insert(dialog_data.button_list, {
			text = ((mark_current and is_current) and "» " or "") .. name,
			callback_func = function()
				if i ~= current_index then
					managers.multi_profile:set_current_profile(i)
					if settings.chat_notification ~= false then
						managers.chat:feed_system_message(ChatManager.GAME, "New set selected: " .. name)
					end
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
	local settings = CustodyLoadoutSwitch and CustodyLoadoutSwitch.settings or {}
	if settings.auto_open_menu == false then
		return
	end

	local delay = tonumber(settings.menu_delay) or 0.8

	-- Short delay so the custody UI can finish loading
	DelayedCalls:Add("CustodyLoadoutSwitch_OpenMenu", delay, function()
		if game_state_machine:current_state_name() == "ingame_waiting_for_respawn" then
			open_custody_loadout_menu()
		end
	end)
end)
