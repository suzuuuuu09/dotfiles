import AppKit
import ApplicationServices
import IOKit.pwr_mgt

let usage = "usage: mac-lock.swift status | probe | unlock <password-file> | lock"
let secretsDirectory = NSHomeDirectory() + "/.t3/userdata/secrets/files/"

enum Key {
  static let a: CGKeyCode = 0
  static let q: CGKeyCode = 12
  static let returnKey: CGKeyCode = 36
}

func fail(_ message: String) -> Never {
  print("error: \(message)")
  exit(1)
}

func isLocked() -> Bool {
  guard let session = CGSessionCopyCurrentDictionary() as? [String: Any] else {
    fail("no GUI session")
  }
  return session["CGSSessionScreenIsLocked"] as? Bool ?? false
}

func wait(upTo seconds: Double, until condition: () -> Bool) -> Bool {
  let deadline = Date().addingTimeInterval(seconds)
  while Date() < deadline {
    if condition() { return true }
    usleep(200_000)
  }
  return condition()
}

func press(_ key: CGKeyCode, flags: CGEventFlags = []) {
  for isDown in [true, false] {
    let event = CGEvent(keyboardEventSource: nil, virtualKey: key, keyDown: isDown)
    event?.flags = flags
    event?.post(tap: .cghidEventTap)
    usleep(20_000)
  }
}

func wakeDisplay() {
  var assertion = IOPMAssertionID(0)
  IOPMAssertionDeclareUserActivity("mac-unlock" as CFString, kIOPMUserActiveLocal, &assertion)
  sleep(1)
}

func attribute(_ element: AXUIElement, _ name: String) -> AnyObject? {
  var value: AnyObject?
  AXUIElementCopyAttributeValue(element, name as CFString, &value)
  return value
}

func secureField(in element: AXUIElement, depth: Int = 0) -> AXUIElement? {
  if attribute(element, kAXSubroleAttribute) as? String == kAXSecureTextFieldSubrole as String {
    return element
  }
  guard depth < 9 else { return nil }

  let children = attribute(element, kAXChildrenAttribute) as? [AXUIElement] ?? []
  return children.lazy.compactMap { secureField(in: $0, depth: depth + 1) }.first
}

func lockScreenField() -> AXUIElement? {
  let bundle = "com.apple.loginwindow"
  guard
    let app = NSRunningApplication.runningApplications(withBundleIdentifier: bundle).first
  else { return nil }
  return secureField(in: AXUIElementCreateApplication(app.processIdentifier))
}

/// The lock screen creates its password field only after a character key is pressed.
func revealField() -> AXUIElement? {
  for _ in 0..<20 where isLocked() {
    if let field = lockScreenField() { return field }
    press(Key.a)
    usleep(400_000)
  }
  return nil
}

func length(of field: AXUIElement) -> Int {
  (attribute(field, kAXValueAttribute) as? String)?.count ?? -1
}

func setValue(_ text: String, in field: AXUIElement) -> Bool {
  AXUIElementSetAttributeValue(field, kAXFocusedAttribute as CFString, kCFBooleanTrue)
  let result = AXUIElementSetAttributeValue(
    field, kAXValueAttribute as CFString, text as CFString)
  usleep(200_000)
  return result == .success && length(of: field) == text.count
}

func fillField(with text: String) -> AXUIElement {
  guard AXIsProcessTrusted() else { fail("Accessibility permission is missing for this app") }
  wakeDisplay()

  guard let field = revealField() else { fail("password field did not appear; nothing submitted") }
  guard setValue(text, in: field) else {
    _ = setValue("", in: field)
    fail("could not fill the field; nothing submitted")
  }
  return field
}

func probe() {
  guard isLocked() else { fail("not locked; probe needs the lock screen") }

  let field = fillField(with: "ab")
  guard setValue("", in: field) else { fail("could not clear the field") }
  print("ready")
}

func unlock(passwordFile path: String) {
  let file = URL(fileURLWithPath: path).standardizedFileURL.resolvingSymlinksInPath()
  guard file.path.hasPrefix(secretsDirectory) else {
    fail("password file must come from request_secret")
  }
  guard let contents = try? String(contentsOf: file, encoding: .utf8) else {
    fail("cannot read the password file")
  }

  let password = contents.trimmingCharacters(in: .newlines)
  guard !password.isEmpty else { fail("password file is empty") }

  if isLocked() {
    let field = fillField(with: password)
    submit(field, expectedLength: password.count)
  }

  do {
    try FileManager.default.removeItem(at: file)
  } catch {
    fail("password file was not deleted: \(file.path)")
  }

  guard !isLocked() else { fail("submitted once but still locked; password file deleted") }
  print("unlocked; password file deleted")
}

/// AXConfirm can report success without submitting, so Return follows only while the field is still filled.
func submit(_ field: AXUIElement, expectedLength: Int) {
  AXUIElementPerformAction(field, kAXConfirmAction as CFString)
  if wait(upTo: 2, until: { !isLocked() }) { return }

  if isLocked(), length(of: field) == expectedLength {
    press(Key.returnKey)
  }
  _ = wait(upTo: 6, until: { !isLocked() })
}

func lock() {
  if !isLocked() {
    press(Key.q, flags: [.maskCommand, .maskControl])
  }
  guard wait(upTo: 6, until: isLocked) else { fail("still unlocked") }
  print("locked")
}

let arguments = Array(CommandLine.arguments.dropFirst())
switch (arguments.first, arguments.count) {
case ("status", 1): print(isLocked() ? "locked" : "unlocked")
case ("probe", 1): probe()
case ("unlock", 2): unlock(passwordFile: arguments[1])
case ("lock", 1): lock()
default: fail(usage)
}
