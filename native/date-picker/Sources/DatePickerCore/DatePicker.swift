import Foundation

/// What Ripcord writes on stdin: the options, and the days picked on its calendar.
public struct Request: Decodable, Sendable {
  public var preferences: [String: String] = [:]
  public var dates: Dates?

  /// Days as `yyyy-MM-dd`: those picked one by one, or a range's first and last.
  public struct Dates: Decodable, Equatable, Sendable {
    public var days: [String]?
    public var from: String?
    public var to: String?
  }

  enum CodingKeys: String, CodingKey { case preferences, dates }

  public init(from decoder: Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    preferences = try container.decodeIfPresent([String: String].self, forKey: .preferences) ?? [:]
    dates = try? container.decodeIfPresent(Dates.self, forKey: .dates)
  }
}

/// How the days are written, from the extension's options.
public struct Format: Equatable, Sendable {
  public static let defaultPattern = "yyyy/MM/dd(E)"

  /// A DateFormatter pattern, as `yyyy/MM/dd(E)`.
  public var pattern = defaultPattern
  /// Between days picked one by one.
  public var separator = ", "
  /// Between a range's first and last day.
  public var rangeSeparator = "〜"
  public var spacesAroundRange = false
  /// Return copies, and ⌘↵ pastes.
  public var copyFirst = false

  public init() {}

  /// An option left empty writes its default, so nothing is pasted run together.
  public init(preferences: [String: String]) {
    let chosen = preferences["format"] ?? ""
    let pattern = chosen == "custom" ? preferences["custom-format"] ?? "" : chosen
    if !pattern.trimmingCharacters(in: .whitespaces).isEmpty { self.pattern = pattern }
    if let separator = preferences["separator"], !separator.isEmpty { self.separator = separator }
    if let mark = preferences["range-separator"], !mark.isEmpty { rangeSeparator = mark }
    spacesAroundRange = preferences["spaces-around-range"] == "true"
    copyFirst = preferences["primary-action"] == "copy"
  }

  /// The days as they're pasted: earliest first, or a range's first and last day. Nil when a day
  /// isn't a `yyyy-MM-dd` date, or none is picked.
  public func text(for dates: Request.Dates, locale: Locale = .current) -> String? {
    // The days are calendar days, not moments: read and written in one zone, whatever the Mac's.
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC") ?? calendar.timeZone
    let reader = DateFormatter()
    reader.calendar = calendar
    reader.timeZone = calendar.timeZone
    reader.locale = Locale(identifier: "en_US_POSIX")
    reader.dateFormat = "yyyy-MM-dd"
    reader.isLenient = false
    let writer = DateFormatter()
    writer.calendar = calendar
    writer.timeZone = calendar.timeZone
    writer.locale = locale
    writer.dateFormat = pattern
    func written(_ days: [String]) -> [String]? {
      let read = days.compactMap(reader.date(from:))
      return read.count == days.count ? read.sorted().map(writer.string(from:)) : nil
    }
    if let from = dates.from, let to = dates.to {
      guard let ends = written([from, to]) else { return nil }
      return ends.joined(separator: spacesAroundRange ? " \(rangeSeparator) " : rangeSeparator)
    }
    guard let days = dates.days, !days.isEmpty, let texts = written(days) else { return nil }
    return texts.joined(separator: separator)
  }
}

/// The answer: one row, whose title Ripcord shows in the bar and whose actions Return and ⌘↵ run.
public struct Answer: Encodable, Equatable, Sendable {
  public var sections: [Section]

  public struct Section: Encodable, Equatable, Sendable {
    public var title = ""
    public var items: [Item]
  }

  public struct Item: Encodable, Equatable, Sendable {
    public var id = "dates"
    public var title: String
    public var actions: [Action]
  }

  public struct Action: Encodable, Equatable, Sendable {
    public var title: String
    public var type: String
    public var text: String
  }

  public init(_ text: String, copyFirst: Bool) {
    let paste = Action(title: "Paste to App", type: "paste", text: text)
    let copy = Action(title: "Copy to Clipboard", type: "copy", text: text)
    sections = [
      Section(items: [Item(title: text, actions: copyFirst ? [copy, paste] : [paste, copy])])
    ]
  }

  /// The answer as Ripcord reads it: one line of JSON.
  public var line: String {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
    return String(decoding: (try? encoder.encode(self)) ?? Data("{}".utf8), as: UTF8.self)
  }
}
