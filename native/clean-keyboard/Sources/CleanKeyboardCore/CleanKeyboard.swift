import Carbon.HIToolbox
import CoreGraphics
import Foundation

/// What Ripcord writes on stdin: the options, a row's action with its seconds, and whether this
/// Ripcord reads answers line by line.
public struct Request: Decodable, Sendable {
  public var preferences: [String: String] = [:]
  public var action: String?
  public var data: Payload?
  public var lines = false

  /// What a row hands back: its seconds, 0 for Forever.
  public struct Payload: Codable, Equatable, Sendable {
    public var seconds: Int
  }

  enum CodingKeys: String, CodingKey { case preferences, action, data, lines }

  public init(from decoder: Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    preferences = try container.decodeIfPresent([String: String].self, forKey: .preferences) ?? [:]
    action = try container.decodeIfPresent(String.self, forKey: .action)
    // Anything but a row's own payload is no payload, and anything but `true` no lines: no lock.
    data = try? container.decodeIfPresent(Payload.self, forKey: .data)
    lines = (try? container.decodeIfPresent(Bool.self, forKey: .lines)) == true
  }

  /// What a run does. Only a Ripcord that reads lines, and so can stop this when the list is
  /// left, gets a lock: an older one waits for the exit, with the keys off and nothing shown.
  public var plan: Plan {
    let lock = Lock(
      // On unless switched off, as the built-in's default; clicks only when switched on.
      functionKeys: preferences["lock-function-keys"] != "false",
      mouseClicks: preferences["lock-mouse-clicks"] == "true")
    let seconds: Int
    let last: Answer
    if let action {
      // The payload came back from Ripcord: only a row's own seconds lock.
      guard action == "lock",
        let row = LockDuration.all.first(where: { $0.seconds == data?.seconds })
      else { return .refuse("No such action.") }
      guard lines else { return .answer(.update) }
      (seconds, last) = (row.seconds, .unlocked)
    } else {
      // A value that isn't one of the menu's is Always Ask, so it can't lock by surprise.
      guard lines, let preferred = LockDuration.defaults[preferences["duration"] ?? ""] else {
        return .answer(.durations)
      }
      (seconds, last) = (preferred, .durations)
    }
    return .lock(seconds: seconds, lock, last: last)
  }
}

public enum Plan: Equatable, Sendable {
  case answer(Answer)
  /// 0 seconds: until ⌃U. `last` is the line written as the lock ends.
  case lock(seconds: Int, Lock, last: Answer)
  case refuse(String)
}

/// The times to choose from, as Raycast's Clean Keyboard lists them.
public struct LockDuration: Equatable, Sendable {
  public let title: String
  /// 0 for Forever.
  public let seconds: Int

  /// The row's icon, by the unit its time is told in.
  public var icon: String {
    switch seconds {
    case 0: "infinity"
    case ..<60: "stopwatch"
    case ..<3600: "clock"
    default: "hourglass"
    }
  }

  public static let all = [
    LockDuration(title: "15 seconds", seconds: 15),
    LockDuration(title: "30 seconds", seconds: 30),
    LockDuration(title: "1 minute", seconds: 60),
    LockDuration(title: "2 minutes", seconds: 120),
    LockDuration(title: "5 minutes", seconds: 300),
    LockDuration(title: "1 hour", seconds: 3600),
    LockDuration(title: "24 hours", seconds: 86_400),
    LockDuration(title: "Forever", seconds: 0),
  ]

  /// The Default Duration option's values; Always Ask ("ask") has none.
  public static let defaults: [String: Int] = [
    "15": 15, "30": 30, "60": 60, "120": 120, "300": 300, "3600": 3600, "86400": 86_400,
    "forever": 0,
  ]
}

/// One line of an answer: the list, the countdown in the list's place, or a line over the screen.
public struct Answer: Encodable, Equatable, Sendable {
  public var sections: [Section]?
  public var placeholder: String?
  public var emptyTitle: String?
  public var empty: String?
  public var hud: String?

  public struct Section: Encodable, Equatable, Sendable {
    public var title: String
    public var items: [Item]
  }

  public struct Item: Encodable, Equatable, Sendable {
    public var id: String
    public var title: String
    /// A name in Ripcord's icon table; one without it shows the extension's icon.
    public var icon: [String: String]
    public var actions: [Action]
  }

