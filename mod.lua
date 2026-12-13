-- Opens the loadout menu if the player is currently in custody.
function CustodyLoadoutSwitch.try_open_menu()
	if not CustodyLoadoutSwitch or not managers.multi_profile then
		return
	end

	if game_state_machine:current_state_name() ~= "ingame_waiting_for_respawn" then
		return
	end

	if managers.system_menu and managers.system_menu:is_active() then
		return
	end

	CustodyLoadoutSwitch.open_menu()
end

-- Shows a menu of saved equipment sets while in custody.
function CustodyLoadoutSwitch.open_menu()
	if not managers.multi_profile then
		return
	end

	local settings = CustodyLoadoutSwitch.settings or {}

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

function CustodyLoadoutSwitch:hide_onscreen_button()
	if self._mouse_id and managers.mouse_pointer then
		managers.mouse_pointer:remove_mouse(self._mouse_id)
		self._mouse_id = nil
	end

	if alive(self._button_panel) then
		self._button_panel:parent():remove(self._button_panel)
	end

	self._button_panel = nil
end

function CustodyLoadoutSwitch:show_onscreen_button()
	self:hide_onscreen_button()

	if not managers.hud then
		return
	end

	local hud = managers.hud:script(PlayerBase.PLAYER_INFO_HUD_PD2)
	if not hud or not alive(hud.panel) then
		return
	end

	local panel = hud.panel:panel({
		name = "cls_loadout_button_panel",
		layer = 50
	})

	local label = managers.localization and managers.localization:exists("cls_onscreen_button_text")
			and managers.localization:text("cls_onscreen_button_text")
		or "Open Loadout Menu"

	local button = panel:text({
		name = "cls_loadout_button",
		text = label,
		font = tweak_data.menu.pd2_medium_font,
		font_size = tweak_data.menu.pd2_medium_font_size,
		color = Color.white,
		align = "center",
		vertical = "center",
		layer = 1
	})

	managers.hud:make_fine_text(button)

	local pad_x = 14
	local pad_y = 10
	local bg = panel:rect({
		name = "bg",
		color = Color.black:with_alpha(0.65),
		layer = 0
	})
	bg:set_size(button:w() + pad_x * 2, button:h() + pad_y * 2)
	button:set_center(bg:center())

	panel:set_size(bg:w(), bg:h())
	panel:set_center_x(hud.panel:w() * 0.5)
	panel:set_bottom(hud.panel:h() - 140)

	self._button_panel = panel

	if managers.mouse_pointer then
		self._mouse_id = "cls_loadout_button_mouse"
		managers.mouse_pointer:use_mouse({
			id = self._mouse_id,
			mouse_click = function(o, button_id, x, y)
				if button_id == Idstring("0") and alive(panel) and panel:inside(x, y) then
					CustodyLoadoutSwitch.try_open_menu()
				end
			end
		})
	end
end

-- Opens the menu automatically when entering custody.
Hooks:PostHook(IngameWaitingForRespawnState, "at_enter", "CustodyLoadoutSwitch_AutoMenu", function(self)
	local settings = CustodyLoadoutSwitch and CustodyLoadoutSwitch.settings or {}

	if settings.show_onscreen_button then
		DelayedCalls:Add("CustodyLoadoutSwitch_ShowButton", 0.3, function()
			if game_state_machine:current_state_name() == "ingame_waiting_for_respawn" then
				CustodyLoadoutSwitch:show_onscreen_button()
			end
		end)
	end

	if settings.auto_open_menu == false then
		return
	end

	local delay = tonumber(settings.menu_delay) or 0.8

	-- Short delay so the custody UI can finish loading
	DelayedCalls:Add("CustodyLoadoutSwitch_OpenMenu", delay, function()
		if game_state_machine:current_state_name() == "ingame_waiting_for_respawn" then
			CustodyLoadoutSwitch.try_open_menu()
		end
	end)
end)

Hooks:PostHook(IngameWaitingForRespawnState, "at_exit", "CustodyLoadoutSwitch_Cleanup", function(self)
	DelayedCalls:Remove("CustodyLoadoutSwitch_OpenMenu")
	DelayedCalls:Remove("CustodyLoadoutSwitch_ShowButton")

	if CustodyLoadoutSwitch then
		CustodyLoadoutSwitch:hide_onscreen_button()
	end
end)
