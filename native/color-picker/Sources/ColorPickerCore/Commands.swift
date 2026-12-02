import Foundation

/// What Ripcord writes on stdin: the command, what's typed, the options, and a row's action.
public struct Request: Decodable, Sendable {
  public var command: String = ""
  public var query: String = ""
  public var preferences: [String: String] = [:]
  public var action: String?
  public var data: [String: String]?

  enum CodingKeys: String, CodingKey { case command, query, preferences, action, data }

  public init(from decoder: Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    command = try container.decodeIfPresent(String.self, forKey: .command) ?? ""
    query = try container.decodeIfPresent(String.self, forKey: .query) ?? ""
    preferences = try container.decodeIfPresent([String: String].self, forKey: .preferences) ?? [:]
    action = try container.decodeIfPresent(String.self, forKey: .action)
    data = try? container.decodeIfPresent([String: String].self, forKey: .data)
  }

  public init(command: String, query: String = "", preferences: [String: String] = [:]) {
    self.command = command
    self.query = query
    self.preferences = preferences
  }

  /// The format colors are copied and listed in, HEX when the option is unset or unknown.
  public var format: ColorFormat { preferences["format"].flatMap(ColorFormat.init) ?? .hex }
  public var showsName: Bool { preferences["show-name"] == "true" }
}

/// What a command answers, as Ripcord reads it; nil keys are left out.
public struct Answer: Encodable, Equatable, Sendable {
  public var sections: [Section]?
  public var placeholder: String?
  public var empty: String?
  public var noMatch: String?
  public var hud: String?
  public var color: String?
  public var copy: String?
  public var confirm: Confirm?

  public init(
    sections: [Section]? = nil, placeholder: String? = nil, empty: String? = nil,
    noMatch: String? = nil, hud: String? = nil, color: String? = nil, copy: String? = nil,
    confirm: Confirm? = nil
  ) {
    self.sections = sections
    self.placeholder = placeholder
    self.empty = empty
    self.noMatch = noMatch
    self.hud = hud
    self.color = color
    self.copy = copy
    self.confirm = confirm
  }

  public struct Section: Encodable, Equatable, Sendable {
    public var title: String
    public var items: [Item]
  }

  public struct Item: Encodable, Equatable, Sendable {
    public var id: String
    public var title: String
    public var subtitle: String
    public var icon: [String: String]
    public var actions: [Action]
  }

  public struct Action: Encodable, Equatable, Sendable {
    public var title: String
    public var type: String
    public var text: String?
    public var icon: String?
    public var shortcut: String?
    public var section: Bool?
    public var style: String?
    public var action: String?
    public var data: [String: String]?
    public var actions: [Action]?

    public init(
      _ title: String, _ type: String, text: String? = nil, icon: String? = nil,
      shortcut: String? = nil, section: Bool? = nil, style: String? = nil, action: String? = nil,
      data: [String: String]? = nil, actions: [Action]? = nil
    ) {
      self.title = title
      self.type = type
      self.text = text
      self.icon = icon
      self.shortcut = shortcut
      self.section = section
      self.style = style
      self.action = action
      self.data = data
      self.actions = actions
    }
  }

  public struct Confirm: Encodable, Equatable, Sendable {
    public var title: String
    public var message: String
    public var action: Action
  }
}

/// The extension's commands, apart from showing the loupe: each reads the history file and
/// answers rows, as the Color Picker built into Ripcord listed them.
public struct Commands {
  /// Where the picked colors and the last converted format are kept.
  public let folder: URL
  /// Where they were kept before 0.1.1. A file that's there and not in `folder` yet is read
  /// from there and never written: the first change writes it whole into `folder`.
  public let oldFolder: URL?

  public init(folder: URL, oldFolder: URL? = nil) {
    self.folder = folder
    self.oldFolder = oldFolder
  }

  /// As Ripcord runs it: the folder `RIPCORD_DATA` names (Ripcord 0.9.0), or the one that names
  /// when an older Ripcord sets none, with the built-in Color Picker's folder as the old one, so
  /// its colors carry over. `COLOR_PICKER_FOLDER` is for trying it out: that folder and no other.
  public init(environment: [String: String], home: URL) {
    if let folder = environment["COLOR_PICKER_FOLDER"] {
      self.init(folder: URL(fileURLWithPath: folder))
      return
    }
    let data = environment["RIPCORD_DATA"].flatMap { $0.isEmpty ? nil : URL(fileURLWithPath: $0) }
    self.init(
      folder: data ?? home.appending(path: ".config/ripcord/data/color-picker"),
      oldFolder: home.appending(path: "Library/Application Support/Ripcord"))
  }

