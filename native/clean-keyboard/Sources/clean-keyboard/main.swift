import Carbon.HIToolbox
import CleanKeyboardCore
import Foundation

// Run by Ripcord, as its child: one line of JSON in, then the list, or, while the keys are off,
// a line a second with the time left. Ripcord ends a lock with SIGTERM when the list is left.
func fail(_ message: String) -> Never {
  FileHandle.standardError.write(Data((message + "\n").utf8))
  exit(1)
}

func write(_ answer: Answer) {
  FileHandle.standardOutput.write(Data((answer.line + "\n").utf8))
}

let input = FileHandle.standardInput.readDataToEndOfFile()
guard let request = try? JSONDecoder().decode(Request.self, from: input) else {
  fail("Couldn't read the request.")
}
switch request.plan {
case .refuse(let why): fail(why)
case .answer(let answer): write(answer)
case .lock(let seconds, let lock, let last): hold(seconds: seconds, lock: lock, last: last)
}

/// Turns the keys off and writes the time left once a second, until the time, ⌃U, SIGTERM (not
/// caught: macOS drops the tap with the process) or Ripcord's going.
func hold(seconds: Int, lock: Lock, last: Answer) -> Never {
  // Ripcord's SIGTERM and its closed pipe must end this, whatever was inherited: an ignored
  // signal survives exec.
  signal(SIGTERM, SIG_DFL)
  signal(SIGPIPE, SIG_DFL)
  let parent = getppid()
  // Started by nothing that could stop it.
  guard parent != 1 else { fail("Clean Keyboard didn't start.") }
  // Keys would reach that field or app anyway, while the list says they're off.
  guard !IsSecureEventInputEnabled() else { fail(Refusal.secureInput) }

  // Every line is written here, in turn, so none follows the last.
  let lines = DispatchQueue(label: "lines")
  // Off the main thread and the lines' queue, so nothing stuck there can keep the keys off:
  // the tap goes with the process a second later even if Ripcord has stopped reading.
  let end: @Sendable () -> Void = {
    DispatchQueue.global().asyncAfter(deadline: .now() + 1) { _exit(0) }
    lines.async {
      write(last)
      exit(0)
    }
  }
  let tap = KeyTapThread(lock: lock, onEndKeys: end)
  guard tap.startTap() else { fail(Refusal.noAccess) }

  let endsAt = Date.now.addingTimeInterval(TimeInterval(seconds))
  if seconds > 0 {
    DispatchQueue.global().asyncAfter(wallDeadline: .now() + .seconds(seconds), execute: end)
  }
  let tick = DispatchSource.makeTimerSource(queue: lines)
  tick.schedule(deadline: .now(), repeating: 1)
  tick.setEventHandler {
    // Ripcord went without stopping this: nobody is left to read a last line.
    if getppid() != parent { exit(0) }
    let left = seconds > 0 ? Int(endsAt.timeIntervalSinceNow.rounded(.up)) : 0
    if seconds > 0, left <= 0 { return end() }
    write(.countdown(left))
  }
  tick.resume()
  withExtendedLifetime((tap, tick)) { dispatchMain() }
}

/// The event tap on a thread of its own, with a run loop that does nothing else: one that's
/// slow would let macOS switch the tap off, and keys through, until it was turned back on.
final class KeyTapThread: Thread, @unchecked Sendable {
  // Written on the tap's thread before `ready` is signalled, read after it.
  private var tap: CFMachPort?
  private var started = false
  private let ready = DispatchSemaphore(value: 0)
  private let lock: Lock
  /// Called on the tap's thread when ⌃U is pressed.
  private let onEndKeys: @Sendable () -> Void

  init(lock: Lock, onEndKeys: @escaping @Sendable () -> Void) {
    self.lock = lock
    self.onEndKeys = onEndKeys
    super.init()
    name = "Clean Keyboard"
  }

  /// Starts the thread and its tap; false when macOS refused the tap.
  func startTap() -> Bool {
    start()
    ready.wait()
    return started
  }

  override func main() {
    guard
      let tap = CGEvent.tapCreate(
        tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap,
        eventsOfInterest: lock.eventMask, callback: keyTapCallback,
        userInfo: Unmanaged.passUnretained(self).toOpaque())
    else {
      ready.signal()
      return
    }
    self.tap = tap
    CFRunLoopAddSource(
      CFRunLoopGetCurrent(), CFMachPortCreateRunLoopSource(nil, tap, 0), .commonModes)
    CGEvent.tapEnable(tap: tap, enable: true)
    started = true
    ready.signal()
    CFRunLoopRun()
  }

  fileprivate func handle(_ type: CGEventType, _ event: CGEvent) -> Unmanaged<CGEvent>? {
    // macOS switches a tap off when it's slow or the user acts; back on, or keys would leak.
    if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
      if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
      return nil
    }
    let verdict = lock.verdict(
      type: type, keycode: event.getIntegerValueField(.keyboardEventKeycode), flags: event.flags)
    switch verdict {
    case .pass: return Unmanaged.passUnretained(event)
    case .end: onEndKeys()
    case .swallow: break
    }
    return nil
  }
}

/// The tap's C callback, handing each event to the thread object it was created for.
private func keyTapCallback(
  proxy: CGEventTapProxy, type: CGEventType, event: CGEvent, userInfo: UnsafeMutableRawPointer?
) -> Unmanaged<CGEvent>? {
  guard let userInfo else { return Unmanaged.passUnretained(event) }
  return Unmanaged<KeyTapThread>.fromOpaque(userInfo).takeUnretainedValue().handle(type, event)
}
