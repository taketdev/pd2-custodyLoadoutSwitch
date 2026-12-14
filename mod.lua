local BUTTON_MARGIN = 48

local BUTTON_POSITIONS = {
	-- bottom_center
	function(panel, w, h)
		panel:set_center_x(w * 0.5)
		panel:set_bottom(h - BUTTON_MARGIN)
	end,
	-- bottom_left
	function(panel, w, h)
		panel:set_left(BUTTON_MARGIN)
		panel:set_bottom(h - BUTTON_MARGIN)
	end,
	-- bottom_right
	function(panel, w, h)
		panel:set_right(w - BUTTON_MARGIN)
		panel:set_bottom(h - BUTTON_MARGIN)
	end,
	-- center
	function(panel, w, h)
		panel:set_center(w * 0.5, h * 0.5)
	end,
	-- top_center
	function(panel, w, h)
		panel:set_center_x(w * 0.5)
		panel:set_top(BUTTON_MARGIN)
	end,
	-- top_left
	function(panel, w, h)
		panel:set_left(BUTTON_MARGIN)
		panel:set_top(BUTTON_MARGIN)
	end,
	-- top_right
	function(panel, w, h)
		panel:set_right(w - BUTTON_MARGIN)
		panel:set_top(BUTTON_MARGIN)
	end
}

function CustodyLoadoutSwitch.close_menu()
	if not managers.system_menu then
		return
	end

	if managers.system_menu:is_active_by_id("custody_loadout_switch") then
		managers.system_menu:close("custody_loadout_switch")
	end
end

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

function CustodyLoadoutSwitch:get_filtered_indices()
	local settings = self.settings or {}
	local indices = {}
	local filter = math.floor(tonumber(settings.set_filter) or 1)
	local current_index = managers.multi_profile:current_profile_index()
	local profile_count = managers.multi_profile:profile_count()

	for i = 1, profile_count do
		local include = true

		if filter == 2 then
			include = self:is_set_selected(i)
		elseif filter == 3 then
			include = i ~= current_index
		end

		if include then
			table.insert(indices, i)
		end
	end

	local max_displayed = math.floor(tonumber(settings.max_displayed_sets) or 30)
	if max_displayed < 1 then
		max_displayed = 1
	end

	local limited = {}
	for i = 1, math.min(#indices, max_displayed) do
		table.insert(limited, indices[i])
	end

	return limited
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
	local indices = CustodyLoadoutSwitch:get_filtered_indices()

	if #indices == 0 then
		dialog_data.text = "No loadout sets match the current filter.\nChange the filter in the mod settings."
	end

	for _, i in ipairs(indices) do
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

	if self._ws and managers.gui_data then
		managers.gui_data:destroy_workspace(self._ws)
	end

	self._ws = nil
	self._button_panel = nil
end

function CustodyLoadoutSwitch:show_onscreen_button()
	self:hide_onscreen_button()

	if not managers.gui_data or not managers.mouse_pointer then
		return
	end

	self._ws = managers.gui_data:create_fullscreen_workspace()
	local ws_panel = self._ws:panel()

	local panel = ws_panel:panel({
		name = "cls_loadout_button_panel",
		layer = 1000
	})

	local label = managers.localization and managers.localization:text("cls_onscreen_button_text") or "Open Loadout Menu"

	local button = panel:text({
		name = "cls_loadout_button",
		text = label,
		font = tweak_data.menu.pd2_small_font,
		font_size = tweak_data.menu.pd2_small_font_size,
		color = Color.white,
		align = "center",
		vertical = "center",
		layer = 1
	})

	local _, _, text_w, text_h = button:text_rect()
	button:set_size(text_w, text_h)

	local pad_x = 10
	local pad_y = 6
	local bg = panel:rect({
		name = "bg",
		color = Color.black:with_alpha(0.7),
		layer = 0
	})
	bg:set_size(button:w() + pad_x * 2, button:h() + pad_y * 2)
	button:set_center(bg:center())

	panel:set_size(bg:w(), bg:h())

	local position = math.floor(tonumber(self.settings.button_position) or 1)
	local apply_position = BUTTON_POSITIONS[position] or BUTTON_POSITIONS[1]
	apply_position(panel, ws_panel:w(), ws_panel:h())

	self._button_panel = panel

	self._mouse_id = "cls_loadout_button_mouse"
	managers.mouse_pointer:use_mouse({
		id = self._mouse_id,
		mouse_press = function(o, button_id, x, y)
			if button_id ~= Idstring("0") or not alive(panel) then
				return
			end

			if panel:inside(x, y) then
				CustodyLoadoutSwitch.try_open_menu()
				return
			end

			-- Some HUD setups need converted mouse coordinates.
			if managers.mouse_pointer.convert_mouse_pos then
				local cx, cy = managers.mouse_pointer:convert_mouse_pos(x, y)
				if panel:inside(cx, cy) then
					CustodyLoadoutSwitch.try_open_menu()
				end
			end
		end
	})
end

-- Opens the menu automatically when entering custody.
Hooks:PostHook(IngameWaitingForRespawnState, "at_enter", "CustodyLoadoutSwitch_AutoMenu", function(self)
	local settings = CustodyLoadoutSwitch and CustodyLoadoutSwitch.settings or {}

	if settings.show_onscreen_button then
		DelayedCalls:Add("CustodyLoadoutSwitch_ShowButton", 0.35, function()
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
		CustodyLoadoutSwitch.close_menu()
		CustodyLoadoutSwitch:hide_onscreen_button()
	end
end)