  var historyFile: URL { folder.appending(path: "colors.json") }
  var lastFormatFile: URL { folder.appending(path: "color-picker-format") }

  /// Where to read `file` from: the old folder's, while only that one is there.
  func source(of file: URL) -> URL {
    guard let old = oldFolder?.appending(path: file.lastPathComponent),
      !FileManager.default.fileExists(atPath: file.path),
      FileManager.default.fileExists(atPath: old.path)
    else { return file }
    return old
  }

  var history: ColorHistory {
    ColorHistory(fileURL: historyFile, readingFrom: source(of: historyFile))
  }

  var lastFormat: ColorFormat? {
    (try? String(contentsOf: source(of: lastFormatFile), encoding: .utf8)).flatMap {
      ColorFormat(rawValue: $0.trimmingCharacters(in: .whitespacesAndNewlines))
    }
  }

  /// The answer to a request for a list or a row's action; nil for Pick Color, which needs the
  /// screen.
  public func answer(_ request: Request) throws -> Answer? {
    switch (request.command, request.action) {
    case ("history", nil): return colors(request, favoritesOnly: false)
    case ("favorites", nil): return colors(request, favoritesOnly: true)
    case ("names", nil): return names(request.query)
    case ("convert", nil): return convert(request.query)
    case ("convert", "copy"?):
      // The format copied comes first next time, as Raycast keeps it.
      guard let text = request.data?["text"] else { return Answer() }
      if let format = request.data?["format"] {
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try? format.write(to: lastFormatFile, atomically: true, encoding: .utf8)
      }
      return Answer(copy: text)
    case (_, "favorite"?):
      guard let hex = request.data?["hex"] else { return Answer() }
      var history = history
      let wasFavorite = history.colors.first { $0.hex == hex }?.isFavorite == true
      try history.toggleFavorite(hex: hex)
      return Answer(hud: wasFavorite ? "Removed from favorites" : "Added to favorites")
    case (_, "delete"?):
      guard let hex = request.data?["hex"] else { return Answer() }
      var history = history
      try history.delete(hex: hex)
      return Answer()
    case (_, "delete-all"?):
      return Answer(
        confirm: Answer.Confirm(
          title: "Delete All Colors?",
          message: "Every picked color but the favorites is deleted. This can't be undone.",
          action: Answer.Action("Delete All", "run", style: "destructive", action: "delete-all-yes")
        ))
    case (_, "delete-all-yes"?):
      var history = history
      try history.deleteAll()
      return Answer()
    default: return nil
    }
  }

  /// Keeps a picked color and answers what Pick Color copies and says.
  public func picked(_ color: PickedColor, _ request: Request) throws -> Answer {
    var history = history
    try history.add(color)
    let text = request.format.string(for: color)
    // As Raycast's says it, the nearest named color after it when asked.
    let name = request.showsName ? ColorNames.nearest(to: color, count: 1).first?.name : nil
    return Answer(
      hud: "Copied color \(text)\(name.map { " (\($0))" } ?? "") to clipboard", color: color.hex,
      copy: text)
  }

