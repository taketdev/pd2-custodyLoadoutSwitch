_G.CustodyLoadoutSwitch = _G.CustodyLoadoutSwitch or {}
CustodyLoadoutSwitch.path = ModPath
CustodyLoadoutSwitch.data_path = SavePath .. "custody_loadout_switch.json"
CustodyLoadoutSwitch.settings = {
	auto_open_menu = true,
	menu_delay = 0.8,
	show_onscreen_button = false,
	button_position = 1,
	max_displayed_sets = 30,
	chat_notification = true,
	mark_current_set = true
}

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

	MenuCallbackHandler.CustodyLoadoutSwitch_Save = function(this, item)
		CustodyLoadoutSwitch:Save()
	end

	MenuCallbackHandler.CustodyLoadoutSwitch_KeybindOpen = function()
		if CustodyLoadoutSwitch.try_open_menu then
			CustodyLoadoutSwitch.try_open_menu()
		end
	end

	CustodyLoadoutSwitch:Load()
	MenuHelper:LoadFromJsonFile(
		CustodyLoadoutSwitch.path .. "menu/options.json",
		CustodyLoadoutSwitch,
		CustodyLoadoutSwitch.settings
	)
end)
