local colors = require("colors")
local icons = require("icons")
local settings = require("settings")

local workspace_names = { "I", "B", "T", "N", "S", "A", "1", "2" }
local laptop_display = 1
local workspace_items = {}
local workspace_brackets = {}
local workspace_paddings = {}
local workspace_app_slots = {}

-- Real app icons (the .app's own icon) are drawn in pre-made slot items,
-- because one sketchybar item can only show one image.
local max_apps_per_workspace = 6
local app_icon_size = 20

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
    label = { drawing = false },
    -- Bracket height 30 = item height 26 + 2 * padding 2, so the outline ring
    -- is the same thickness on all four sides.
    padding_right = 2,
    padding_left = 2,
    background = { drawing = false, height = 26 },
    popup = { background = { border_width = 5, border_color = colors.black } }
  })

  workspace_items[workspace_name] = space

  local slots = {}
  local bracket_members = { space.name }
  for slot_index = 1, max_apps_per_workspace do
    local slot = sbar.add("item", "space." .. workspace_name .. ".app." .. slot_index, {
      position = "left",
      drawing = false,
      width = app_icon_size,
      padding_left = 0,
      padding_right = 0,
      icon = { drawing = false },
      label = { drawing = false },
      background = {
        drawing = true,
        color = colors.transparent,
        border_width = 0,
        image = { drawing = true, scale = 0.6 },
      },
    })
    slot:subscribe("mouse.clicked", function()
      sbar.exec("aerospace workspace " .. workspace_name)
    end)
    slots[slot_index] = slot
    table.insert(bracket_members, slot.name)
  end
  workspace_app_slots[workspace_name] = slots

  -- The bracket draws the box: dark fill plus the outline (red when focused).
  local space_bracket = sbar.add("bracket", bracket_members, {
    background = {
      color = colors.with_alpha(colors.black, 0.6),
      border_color = colors.purple_focus,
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
    })
    workspace_brackets[workspace_name]:set({
      background = {
        border_color = selected and colors.red_focus or colors.purple_focus,
        border_width = 2,
        height = 30,
      }
    })
  end
end

-- One aerospace call for all workspaces instead of one per workspace
local function update_app_icons()
  sbar.exec("aerospace list-windows --all --format '%{workspace}|%{app-bundle-id}'", function(output)
    local bundles_by_workspace = {}
    local seen = {}
    for _, workspace_name in ipairs(workspace_names) do
      bundles_by_workspace[workspace_name] = {}
      seen[workspace_name] = {}
    end

    for workspace_name, raw_bundle_id in output:gmatch("([^|\r\n]+)|([^\r\n]*)") do
      local bundle_id = raw_bundle_id:gsub("^%s+", ""):gsub("%s+$", "")
      local seen_apps = seen[workspace_name]
      if seen_apps and bundle_id ~= "" and not seen_apps[bundle_id] then
        seen_apps[bundle_id] = true
        table.insert(bundles_by_workspace[workspace_name], bundle_id)
      end
    end

    for _, workspace_name in ipairs(workspace_names) do
      local bundles = bundles_by_workspace[workspace_name]
      local shown = math.min(#bundles, max_apps_per_workspace)
      for slot_index, slot in ipairs(workspace_app_slots[workspace_name]) do
        if slot_index <= shown then
          slot:set({
            drawing = true,
            background = { image = { string = "app." .. bundles[slot_index] } },
            -- The image is drawn at the slot's left edge and brackets ignore item
            -- padding, so spacing comes from the width: 4pt between icons, 14pt
            -- after the last one so it clears the outline.
            width = app_icon_size + (slot_index == shown and 14 or 4),
          })
        else
          slot:set({ drawing = false })
        end
      end
      -- tighten the gap after the letter when icons follow it
      workspace_items[workspace_name]:set({
        icon = { padding_right = shown > 0 and 4 or 8 },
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
      for _, slot in ipairs(workspace_app_slots[workspace_name]) do
        slot:set({ display = display })
      end
    end
  end)
end

workspace_observer:subscribe("display_change", update_display_assignment)
update_display_assignment()
