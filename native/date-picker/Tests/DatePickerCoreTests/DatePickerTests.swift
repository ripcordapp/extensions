import Foundation
import Testing

@testable import DatePickerCore

@Suite struct DatePickerTests {
  private let japan = Locale(identifier: "ja_JP")

  private func request(_ json: String) throws -> Request {
    try JSONDecoder().decode(Request.self, from: Data(json.utf8))
  }

  @Test func writesADayInTheDefaultFormat() throws {
    let dates = try #require(try request(#"{"dates":{"days":["2026-12-03"]}}"#).dates)
    #expect(Format().text(for: dates, locale: japan) == "2026/12/03(木)")
  }

  @Test func joinsDaysEarliestFirst() throws {
    let dates = try #require(
      try request(#"{"dates":{"days":["2026-12-05","2026-12-03"]}}"#).dates)
    #expect(Format().text(for: dates, locale: japan) == "2026/12/03(木), 2026/12/05(土)")
  }

  @Test func writesARangeWithItsSeparator() throws {
    let asked = try request(
      #"{"dates":{"from":"2026-12-03","to":"2026-12-10"},"preferences":{"format":"yyyy-MM-dd","spaces-around-range":"true","range-separator":"-"}}"#
    )
    let format = Format(preferences: asked.preferences)
    #expect(format.text(for: try #require(asked.dates)) == "2026-12-03 - 2026-12-10")
  }

  @Test func aCustomPatternIsUsedOnlyWhenChosen() {
    #expect(Format(preferences: ["format": "custom", "custom-format": "d/M"]).pattern == "d/M")
    #expect(Format(preferences: ["format": "yyyy/MM/dd", "custom-format": "d/M"]).pattern
      == "yyyy/MM/dd")
    // Custom chosen and left empty, or nothing set: the default, never an empty paste.
    #expect(Format(preferences: ["format": "custom"]).pattern == Format.defaultPattern)
    #expect(Format(preferences: [:]) == Format())
    #expect(Format(preferences: ["separator": "", "range-separator": ""]) == Format())
  }

  @Test func refusesWhatIsNotADay() throws {
    let wrong = try #require(try request(#"{"dates":{"days":["2026-13-40"]}}"#).dates)
    #expect(Format().text(for: wrong) == nil)
    let none = try #require(try request(#"{"dates":{"days":[]}}"#).dates)
    #expect(Format().text(for: none) == nil)
    #expect(try request(#"{"dates":"tomorrow"}"#).dates == nil)
    #expect(try request("{}").dates == nil)
  }

  @Test func returnCopiesWhenCopyIsFirst() {
    #expect(Answer("x", copyFirst: false).sections[0].items[0].actions.map(\.type)
      == ["paste", "copy"])
    #expect(Answer("x", copyFirst: true).sections[0].items[0].actions.map(\.type)
      == ["copy", "paste"])
    #expect(
      Answer("2026/12/03", copyFirst: false).line
        == #"{"sections":[{"items":[{"actions":[{"text":"2026/12/03","title":"Paste to App","type":"paste"},{"text":"2026/12/03","title":"Copy to Clipboard","type":"copy"}],"id":"dates","title":"2026/12/03"}],"title":""}]}"#
    )
  }
}
