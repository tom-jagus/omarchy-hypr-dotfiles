-- Loaded before Omarchy defaults. Keep core/essential bindings, but omit
-- optional preinstalled-app bindings that our personal bindings replace.
omarchy_preinstalled_bindings = false

-- Register the personal console before Omarchy requires its default module.
local directory = assert(debug.getinfo(1, "S").source:sub(2):match("^(.*)/"))
package.preload["default.hypr.qconsole"] = function()
  return dofile(directory .. "/qconsole.lua")
end

-- Keep global workspace numbers instead of per-monitor blocks.
-- Loaded before require("default.hypr.omarchy").
package.preload["default.hypr.monitor-workspaces"] = function()
  local workspaces = {}

  local current = {}
    local state_home = os.getenv("XDG_STATE_HOME")
      or (os.getenv("HOME") .. "/.local/state")
    local file = io.open(state_home .. "/omarchy/monitors/workspaces", "r")

    if file then
      for line in file:lines() do
        local connector, identity = line:match("^%d+\t([^\t]*)\t(.+)$")
        if connector and connector ~= "" then
          current[connector] = identity
        end
      end
      file:close()
    end

    function workspaces.identities()
      local monitors = {}
      local identities = {}
      local taken = {}

      for _, monitor in ipairs(hl.get_monitors()) do
        if not monitor.is_mirror then
          monitors[#monitors + 1] = monitor
        end
      end

      local function described(monitor)
        local description = monitor.description or ""
        return description ~= "" and description or monitor.name
      end

      for _, monitor in ipairs(monitors) do
        local identity = current[monitor.name]
        if identity and not taken[identity]
            and identity:gsub(" #%d+$", "") == described(monitor) then
          identities[monitor.name] = identity
          taken[identity] = true
        end
      end

      table.sort(monitors, function(left, right)
        return left.name < right.name
      end)

      for _, monitor in ipairs(monitors) do
        if not identities[monitor.name] then
          local identity = described(monitor)
          local count = 1
          while taken[identity] do
            count = count + 1
            identity = described(monitor) .. " #" .. count
          end
          identities[monitor.name] = identity
          taken[identity] = true
        end
      end

      current = identities
      return identities
    end

  function workspaces.focus(id)
    return hl.dsp.focus({ workspace = tostring(id) })
  end

  function workspaces.move_window(id, follow)
    return hl.dsp.window.move({
      workspace = tostring(id),
      follow = follow ~= false,
    })
  end

  function workspaces.move_to_monitor(direction)
    return hl.dsp.workspace.move({ monitor = direction })
  end

  function workspaces.move_window_to_monitor(direction)
    return hl.dsp.window.move({ monitor = direction })
  end

  o.workspaces = workspaces
  return workspaces
end
