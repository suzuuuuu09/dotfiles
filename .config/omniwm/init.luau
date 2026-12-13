--!strict

local wm = omniwm

local function closeOtherWindows(ctx: ConfigContext)
  local currentId = ctx.windowId

  if currentId == nil then
    return
  end

  for _, window in ctx.workspaceWindows or {} do
    if window.id ~= currentId then
      wm.dispatch("window", "close", window.id)
    end
  end
end

-- モード内に Option+Shift+HJKL を使わないのは、モードのキーが settings.luau の同じキーを通常時も無効にするため
local service = wm.keymap.mode("service", { oneShot = true })

wm.keymap.set("Option+Shift+Semicolon", service)
wm.keymap.set("H", wm.cmd.move("left"), { mode = "service" })
wm.keymap.set("J", wm.cmd.move("down"), { mode = "service" })
wm.keymap.set("K", wm.cmd.move("up"), { mode = "service" })
wm.keymap.set("L", wm.cmd.move("right"), { mode = "service" })
wm.keymap.set("R", wm.cmd.balanceSizes(), { mode = "service" })
wm.keymap.set("F", wm.cmd.toggleFocusedWindowFloating(), { mode = "service" })
wm.keymap.set("Delete", closeOtherWindows, { mode = "service", reads = { "workspaceWindows" } })

local function moveWorkspaceToNextMonitor(ctx: ConfigContext)
  local workspace = ctx.workspace

  if workspace == nil then
    return
  end

  local monitors: { ConfigMonitorRow } = {}

  for _, monitor in ctx.monitors or {} do
    if monitor.frame ~= nil then
      table.insert(monitors, monitor)
    end
  end

  if #monitors < 2 then
    return
  end

  table.sort(monitors, function(a: ConfigMonitorRow, b: ConfigMonitorRow): boolean
    local aFrame = a.frame
    local bFrame = b.frame

    if aFrame == nil or bFrame == nil then
      return false
    end

    if aFrame.x ~= bFrame.x then
      return aFrame.x < bFrame.x
    end

    return aFrame.y < bFrame.y
  end)

  local currentIndex = 0

  for index, monitor in monitors do
    if monitor.current == true then
      currentIndex = index
      break
    end
  end

  if currentIndex == 0 then
    return
  end

  local targetIndex = if currentIndex == #monitors then 1 else currentIndex + 1
  local currentFrame = monitors[currentIndex].frame
  local targetFrame = monitors[targetIndex].frame

  if currentFrame == nil or targetFrame == nil then
    return
  end

  local dx = (targetFrame.x + targetFrame.width / 2) - (currentFrame.x + currentFrame.width / 2)
  local dy = (targetFrame.y + targetFrame.height / 2) - (currentFrame.y + currentFrame.height / 2)

  -- ponytail: 方向指定でしか移動できないため、3台以上では末尾からの折り返しが隣の画面止まりになる
  local direction = if math.abs(dx) >= math.abs(dy)
    then (if dx >= 0 then "right" else "left")
    else (if dy >= 0 then "up" else "down")

  wm.dispatch("workspace", "move-to-monitor", workspace, direction, { force = true })
end

wm.keymap.set("Option+Shift+Tab", moveWorkspaceToNextMonitor, { reads = { "monitors", "frames", "details" } })
