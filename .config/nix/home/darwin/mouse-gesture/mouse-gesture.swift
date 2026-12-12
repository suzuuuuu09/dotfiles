import Cocoa

let syntheticTag: Int64 = 0x53555A55

final class GestureController {
  var tap: CFMachPort?
  var isTracking = false
  var startPoint = CGPoint.zero
  var lastPoint = CGPoint.zero
  var directions: [String] = []
  let threshold: CGFloat = 45.0

  // Vivaldi はネイティブジェスチャーがあるため除外
  let targetBundleIDs: Set<String> = [
    "app.zen-browser.zen",
    "company.thebrowser.dia",
    "company.thebrowser.Browser",
    "org.mozilla.firefox",
    "org.mozilla.floorp",
    "com.google.Chrome",
    "com.apple.Safari",
    "com.brave.Browser",
    "com.microsoft.edgemac",
    "ai.perplexity.comet",
    "com.kagi.kagimacOS",
    "net.imput.helium",
  ]

  let queryValueAllowed: CharacterSet = {
    var allowed = CharacterSet.urlQueryAllowed
    allowed.remove(charactersIn: "&=+?#%")
    return allowed
  }()

  func frontmostTargetApp() -> NSRunningApplication? {
    guard let app = NSWorkspace.shared.frontmostApplication,
          let id = app.bundleIdentifier,
          targetBundleIDs.contains(id)
    else { return nil }
    return app
  }

  func sendKey(_ keyCode: CGKeyCode, flags: CGEventFlags = .maskCommand) {
    let src = CGEventSource(stateID: .hidSystemState)
    guard let down = CGEvent(keyboardEventSource: src, virtualKey: keyCode, keyDown: true),
          let up = CGEvent(keyboardEventSource: src, virtualKey: keyCode, keyDown: false)
    else { return }
    down.flags = flags
    up.flags = flags
    down.post(tap: .cghidEventTap)
    up.post(tap: .cghidEventTap)
  }

  func passThroughRightClick(at point: CGPoint) {
    let src = CGEventSource(stateID: .hidSystemState)
    guard let down = CGEvent(mouseEventSource: src, mouseType: .rightMouseDown, mouseCursorPosition: point, mouseButton: .right),
          let up = CGEvent(mouseEventSource: src, mouseType: .rightMouseUp, mouseCursorPosition: point, mouseButton: .right)
    else { return }
    down.setIntegerValueField(.eventSourceUserData, value: syntheticTag)
    up.setIntegerValueField(.eventSourceUserData, value: syntheticTag)
    down.post(tap: .cghidEventTap)
    up.post(tap: .cghidEventTap)
  }

  func snapshotPasteboard(_ pb: NSPasteboard) -> [[(NSPasteboard.PasteboardType, Data)]] {
    (pb.pasteboardItems ?? []).map { item in
      item.types.compactMap { type in
        item.data(forType: type).map { (type, $0) }
      }
    }
  }

  func restorePasteboard(
    _ pb: NSPasteboard,
    snapshot: [[(NSPasteboard.PasteboardType, Data)]],
    expectedChangeCount: Int
  ) {
    guard pb.changeCount == expectedChangeCount else { return }
    pb.clearContents()
    let restoredItems: [NSPasteboardItem] = snapshot.compactMap { entries in
      guard !entries.isEmpty else { return nil }
      let item = NSPasteboardItem()
      for (type, data) in entries {
        item.setData(data, forType: type)
      }
      return item
    }
    if !restoredItems.isEmpty {
      pb.writeObjects(restoredItems)
    }
  }

  func makeGoogleSearchURL(for query: String) -> URL? {
    guard let encoded = query.addingPercentEncoding(withAllowedCharacters: queryValueAllowed) else {
      return nil
    }
    var components = URLComponents()
    components.scheme = "https"
    components.host = "www.google.com"
    components.path = "/search"
    components.percentEncodedQuery = "q=\(encoded)"
    return components.url
  }

  func searchSelectedText(in app: NSRunningApplication) {
    let pb = NSPasteboard.general
    let snapshot = snapshotPasteboard(pb)
    let beforeCopyCount = pb.changeCount
    sendKey(8) // Cmd+C

    DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
      let afterCopyCount = pb.changeCount
      guard afterCopyCount != beforeCopyCount else { return }

      let raw = pb.string(forType: .string)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
      guard !raw.isEmpty,
            let url = self.makeGoogleSearchURL(for: raw),
            let appURL = app.bundleURL
      else {
        self.restorePasteboard(pb, snapshot: snapshot, expectedChangeCount: afterCopyCount)
        return
      }

      NSWorkspace.shared.open([url], withApplicationAt: appURL, configuration: NSWorkspace.OpenConfiguration())

      DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
        self.restorePasteboard(pb, snapshot: snapshot, expectedChangeCount: afterCopyCount)
      }
    }
  }

  func execute(_ gesture: String, app: NSRunningApplication) {
    switch gesture {
    case "D":  // ↓: 新規タブ
      sendKey(17) // Cmd+T
    case "DR": // ↓→: タブを閉じる
      sendKey(13) // Cmd+W
    case "U":  // ↑: 選択テキストをGoogle検索（方向を変えたい場合はここを変更）
      searchSelectedText(in: app)
    default:
      break
    }
  }

  func handle(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
    if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
      if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
      return Unmanaged.passUnretained(event)
    }
    if event.getIntegerValueField(.eventSourceUserData) == syntheticTag {
      return Unmanaged.passUnretained(event)
    }

    switch type {
    case .rightMouseDown:
      guard frontmostTargetApp() != nil else { return Unmanaged.passUnretained(event) }
      isTracking = true
      startPoint = event.location
      lastPoint = event.location
      directions = []
      return nil

    case .rightMouseDragged:
      guard isTracking else { return Unmanaged.passUnretained(event) }
      let cur = event.location
      let dx = cur.x - lastPoint.x
      let dy = cur.y - lastPoint.y
      if hypot(dx, dy) >= threshold {
        let dir = abs(dx) > abs(dy) ? (dx > 0 ? "R" : "L") : (dy > 0 ? "D" : "U")
        if directions.last != dir { directions.append(dir) }
        lastPoint = cur
      }
      return nil

    case .rightMouseUp:
      guard isTracking else { return Unmanaged.passUnretained(event) }
      isTracking = false
      let gesture = directions.joined()
      if gesture.isEmpty {
        passThroughRightClick(at: startPoint)
      } else if let app = frontmostTargetApp() {
        execute(gesture, app: app)
      }
      return nil

    default:
      return Unmanaged.passUnretained(event)
    }
  }
}

let controller = GestureController()
let mask: CGEventMask =
  (1 << CGEventType.rightMouseDown.rawValue)
  | (1 << CGEventType.rightMouseDragged.rawValue)
  | (1 << CGEventType.rightMouseUp.rawValue)

guard let tap = CGEvent.tapCreate(
  tap: .cgSessionEventTap,
  place: .headInsertEventTap,
  options: .defaultTap,
  eventsOfInterest: mask,
  callback: { _, type, event, _ in
    controller.handle(type: type, event: event)
  },
  userInfo: nil
) else {
  fputs("mouse-gesture: Accessibility permission required\n", stderr)
  exit(1)
}

controller.tap = tap
let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
CFRunLoopAddSource(CFRunLoopGetCurrent(), source, .commonModes)
CGEvent.tapEnable(tap: tap, enable: true)
CFRunLoopRun()