  /// Picked colors, newest first: a query matches any of their formats.
  func colors(_ request: Request, favoritesOnly: Bool) -> Answer {
    let history = history
    let format = request.format
    let trimmed = request.query.trimmingCharacters(in: .whitespaces)
    // Six-digit hex (#FFFFFF, though HEX writes #FFF), RGB and HSL only: the code formats'
    // labels ("red:", "Color") would match every color.
    let searched: [ColorFormat] = [.rgb, .hsl]
    let shown = history.colors.filter { color in
      (!favoritesOnly || color.isFavorite == true)
        && (trimmed.isEmpty || color.hex.localizedStandardContains(trimmed)
          || searched.contains { $0.string(for: color).localizedStandardContains(trimmed) })
    }
    func item(_ color: PickedColor) -> Answer.Item {
      // Raycast's Organize Colors: the default format copied on Return, pasted on ⌘↵, and the
      // others under Copy as…; its Edit Title and groups are left out.
      let text = format.string(for: color)
      let isFavorite = color.isFavorite == true
      let hex = ["hex": color.hex]
      let actions =
        [
          Answer.Action("Copy to Clipboard", "copy", text: text),
          Answer.Action("Paste", "paste", text: text),
          Answer.Action(
            "Copy as…", "menu", icon: "doc.on.doc", shortcut: "cmd+shift+c",
            actions: ColorFormat.allCases.map {
              Answer.Action($0.title, "copy", text: $0.string(for: color))
            }),
          // ⇧⌘F, as Raycast's Organize Colors has it.
          Answer.Action(
            isFavorite ? "Remove from Favorites" : "Add to Favorites", "run", icon: "star",
            shortcut: "cmd+shift+f", section: true, action: "favorite", data: hex),
          Answer.Action(
            "Delete Color", "run", shortcut: "ctrl+x", section: true, style: "destructive",
            action: "delete", data: hex),
        ]
        // Not in Favorite Colors, whose colors it keeps: it would delete only what's not shown.
        + (favoritesOnly
          ? []
          : [
            Answer.Action(
              "Delete All Colors", "run", shortcut: "ctrl+shift+x", style: "destructive",
              action: "delete-all")
          ])
      return Answer.Item(
        id: color.hex, title: text,
        subtitle: format == .hex ? ColorFormat.rgb.string(for: color) : color.hex,
        icon: ["color": color.hex], actions: actions)
    }
    // Favorites first, as Raycast's Organize Colors lists them; Favorite Colors only them.
    let favorites = shown.filter { $0.isFavorite == true }.map(item)
    let rest = shown.filter { $0.isFavorite != true }.map(item)
    let sections = [
      Answer.Section(title: favoritesOnly || rest.isEmpty ? "" : "Favorites", items: favorites),
      Answer.Section(title: favorites.isEmpty ? "" : "History", items: rest),
    ].filter { !$0.items.isEmpty }
    return Answer(
      sections: sections,
      placeholder: favoritesOnly ? "Search favorite colors" : "Search Colors…",
      empty: favoritesOnly
        ? "Add colors to your favorites from Color History, with ⇧⌘F."
        : "Colors you pick with Pick Color show up here.",
      noMatch: favoritesOnly
        ? "No favorite color matches “{query}”." : "No color matches “{query}”."
    )
  }

  /// Color Names: the names nearest a color typed as hex (#00ff00), or the names containing
  /// what's typed, all of them alphabetically when nothing is. Return copies the name and ⌘↵
  /// the hex, as Raycast's Color Names does.
  func names(_ query: String) -> Answer {
    let trimmed = query.trimmingCharacters(in: .whitespaces)
    let named = ColorNames.css
      .filter { trimmed.isEmpty || $0.name.localizedStandardContains(trimmed) }
      .map { ($0.name, PickedColor(rgb: $0.rgb).hex) }
    // Hex with its #, or hex no name contains: "dee" is deeppink before it's #DDEEEE.
    let color = trimmed.hasPrefix("#") || named.isEmpty ? PickedColor(hex: trimmed) : nil
    let names: [(name: String, hex: String)] = color.map { ColorNames.nearest(to: $0) } ?? named
    let items = names.map { entry in
      Answer.Item(
        id: "\(entry.hex):\(entry.name)", title: entry.name, subtitle: entry.hex,
        icon: ["color": entry.hex],
        actions: [
          Answer.Action("Copy Name", "copy", text: entry.name),
          Answer.Action("Copy Hex", "copy", text: entry.hex),
        ])
    }
    return Answer(
      sections: items.isEmpty ? [] : [Answer.Section(title: "", items: items)],
      placeholder: "Search HEX (#00ff00)",
      noMatch: "No color name matches “{query}”. Type a hex, as #00ff00, for the names nearest it."
    )
  }

  /// Convert Color: the color typed in every format, the one copied last first, as Raycast's
  /// Convert Color lists them; nothing until what's typed is a color.
  func convert(_ query: String) -> Answer {
    let last = lastFormat
    let items = PickedColor(css: query).map { color in
      ([last].compactMap { $0 } + ColorFormat.allCases.filter { $0 != last }).map { format in
        let converted = format.string(for: color)
        return Answer.Item(
          id: format.rawValue, title: format.title, subtitle: converted,
          icon: ["color": color.hex],
          actions: [
            Answer.Action(
              "Copy Converted Color", "run", icon: "doc.on.doc", action: "copy",
              data: ["format": format.rawValue, "text": converted])
          ])
      }
    }
    return Answer(
      sections: items.map { [Answer.Section(title: "", items: $0)] } ?? [],
      placeholder: "Type or paste a color...",
      empty:
        "Type or paste a CSS color, such as #FF6363, rgb(255 99 99), or color(display-p3 1 0 0).",
      noMatch: "“{query}” isn't a color Ripcord can read.")
  }
}
