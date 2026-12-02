import CoreGraphics
import Foundation
import Testing

@testable import CleanKeyboardCore

// Only what's decided and written is tested: nothing here starts a tap.
@Suite struct CleanKeyboardTests {
  func plan(_ json: String) throws -> Plan {
    try JSONDecoder().decode(Request.self, from: Data(json.utf8)).plan
  }

  @Test func answersTheDurationsWhenAskedForItsList() throws {
    #expect(try plan(#"{"lines":true,"preferences":{"duration":"ask"}}"#) == .answer(.durations))
    #expect(try plan(#"{"lines":true}"#) == .answer(.durations))
    #expect(try plan("{}") == .answer(.durations))
    // What an older Ripcord's text field might hold.
    #expect(
      try plan(#"{"lines":true,"preferences":{"duration":"1 Hour"}}"#) == .answer(.durations))
  }

  // The two requests exactly as Ripcord writes them, with the keys this doesn't use.
  @Test func readsTheRequestsAsRipcordWritesThem() throws {
    #expect(
      try plan(
        #"{"apiVersion":1,"command":"lock","query":"","lines":true,"preferences":{"duration":"ask","lock-function-keys":"true","lock-mouse-clicks":"false"}}"#
      ) == .answer(.durations))
    #expect(
      try plan(
        #"{"apiVersion":1,"command":"lock","query":"","lines":true,"action":"lock","data":{"seconds":15},"preferences":{"duration":"ask","lock-function-keys":"true","lock-mouse-clicks":"false"}}"#
      ) == .lock(seconds: 15, Lock(functionKeys: true, mouseClicks: false), last: .unlocked))
  }

  @Test func locksForTheRowChosen() throws {
    #expect(
      try plan(#"{"action":"lock","data":{"seconds":15},"lines":true,"preferences":{}}"#)
        == .lock(seconds: 15, Lock(functionKeys: true, mouseClicks: false), last: .unlocked))
    // Forever, and the row wins over the Default Duration.
    #expect(
      try plan(
        #"{"action":"lock","data":{"seconds":0},"lines":true,"preferences":{"duration":"3600","lock-function-keys":"false","lock-mouse-clicks":"true"}}"#
      ) == .lock(seconds: 0, Lock(functionKeys: false, mouseClicks: true), last: .unlocked))
  }

  @Test func locksAtOnceForTheDefaultDuration() throws {
    #expect(
      try plan(#"{"lines":true,"preferences":{"duration":"86400"}}"#)
        == .lock(seconds: 86_400, Lock(), last: .durations))
    #expect(
      try plan(#"{"lines":true,"preferences":{"duration":"forever"}}"#)
        == .lock(seconds: 0, Lock(), last: .durations))
  }

  @Test func neverLocksForARipcordThatWaitsForTheExit() throws {
    #expect(
      try plan(#"{"action":"lock","data":{"seconds":15},"preferences":{}}"#) == .answer(.update))
    #expect(try plan(#"{"preferences":{"duration":"15"}}"#) == .answer(.durations))
    // Only `true` is lines.
    for lines in [#"false"#, #""true""#, "1", "null"] {
      #expect(
        try plan(#"{"lines":\#(lines),"preferences":{"duration":"15"}}"#) == .answer(.durations))
      #expect(
        try plan(#"{"action":"lock","data":{"seconds":15},"lines":\#(lines)}"#) == .answer(.update))
    }
  }

  @Test func refusesAnActionThatIsNotARows() throws {
    let refused = Plan.refuse("No such action.")
    #expect(try plan(#"{"action":"lock","data":{"seconds":7},"lines":true}"#) == refused)
    #expect(try plan(#"{"action":"lock","data":{"seconds":"15"},"lines":true}"#) == refused)
    #expect(try plan(#"{"action":"lock","lines":true}"#) == refused)
    #expect(try plan(#"{"action":"submit","data":{"seconds":15},"lines":true}"#) == refused)
    // Not the Default Duration instead.
    #expect(
      try plan(#"{"action":"lock","lines":true,"preferences":{"duration":"15"}}"#) == refused)
  }

  @Test func writesTheTimeLeftInSeconds() {
    #expect(
      Answer.countdown(14).line
        == #"{"empty":"Press ⌃U at any time to unlock the keyboard.","emptyTitle":"Cleaning keyboard for 14 seconds…","sections":[]}"#
    )
    #expect(Answer.countdown(3600).emptyTitle == "Cleaning keyboard for 3600 seconds…")
    #expect(Answer.countdown(1).emptyTitle == "Cleaning keyboard for 1 second…")
    #expect(Answer.countdown(0).emptyTitle == "Cleaning keyboard…")
  }

  @Test func writesTheDurationsAsOneLine() {
    func row(_ title: String, _ seconds: Int, _ icon: String) -> String {
      #"{"actions":[{"action":"lock","data":{"seconds":\#(seconds)},"icon":"lock","title":"Lock Keyboard","type":"run"}],"icon":{"name":"\#(icon)"},"id":"\#(seconds)","title":"\#(title)"}"#
    }
    let rows = [
      row("15 seconds", 15, "stopwatch"), row("30 seconds", 30, "stopwatch"),
      row("1 minute", 60, "clock"), row("2 minutes", 120, "clock"), row("5 minutes", 300, "clock"),
      row("1 hour", 3600, "hourglass"), row("24 hours", 86_400, "hourglass"),
      row("Forever", 0, "infinity"),
    ].joined(separator: ",")
    let list =
      #""placeholder":"Lock keyboard for…","sections":[{"items":[\#(rows)],"title":"Durations"}]"#
    #expect(Answer.durations.line == "{\(list)}")
    #expect(Answer.unlocked.line == #"{"hud":"Keyboard unlocked",\#(list)}"#)
    #expect(Answer.update.line == #"{"hud":"Update Ripcord to use Clean Keyboard."}"#)
  }

  @Test func everyRowAndDefaultIsATimeItLocksFor() throws {
    for duration in LockDuration.all {
      #expect(
        try plan(#"{"action":"lock","data":{"seconds":\#(duration.seconds)},"lines":true}"#)
          == .lock(seconds: duration.seconds, Lock(), last: .unlocked))
    }
    #expect(Set(LockDuration.defaults.values) == Set(LockDuration.all.map(\.seconds)))
  }

  @Test func swallowsEveryKeyAndEndsOnItsKeys() {
    let lock = Lock()
    #expect(lock.verdict(type: .keyDown, keycode: 0, flags: []) == .swallow)
    #expect(lock.verdict(type: .keyUp, keycode: 0, flags: .maskCommand) == .swallow)
    #expect(lock.verdict(type: .flagsChanged, keycode: 59, flags: .maskControl) == .swallow)
    // F1, and a click.
    #expect(lock.verdict(type: .keyDown, keycode: 122, flags: []) == .swallow)
    #expect(lock.verdict(type: .leftMouseDown, keycode: 0, flags: []) == .swallow)
    // ⌃U, with Caps Lock and the bits a real event carries too.
    #expect(lock.verdict(type: .keyDown, keycode: 32, flags: .maskControl) == .end)
    #expect(
      lock.verdict(
        type: .keyDown, keycode: 32,
        flags: [.maskControl, .maskAlphaShift, .maskNonCoalesced, CGEventFlags(rawValue: 0x1)])
        == .end)
    // Not its key up, U alone, another key, nor with another modifier held.
    #expect(lock.verdict(type: .keyUp, keycode: 32, flags: .maskControl) == .swallow)
    #expect(lock.verdict(type: .keyDown, keycode: 32, flags: []) == .swallow)
    #expect(lock.verdict(type: .keyDown, keycode: 0, flags: .maskControl) == .swallow)
    for other: CGEventFlags in [.maskAlternate, .maskCommand, .maskShift] {
      #expect(
        lock.verdict(type: .keyDown, keycode: 32, flags: [.maskControl, other]) == .swallow)
    }
    // With clicks locked and the function row not, ⌃U still ends it.
    #expect(
      Lock(functionKeys: false, mouseClicks: true)
        .verdict(type: .keyDown, keycode: 32, flags: .maskControl) == .end)
  }

  @Test func letsTheFunctionRowThroughWhenItIsNotLocked() {
    let lock = Lock(functionKeys: false)
    #expect(lock.verdict(type: .keyDown, keycode: 122, flags: []) == .pass)
    #expect(lock.verdict(type: .keyUp, keycode: 90, flags: []) == .pass)
    #expect(lock.verdict(type: .keyDown, keycode: 0, flags: []) == .swallow)
  }

  @Test func asksOnlyForTheEventsItLocks() {
    let keys: CGEventMask = 1 << 10 | 1 << 11 | 1 << 12
    let clicks: CGEventMask =
      1 << 1 | 1 << 2 | 1 << 3 | 1 << 4 | 1 << 6 | 1 << 7 | 1 << 25
      | 1 << 26 | 1 << 27
    #expect(Lock(functionKeys: false).eventMask == keys)
    #expect(Lock().eventMask == keys | 1 << 14)
    #expect(Lock(functionKeys: false, mouseClicks: true).eventMask == keys | clicks)
    // Scrolling (22) and moving (5) are never asked for.
    #expect(Lock(mouseClicks: true).eventMask & (1 << 22 | 1 << 5) == 0)
  }
}
