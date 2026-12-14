_G.CustodyLoadoutSwitch = _G.CustodyLoadoutSwitch or {}
CustodyLoadoutSwitch.path = ModPath
CustodyLoadoutSwitch.data_path = SavePath .. "custody_loadout_switch.json"
CustodyLoadoutSwitch.settings = {
	auto_open_menu = true,
	menu_delay = 0.8,
	show_onscreen_button = false,
	button_position = 1,
	max_displayed_sets = 30,
	set_filter = 1,
	selected_sets = {},
	chat_notification = true,
	mark_current_set = true
}

function CustodyLoadoutSwitch:is_set_selected(index)
	local selected = self.settings.selected_sets
	if type(selected) ~= "table" then
		return false
	end

	for _, value in ipairs(selected) do
		if tonumber(value) == index then
			return true
		end
	end

	return false
end

function CustodyLoadoutSwitch:toggle_set_selected(index)
	self.settings.selected_sets = self.settings.selected_sets or {}
	local list = self.settings.selected_sets

	for i, value in ipairs(list) do
		if tonumber(value) == index then
			table.remove(list, i)
			self:Save()
			return
		end
	end

	table.insert(list, index)
	table.sort(list, function(a, b)
		return tonumber(a) < tonumber(b)
	end)
	self:Save()
end

function CustodyLoadoutSwitch:open_selected_sets_menu()
	if not managers.multi_profile or not managers.system_menu then
		return
	end

	if managers.system_menu:is_active_by_id("custody_loadout_switch_selected") then
		managers.system_menu:close("custody_loadout_switch_selected")
	end

	local dialog_data = {
		title = managers.localization:text("cls_configure_selected_title"),
		text = managers.localization:text("cls_configure_selected_text"),
		button_list = {},
		id = "custody_loadout_switch_selected"
	}

	for i = 1, managers.multi_profile:profile_count() do
		local name = managers.multi_profile:profile_name(i)
		local mark = self:is_set_selected(i) and "[X] " or "[ ] "

		table.insert(dialog_data.button_list, {
			text = mark .. name,
			callback_func = function()
				self:toggle_set_selected(i)
				DelayedCalls:Add("CustodyLoadoutSwitch_RefreshSelectedMenu", 0.05, function()
					self:open_selected_sets_menu()
				end)
			end
		})
	end

	table.insert(dialog_data.button_list, {
		text = managers.localization:text("cls_configure_selected_done"),
		cancel_button = true
	})

	managers.system_menu:show_buttons(dialog_data)
end

function CustodyLoadoutSwitch:Save()
	local file = io.open(self.data_path, "w+")
	if file then
		file:write(json.encode(self.settings))
		file:close()
	end
end

function CustodyLoadoutSwitch:Load()
	local file = io.open(self.data_path, "r")
	if file then
		local data = json.decode(file:read("*all"))
		file:close()
		if type(data) == "table" then
			for key, value in pairs(data) do
				self.settings[key] = value
			end
		end
	end
end

Hooks:Add("LocalizationManagerPostInit", "CustodyLoadoutSwitch_Localization", function(loc)
	loc:load_localization_file(CustodyLoadoutSwitch.path .. "loc/english.txt")
end)

Hooks:Add("MenuManagerInitialize", "CustodyLoadoutSwitch_MenuInit", function(menu_manager)
	MenuCallbackHandler.CustodyLoadoutSwitch_Toggle = function(this, item)
		CustodyLoadoutSwitch.settings[item:name()] = item:value() == "on"
	end

	MenuCallbackHandler.CustodyLoadoutSwitch_Slider = function(this, item)
		local value = item:value()
		local name = item:name()
		if name == "max_displayed_sets" then
			value = math.floor(value + 0.5)
		end
		CustodyLoadoutSwitch.settings[name] = value
	end

	MenuCallbackHandler.CustodyLoadoutSwitch_MultiChoice = function(this, item)
		CustodyLoadoutSwitch.settings[item:name()] = item:value()
	end

	MenuCallbackHandler.CustodyLoadoutSwitch_ConfigureSelected = function(this, item)
		CustodyLoadoutSwitch:open_selected_sets_menu()
	end

	MenuCallbackHandler.CustodyLoadoutSwitch_Save = function(this, item)
		CustodyLoadoutSwitch:Save()
	end

	MenuCallbackHandler.CustodyLoadoutSwitch_KeybindOpen = function()
		if CustodyLoadoutSwitch.try_open_menu then
			CustodyLoadoutSwitch.try_open_menu()
		end
	end

	CustodyLoadoutSwitch:Load()
	if type(CustodyLoadoutSwitch.settings.selected_sets) ~= "table" then
		CustodyLoadoutSwitch.settings.selected_sets = {}
	end
	MenuHelper:LoadFromJsonFile(
		CustodyLoadoutSwitch.path .. "menu/options.json",
		CustodyLoadoutSwitch,
		CustodyLoadoutSwitch.settings
	)
end)
