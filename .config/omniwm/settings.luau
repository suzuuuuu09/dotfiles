--!strict

local settings: OmniWMSettings = {
  general = {
    defaultLayoutType = "niri",
    slideWorkspaceSwitches = true,
    preventSleepEnabled = false,
  },

  gaps = {
    size = 5,
    outer = {
      top = 5,
      bottom = 5,
      left = 5,
      right = 5,
    },
    fullscreenUsesOuterGaps = true,
  },

  -- 既定trueだと画面端で内側ギャップが外側ギャップに加算されて5にならないためfalseにする
  niri = {
    edgeGaps = false,
  },

  -- 枠幅が内部ギャップの下限になるため5にする。8だとギャップが5にならない
  borders = {
    enabled = true,
    width = 5,
    color = {
      red = 0.871,
      green = 0.914,
      blue = 1.0,
      alpha = 0.847,
    },
  },

  windowSwitcher = {
    commandTab = "disabled",
    optionTab = "disabled",
  },

  overview = {
    enabled = true,
  },

  workspaces = {
    {
      id = "AD36F001-C57E-41A5-AC1D-DF5249D007F0",
      name = "1",
      layoutType = "default",
      monitorAssignment = { type = "main" },
    },
    {
      id = "454CECD4-5E9D-4ED1-95D7-979D48817F5F",
      name = "2",
      layoutType = "default",
      monitorAssignment = { type = "main" },
    },
    {
      id = "BEB842B5-E894-4791-9FD1-397C3CDD3538",
      name = "3",
      layoutType = "default",
      monitorAssignment = { type = "main" },
    },
    {
      id = "248AA883-2261-4D45-943C-79C0E46A232B",
      name = "4",
      layoutType = "default",
      monitorAssignment = { type = "main" },
    },
    {
      id = "8B8C45D6-CE9E-41D9-BD50-BE4989D5E3DE",
      name = "5",
      layoutType = "default",
      monitorAssignment = { type = "main" },
    },
    {
      id = "5953F2BF-A378-4266-91B2-287174C4FA4D",
      name = "6",
      layoutType = "default",
      monitorAssignment = { type = "secondary" },
    },
    {
      id = "A7D5E104-6985-4516-8ED5-07F144F2A33D",
      name = "7",
      layoutType = "default",
      monitorAssignment = { type = "secondary" },
    },
    {
      id = "0E18F6B0-345A-4078-8B21-33641F07A861",
      name = "8",
      layoutType = "default",
      monitorAssignment = { type = "secondary" },
    },
    {
      id = "8D4D711C-2B2F-4FEC-86BF-FA952037738A",
      name = "9",
      layoutType = "default",
      monitorAssignment = { type = "secondary" },
    },
    {
      id = "BE4463B7-37A1-4BAF-B841-67B21D5D08A4",
      name = "10",
      displayName = "0",
      layoutType = "default",
      monitorAssignment = { type = "secondary" },
    },
  },

  hotkeys = {
    { id = "switchWorkspace.0", binding = "Option+1" },
    { id = "switchWorkspace.1", binding = "Option+2" },
    { id = "switchWorkspace.2", binding = "Option+3" },
    { id = "switchWorkspace.3", binding = "Option+4" },
    { id = "switchWorkspace.4", binding = "Option+5" },
    { id = "switchWorkspace.5", binding = "Option+6" },
    { id = "switchWorkspace.6", binding = "Option+7" },
    { id = "switchWorkspace.7", binding = "Option+8" },
    { id = "switchWorkspace.8", binding = "Option+9" },
    { id = "switchWorkspace.9", binding = "Option+0" },
    { id = "moveToWorkspace.0", binding = "Option+Shift+1" },
    { id = "moveToWorkspace.1", binding = "Option+Shift+2" },
    { id = "moveToWorkspace.2", binding = "Option+Shift+3" },
    { id = "moveToWorkspace.3", binding = "Option+Shift+4" },
    { id = "moveToWorkspace.4", binding = "Option+Shift+5" },
    { id = "moveToWorkspace.5", binding = "Option+Shift+6" },
    { id = "moveToWorkspace.6", binding = "Option+Shift+7" },
    { id = "moveToWorkspace.7", binding = "Option+Shift+8" },
    { id = "moveToWorkspace.8", binding = "Option+Shift+9" },
    { id = "moveToWorkspace.9", binding = "Option+Shift+0" },
    { id = "focus.left", binding = "Option+H" },
    { id = "focus.down", binding = "Option+J" },
    { id = "focus.up", binding = "Option+K" },
    { id = "focus.right", binding = "Option+L" },
    { id = "moveColumn.left", binding = "Option+Shift+H" },
    { id = "moveColumn.right", binding = "Option+Shift+L" },
    { id = "move.down", binding = "Option+Shift+J" },
    { id = "move.up", binding = "Option+Shift+K" },
    { id = "toggleFocusedWindowFloating", binding = "Option+Shift+Space" },
    { id = "toggleFullscreen", binding = "Option+Shift+F" },
    { id = "toggleColumnTabbed", binding = "Option+Comma" },
    { id = "toggleOverview", binding = "Option+O" },
    { id = "resizeContainerPrimarySpan.shrink", binding = "Option+Shift+Minus" },
    { id = "resizeContainerPrimarySpan.grow", binding = "Option+Shift+Equal" },
  },

  appRules = {
    {
      id = "6A31F08A-4051-4354-B439-42F4C71894A3",
      bundleId = "com.openai.codex",
      minWidth = 800,
      minHeight = 600,
    },
    {
      id = "4BA546DA-2875-4BEF-B13F-1539E833B1A0",
      bundleId = "com.eltima.cmd1.pro.mas",
      minWidth = 950,
      minHeight = 550,
    },
    {
      id = "486CEFA6-69AA-4A3C-AF27-BCD38F4F138B",
      bundleId = "com.google.Chrome",
      minWidth = 500,
      minHeight = 375,
    },
    {
      id = "979F05F4-FFA2-4EDD-B23F-08A9944C759F",
      bundleId = "dev.zed.Zed",
      minWidth = 360,
      minHeight = 240,
    },
    {
      id = "81426D13-C1A5-475E-AFBC-00BBA05042D0",
      bundleId = "com.apple.Safari",
      minWidth = 574,
      minHeight = 220,
    },
    {
      id = "1CF39647-F30D-4E76-9686-79B551F1B094",
      bundleId = "app.zen-browser.zen",
      minWidth = 500,
      minHeight = 495,
    },
    {
      id = "005C00D3-F665-47F8-BDAE-D80790E9E46B",
      bundleId = "org.mozilla.firefox",
      minWidth = 500,
      minHeight = 120,
    },
    {
      id = "C21156B1-0224-4998-97E3-8F4FA65B9F3B",
      bundleId = "company.thebrowser.dia",
      minWidth = 500,
      minHeight = 420,
    },
    {
      id = "2DE9390B-0DB4-4D0C-9ABA-06F76F1D4EA9",
      bundleId = "com.spotify.client",
      minWidth = 800,
      minHeight = 600,
    },
    {
      id = "AF752D95-8497-4844-BE20-4C93E73BAEF2",
      bundleId = "com.hnc.Discord",
      minWidth = 800,
      minHeight = 500,
    },
    {
      id = "7876C9EF-437E-4D4F-9C27-B1B02F4AABCE",
      bundleId = "com.mitchellh.ghostty",
      minWidth = 90,
      minHeight = 48,
    },
    {
      id = "8ECAB78B-BCDD-4245-BC25-1609A49B1C86",
      bundleId = "com.microsoft.Outlook",
      minWidth = 930,
      minHeight = 650,
    },
    {
      id = "552FB77D-BF0E-4737-90A6-B5BC6986C579",
      bundleId = "com.apple.MobileSMS",
      minWidth = 660,
      minHeight = 320,
    },
    {
      id = "DE1E70BD-722B-4D43-9B04-2F35435BC8F1",
      bundleId = "com.apple.finder",
      layout = "float",
    },
    {
      id = "5229CA42-9761-4CAF-805F-3E20DE6EE6DD",
      bundleId = "com.apple.systempreferences",
      layout = "float",
    },
  },
  focus = {
    followsWindowToMonitor = false,
    moveCrossesMonitorAtEdge = false,
    crossesMonitorAtEdge = false,
    moveMouseToFocusedWindow = false,
    followsMouse = true,
  },
  workspaceBar = {
    enabled = true,
  },
  mouseWarp = {
    enabled = true,
  },
  quakeTerminal = {
    backgroundBlurRadius = 0,
  },
  monitorOrientationOverrides = {
  },
}

return settings