  public struct Action: Encodable, Equatable, Sendable {
    public var title = "Lock Keyboard"
    public var type = "run"
    public var icon = "lock"
    public var action = "lock"
    public var data: Request.Payload
  }

  public static let durations = Answer(
    sections: [
      Section(
        title: "Durations",
        items: LockDuration.all.map {
          Item(
            id: "\($0.seconds)", title: $0.title, icon: ["name": $0.icon],
            actions: [Action(data: Request.Payload(seconds: $0.seconds))])
        })
    ], placeholder: "Lock keyboard for…")

  /// The list again with a line over the screen, as a row's lock ends.
  public static let unlocked = Answer(
    sections: durations.sections, placeholder: durations.placeholder, hud: "Keyboard unlocked")

  /// For a Ripcord that waits for the exit: it would show nothing, and couldn't stop a lock.
  public static let update = Answer(hud: "Update Ripcord to use Clean Keyboard.")

  /// What the list shows while the keys are off, counted in seconds as Raycast counts;
  /// 0 seconds: Forever.
  public static func countdown(_ seconds: Int) -> Answer {
    let time = seconds > 0 ? " for \(seconds) \(seconds == 1 ? "second" : "seconds")" : ""
    return Answer(
      sections: [], emptyTitle: "Cleaning keyboard\(time)…",
      empty: "Press ⌃U at any time to unlock the keyboard.")
  }

  /// The answer as Ripcord reads it: one line of JSON, without its newline.
  public var line: String {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
    return String(decoding: (try? encoder.encode(self)) ?? Data("{}".utf8), as: UTF8.self)
  }
}

/// What is off besides the keys, and what the tap does with each event.
public struct Lock: Equatable, Sendable {
  /// The function row's keys, media and brightness keys among them.
  public var functionKeys: Bool
  /// Clicks and drags; scrolling still works.
  public var mouseClicks: Bool

  public init(functionKeys: Bool = true, mouseClicks: Bool = false) {
    self.functionKeys = functionKeys
    self.mouseClicks = mouseClicks
  }

  public enum Verdict: Equatable, Sendable {
    case swallow, pass
    /// ⌃U: swallowed too, and the lock ends.
    case end
  }

  /// The events the tap asks for: key downs and ups and modifier changes; the media and
  /// brightness keys (NX_SYSDEFINED, 14) with the function row, and clicks and drags with the
  /// mouse.
  public var eventMask: CGEventMask {
    let keys: [CGEventType] = [.keyDown, .keyUp, .flagsChanged]
    let clicks: [CGEventType] = [
      .leftMouseDown, .leftMouseUp, .rightMouseDown, .rightMouseUp, .otherMouseDown,
      .otherMouseUp, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged,
    ]
    return (keys + (mouseClicks ? clicks : [])).reduce(functionKeys ? 1 << 14 : 0) {
      $0 | CGEventMask(1 << $1.rawValue)
    }
  }

  /// Every event the tap gets is swallowed, but the F-keys while the function row isn't locked.
  public func verdict(type: CGEventType, keycode: Int64, flags: CGEventFlags) -> Verdict {
    if !functionKeys, type == .keyDown || type == .keyUp, Self.functionKeycodes.contains(keycode) {
      return .pass
    }
    // Control alone: real events carry Caps Lock and other bits besides, so only these count.
    let held = flags.intersection([.maskControl, .maskAlternate, .maskCommand, .maskShift])
    if type == .keyDown, held == .maskControl, keycode == Int64(kVK_ANSI_U) { return .end }
    return .swallow
  }

  private static let functionKeycodes: Set<Int64> = Set(
    [
      kVK_F1, kVK_F2, kVK_F3, kVK_F4, kVK_F5, kVK_F6, kVK_F7, kVK_F8, kVK_F9, kVK_F10, kVK_F11,
      kVK_F12, kVK_F13, kVK_F14, kVK_F15, kVK_F16, kVK_F17, kVK_F18, kVK_F19, kVK_F20,
    ].map(Int64.init))
}

/// Why the keys stay on, in the words Ripcord's built-in Clean Keyboard used.
public enum Refusal {
  /// macOS refused the tap: Accessibility is off.
  public static let noAccess =
    "Clean Keyboard needs Accessibility: allow Ripcord under System Settings › Privacy & Security › Accessibility."
  /// A field or app holds secure input, so macOS would send keys past the tap.
  public static let secureInput =
    "Another app has secure input on, as a password field or a terminal's Secure Keyboard Entry does, so keys would get through. Close it, then try again."
}
