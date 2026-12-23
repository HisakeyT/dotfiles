----------------------------------------------------
-- resurrect (workspace の保存・復元)
-- https://github.com/MLFlexer/resurrect.wezterm
--
-- NOTE: ファイル名を resurrect.lua にしないこと。
-- プラグイン内部の require("resurrect") がこのファイルを読んでしまう。
----------------------------------------------------
local wezterm = require("wezterm")
local act = wezterm.action

local resurrect = wezterm.plugin.require("https://github.com/MLFlexer/resurrect.wezterm")

-- 保存データ(平文JSON・画面内容を含む)は dotfiles 外に置く
local resurrect_dir = wezterm.home_dir .. "/.local/state/wezterm/resurrect/"
resurrect.state_manager.change_state_save_dir(resurrect_dir)
local open_workspaces_file = resurrect_dir .. "open_workspaces"

-- NOTE: restore_workspace は opts.window / tab / pane を書き換えるため、
-- 使い回すと2つ目以降の workspace が前のウィンドウに復元されてしまう。毎回新しく作ること。
local function restore_opts()
	return {
		spawn_in_workspace = true,
		relative = true,
		restore_text = true,
		on_pane_restore = resurrect.tab_state.default_on_pane_restore,
	}
end

-- 開いている全 workspace を保存し、名前の一覧を書き出す(1行目はアクティブな workspace)
local function save_all_workspaces()
	local active = wezterm.mux.get_active_workspace()
	local names = { active }
	for _, name in ipairs(wezterm.mux.get_workspace_names()) do
		local state = { workspace = name, window_states = {} }
		for _, mux_win in ipairs(wezterm.mux.all_windows()) do
			if mux_win:get_workspace() == name then
				table.insert(state.window_states, resurrect.window_state.get_window_state(mux_win))
			end
		end
		if #state.window_states > 0 then
			resurrect.state_manager.save_state(state)
			if name ~= active then
				table.insert(names, name)
			end
		end
	end
	local f = io.open(open_workspaces_file, "w")
	if f then
		f:write(table.concat(names, "\n") .. "\n")
		f:close()
	end
end

-- 起動時に保存済みの全 workspace を復元
local function restore_all_workspaces()
	local names = {}
	local f = io.open(open_workspaces_file, "r")
	if f then
		for line in f:lines() do
			if line ~= "" then
				table.insert(names, line)
			end
		end
		f:close()
	end
	local restored = false
	for _, name in ipairs(names) do
		local ok, err = pcall(function()
			local state = resurrect.state_manager.load_state(name, "workspace")
			if state.window_states and #state.window_states > 0 then
				resurrect.workspace_state.restore_workspace(state, restore_opts())
				restored = true
			end
		end)
		if not ok then
			wezterm.log_error("resurrect: failed to restore " .. name .. ": " .. tostring(err))
		end
	end
	if restored then
		wezterm.mux.set_active_workspace(names[1])
	else
		wezterm.mux.spawn_window({}) -- 何も復元できなければ通常のウィンドウを開く
	end
end

local keys = {
	{
		-- workspace を保存(全 workspace と起動時の復元一覧も更新)
		key = "w",
		mods = "ALT",
		action = wezterm.action_callback(function(win, pane)
			save_all_workspaces()
		end),
	},
	{
		-- 保存済み workspace を選んで復元
		key = "r",
		mods = "ALT",
		action = wezterm.action_callback(function(win, pane)
			resurrect.fuzzy_loader.fuzzy_load(win, pane, function(id, label)
				id = string.match(id, "([^/]+)$")
				id = string.match(id, "(.+)%..+$")
				local state = resurrect.state_manager.load_state(id, "workspace")
				resurrect.workspace_state.restore_workspace(state, restore_opts())
				win:perform_action(act.SwitchToWorkspace({ name = id }), pane)
			end, { ignore_windows = true, ignore_tabs = true })
		end),
	},
	{
		-- workspace 切り替え
		key = "s",
		mods = "ALT",
		action = act.ShowLauncherArgs({ flags = "FUZZY|WORKSPACES" }),
	},
}

local M = {}

function M.apply_to_config(config)
	-- 自動保存はしない。保存は Alt+W のみ
	wezterm.on("gui-startup", restore_all_workspaces)

	config.keys = config.keys or {}
	for _, k in ipairs(keys) do
		table.insert(config.keys, k)
	end
end

return M
