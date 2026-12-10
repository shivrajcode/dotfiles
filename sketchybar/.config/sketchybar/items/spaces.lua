local colors = require("colors")
local icons = require("icons")
local settings = require("settings")
local app_icons = require("helpers.app_icons")

local workspace_names = { "I", "B", "T", "N", "S", "A", "1", "2" }
local laptop_display = 1
local workspace_items = {}
local workspace_brackets = {}
local workspace_paddings = {}

for _, workspace_name in ipairs(workspace_names) do
  local space = sbar.add("item", "space." .. workspace_name, {
    position = "left",
    icon = {
      font = { family = settings.font.numbers },
      string = workspace_name,
      padding_left = 8,
      padding_right = 8,
      color = colors.grey,
      highlight_color = colors.red_focus,
    },
    label = {
      width = 0,
      padding_left = 0,
      padding_right = 0,
      color = colors.grey,
      highlight_color = colors.red_focus,
      font = "sketchybar-app-font:Regular:12.0",
      y_offset = -1,
    },
    -- Bracket height must equal background.height (26) + 2 * padding (2) = 30,
    -- so the outline ring is the same thickness on all four sides.
    padding_right = 2,
    padding_left = 2,
    background = {
      color = colors.with_alpha(colors.black, 0.6),
      border_width = 0,
      height = 26,
      -- outer ring radius (7, set on the bracket below) minus the 2pt gap, so corners stay concentric
      corner_radius = 5,
    },
    popup = { background = { border_width = 5, border_color = colors.black } }
  })

  workspace_items[workspace_name] = space

  -- Single item bracket for space items to achieve double border on highlight
  local space_bracket = sbar.add("bracket", { space.name }, {
    background = {
      color = colors.transparent,
      border_color = colors.purple_idle,
      height = 30,
      border_width = 2,
      corner_radius = 7,
    }
  })
  workspace_brackets[workspace_name] = space_bracket

  -- Padding space (follows its workspace's display so hidden workspaces leave no gap)
  local padding = sbar.add("item", "space.padding." .. workspace_name, {
    position = "left",
    script = "",
    width = settings.group_paddings,
  })
  workspace_paddings[workspace_name] = padding

  space:subscribe("mouse.clicked", function()
    sbar.exec("aerospace workspace " .. workspace_name)
  end)
end

local function update_highlight(focused_workspace)
  for _, workspace_name in ipairs(workspace_names) do
    local selected = workspace_name == focused_workspace
    workspace_items[workspace_name]:set({
      icon = { highlight = selected, },
      label = { highlight = selected },
      background = {
        color = colors.with_alpha(colors.black, 0.6),
      }
    })
    workspace_brackets[workspace_name]:set({
      background = {
        border_color = selected and colors.red_focus or colors.purple_idle,
        border_width = 2,
        height = 30,
      }
    })
  end
end

-- One aerospace call for all workspaces instead of one per workspace
local function update_app_icons()
  sbar.exec("aerospace list-windows --all --format '%{workspace}|%{app-name}'", function(output)
    local seen = {}
    local icons_by_workspace = {}
    for _, workspace_name in ipairs(workspace_names) do
      seen[workspace_name] = {}
      icons_by_workspace[workspace_name] = {}
    end

    for workspace_name, raw_application_name in output:gmatch("([^|\r\n]+)|([^\r\n]*)") do
      -- strip whitespace and the invisible U+200E mark some apps (WhatsApp) prefix their name with
      local application_name = raw_application_name:gsub("\226\128\142", ""):gsub("^%s+", ""):gsub("%s+$", "")
      local seen_apps = seen[workspace_name]
      if seen_apps and application_name ~= "" and not seen_apps[application_name] then
        seen_apps[application_name] = true
        table.insert(icons_by_workspace[workspace_name], app_icons[application_name] or app_icons["Default"])
      end
    end

    for _, workspace_name in ipairs(workspace_names) do
      local application_icons = icons_by_workspace[workspace_name]
      workspace_items[workspace_name]:set({
        label = {
          string = table.concat(application_icons, " "),
          width = #application_icons > 0 and "dynamic" or 0,
          padding_right = #application_icons > 0 and 8 or 0,
        }
      })
    end
  end)
end

local workspace_observer = sbar.add("item", {
  drawing = false,
  updates = true,
})

workspace_observer:subscribe("aerospace_workspace_change", function(env)
  update_highlight(env.FOCUSED_WORKSPACE)
  update_app_icons()
end)

sbar.exec("aerospace list-workspaces --focused", function(output)
  update_highlight(output:gsub("%s+$", ""))
end)
update_app_icons()

local function update_display_assignment()
  sbar.exec("aerospace list-monitors", function(output)
    local external_display = nil
    for display_id, display_name in output:gmatch("(%d+)%s*|%s*([^\r\n]+)") do
      if display_name:match("Built%-in Retina Display") then
        laptop_display = tonumber(display_id)
      elseif external_display == nil then
        external_display = tonumber(display_id)
      end
    end

    for _, workspace_name in ipairs(workspace_names) do
      local is_laptop_workspace = workspace_name == "I" or workspace_name == "B" or workspace_name == "T" or workspace_name == "S"
      local display = external_display ~= nil and not is_laptop_workspace
        and external_display or laptop_display
      workspace_items[workspace_name]:set({ display = display })
      workspace_brackets[workspace_name]:set({ display = display })
      workspace_paddings[workspace_name]:set({ display = display })
    end
  end)
end

workspace_observer:subscribe("display_change", update_display_assignment)
update_display_assignment()
