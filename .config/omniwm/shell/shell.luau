return {
  profile = "default",
  profiles = {
    default = {
      -- 右側は macOS 標準のメニューバーを残す。RunCat など常駐アプリのアイコンは OmniWM のバーに取り込めないため
      center = {},
      trailing = {
      },
      workspaceBar = {
        fullWidth = false,
        notchMode = "fillLeftOfNotch",
        systemStatsButton = false,
      },
      hiddenBar = {
        enabled = false,
      },
      leading = {
        "apple-menu",
        "app-menu",
        "omniwm",
        "workspaces",
        "scratchpads",
      },
    },
  },
}
