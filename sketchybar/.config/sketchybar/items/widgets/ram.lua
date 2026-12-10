local icons = require("icons")
local colors = require("colors")
local settings = require("settings")

-- Execute the native event provider which reports used RAM every 2.0 seconds.
sbar.exec("killall ram_load >/dev/null; $CONFIG_DIR/helpers/event_providers/ram_load/bin/ram_load ram_update 2.0")

local ram = sbar.add("graph", "widgets.ram", 42, {
  position = "right",
  graph = { color = colors.blue },
  background = {
    height = 22,
    color = { alpha = 0 },
    border_color = { alpha = 0 },
    drawing = true,
  },
  icon = { string = icons.ram },
  label = {
    string = "ram ??%",
    font = {
      family = settings.font.numbers,
      style = settings.font.style_map["Bold"],
      size = 9.0,
    },
    align = "right",
    padding_right = 0,
    width = 0,
    y_offset = 4,
  },
  padding_right = settings.paddings + 6,
})

ram:subscribe("ram_update", function(env)
  local usage = tonumber(env.ram_usage)
  ram:push({ usage / 100. })
  ram:set({ label = "ram " .. env.ram_usage .. "%" })
end)

ram:subscribe("mouse.clicked", function()
  sbar.exec("open -a 'Activity Monitor'")
end)

sbar.add("bracket", "widgets.ram.bracket", { ram.name }, {
  background = { color = colors.with_alpha(colors.black, 0.6), border_width = 1, border_color = colors.purple_soft, corner_radius = 7 }
})

sbar.add("item", "widgets.ram.padding", {
  position = "right",
  width = settings.group_paddings,
})