import Foundation
import Testing

@testable import ColorPickerCore

@Suite struct ColorPickerTests {
  let orange = PickedColor(red: 1, green: 0.5, blue: 0)

  @Test func copiesInEachFormat() {
    #expect(ColorFormat.hex.string(for: orange) == "#FF8000")
    #expect(ColorFormat.rgb.string(for: orange) == "rgb(255, 127.5, 0)")
    #expect(ColorFormat.hsl.string(for: orange) == "hsl(30, 100%, 50%)")
    #expect(ColorFormat.swiftUI.string(for: orange) == "Color(red: 1, green: 0.5, blue: 0)")
    #expect(
      ColorFormat.nsColor.string(for: orange)
        == "NSColor(srgbRed: 1, green: 0.5, blue: 0, alpha: 1)")
  }

  @Test func readsGraysAndOtherHuesInHSL() {
    #expect(
      ColorFormat.hsl.string(for: PickedColor(red: 0.5, green: 0.5, blue: 0.5)) == "hsl(0, 0%, 50%)"
    )
    #expect(
      ColorFormat.hsl.string(for: PickedColor(red: 0, green: 0, blue: 1)) == "hsl(240, 100%, 50%)")
    #expect(
      ColorFormat.hsl.string(for: PickedColor(red: 1, green: 0, blue: 0.5)) == "hsl(330, 100%, 50%)"
    )
  }

  @Test func keepsTheNewestFirstOnceEach() throws {
    let file = FileManager.default.temporaryDirectory.appending(path: "\(UUID()).json")
    defer { try? FileManager.default.removeItem(at: file) }
    var history = ColorHistory(fileURL: file)
    try history.add(orange)
    try history.add(PickedColor(red: 0, green: 0, blue: 0))
    try history.add(orange)
    #expect(history.colors.map(\.hex) == ["#FF8000", "#000000"])
    // Kept across launches.
    #expect(ColorHistory(fileURL: file).colors.map(\.hex) == ["#FF8000", "#000000"])
    try history.delete(hex: "#FF8000")
    #expect(ColorHistory(fileURL: file).colors.map(\.hex) == ["#000000"])
  }

  @Test func movesAnUnreadableHistoryAsideRatherThanOverwritingIt() throws {
    let folder = FileManager.default.temporaryDirectory.appending(path: "\(UUID())")
    defer { try? FileManager.default.removeItem(at: folder) }
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let file = folder.appending(path: "colors.json")
    try Data("not json".utf8).write(to: file)
    var history = ColorHistory(fileURL: file)
    try history.add(orange)
    let names = try FileManager.default.contentsOfDirectory(atPath: folder.path)
    #expect(names.contains { $0.hasPrefix("colors-unreadable-") })
  }

  /// Delete All Colors keeps the favorites, as Delete All Entries keeps pinned clips.
  @Test func deletesAllButFavorites() throws {
    let file = FileManager.default.temporaryDirectory.appending(path: "\(UUID()).json")
    defer { try? FileManager.default.removeItem(at: file) }
    var history = ColorHistory(fileURL: file)
    try history.add(orange)
    try history.add(PickedColor(red: 0, green: 0, blue: 1))
    try history.toggleFavorite(hex: orange.hex)
    try history.deleteAll()
    #expect(history.colors.map(\.hex) == [orange.hex])
    #expect(ColorHistory(fileURL: file).colors.map(\.hex) == [orange.hex])
  }

  /// Raycast's formats as colorjs.io 0.7.1, which it calls, writes them: five significant
  /// digits, #RGB when it can, and "none" for a grey's hue.
  @Test func writesRaycastsFormats() {
    let coral = PickedColor(red: 1, green: 99.0 / 255, blue: 99.0 / 255)
    let red = PickedColor(red: 1, green: 0, blue: 0)
    let white = PickedColor(red: 1, green: 1, blue: 1)
    let expected: [(ColorFormat, PickedColor, String)] = [
      (.hex, coral, "#FF6363"), (.hex, red, "#F00"), (.hexLowerCase, coral, "#ff6363"),
      (.hexNoPrefix, coral, "ff6363"), (.rgb, coral, "rgb(255, 99, 99)"),
      (.rgbPercentage, coral, "rgb(100% 38.824% 38.824%)"), (.rgba, coral, "rgba(255, 99, 99)"),
      (.rgbaPercentage, coral, "rgba(100%, 38.824%, 38.824%, 1)"),
      (.hsla, coral, "hsla(0, 100%, 69.412%, 1)"), (.hsla, white, "hsla(none, 0%, 100%, 1)"),
      (.hsva, coral, "color(hsv 0 61.176 100)"),
      // CSS's red is oklch(62.8% 0.2577 29.23) and display-p3 0.9175 0.2003 0.1386.
      (.oklch, red, "oklch(62.796% 0.25768 29.234)"), (.oklch, white, "oklch(100% 0 none)"),
      (.p3, red, "color(display-p3 0.91749 0.20029 0.13856)"), (.lch, white, "lch(100.00% 0 none)"),
    ]
    for (format, color, text) in expected {
      #expect(format.string(for: color) == text, "\(format.title) \(color.hex)")
    }
    // CSS's example is lch(54.29 106.84 40.85); Raycast writes chroma and hue unrounded.
    #expect(ColorFormat.lch.string(for: red).hasPrefix("lch(54.29% 106.83"))
    let lch = red.lch
    #expect(abs(lch.chroma - 106.84) < 0.01 && abs((lch.hue ?? 0) - 40.85) < 0.01)
  }

  /// What Convert Color writes, it reads back as the same color, but HSVA and LCH, which no
  /// CSS reader in Ripcord takes.
  @Test func readsBackWhatItWrites() {
    for color in [
      PickedColor(rgb: 0xFF6347), PickedColor(rgb: 0xFF0000), PickedColor(rgb: 0xFFFFFF),
    ] {
      for format in ColorFormat.allCases where ![.hsva, .lch, .swiftUI, .nsColor].contains(format) {
        let text = format.string(for: color)
        #expect(PickedColor(css: text)?.hex == color.hex, "\(format.title) \(text)")
      }
    }
  }

  private func folder() throws -> URL {
    let folder = FileManager.default.temporaryDirectory.appending(path: "\(UUID())")
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    return folder
  }

  @Test func aPickIsKeptCopiedInTheChosenFormatAndNamedWhenAsked() throws {
    let folder = try folder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let commands = Commands(folder: folder)
    let plain = try commands.picked(orange, Request(command: "pick"))
    #expect(plain.copy == "#FF8000" && plain.color == "#FF8000")
    #expect(plain.hud == "Copied color #FF8000 to clipboard")
    let named = try commands.picked(
      PickedColor(rgb: 0xFF6347),
      Request(command: "pick", preferences: ["format": "rgb", "show-name": "true"]))
    #expect(named.copy == "rgb(255, 99, 71)")
    #expect(named.hud == "Copied color rgb(255, 99, 71) (tomato) to clipboard")
    #expect(
      ColorHistory(fileURL: folder.appending(path: "colors.json")).colors.map(\.hex) == [
        "#FF6347", "#FF8000",
      ])
  }

  @Test func keepsItsFilesInRipcordsDataFolder() {
    let home = URL(fileURLWithPath: "/Users/someone")
    let old = home.appending(path: "Library/Application Support/Ripcord")
    let named = Commands(environment: ["RIPCORD_DATA": "/data/color-picker"], home: home)
    #expect(named.folder.path == "/data/color-picker" && named.oldFolder == old)
    // An older Ripcord names none.
    for environment in [[:], ["RIPCORD_DATA": ""]] {
      let commands = Commands(environment: environment, home: home)
      #expect(commands.folder.path == "/Users/someone/.config/ripcord/data/color-picker")
      #expect(commands.oldFolder == old)
    }
    let tried = Commands(
      environment: ["COLOR_PICKER_FOLDER": "/tmp/colors", "RIPCORD_DATA": "/data"], home: home)
    #expect(tried.folder.path == "/tmp/colors" && tried.oldFolder == nil)
  }

  /// Each file by itself: read from the old folder until the new one has it, the old never written.
  @Test func readsWhatTheOldFolderHoldsAndWritesToTheNew() throws {
    let old = try folder()
    defer { try? FileManager.default.removeItem(at: old) }
    // Not made yet, as under a Ripcord that doesn't make it.
    let new = FileManager.default.temporaryDirectory.appending(path: "\(UUID())/color-picker")
    defer { try? FileManager.default.removeItem(at: new.deletingLastPathComponent()) }
    var before = ColorHistory(fileURL: old.appending(path: "colors.json"))
    try before.add(orange)
    try "oklch".write(
      to: old.appending(path: "color-picker-format"), atomically: true, encoding: .utf8)
    let oldColors = try Data(contentsOf: old.appending(path: "colors.json"))

    let commands = Commands(folder: new, oldFolder: old)
    func rows(_ command: String, _ query: String = "") throws -> [Answer.Item] {
      try #require(try commands.answer(Request(command: command, query: query))?.sections)
        .flatMap(\.items)
    }
    #expect(try rows("history").map(\.id) == ["#FF8000"])
    #expect(try rows("convert", "tomato").first?.title == "OKLCH")
    #expect(!FileManager.default.fileExists(atPath: new.path))

    // The first pick writes them all to the new folder; the format is still read from the old.
    _ = try commands.picked(PickedColor(rgb: 0xFF6347), Request(command: "pick"))
    #expect(
      ColorHistory(fileURL: new.appending(path: "colors.json")).colors.map(\.hex) == [
        "#FF6347", "#FF8000",
      ])
    #expect(try Data(contentsOf: old.appending(path: "colors.json")) == oldColors)
    #expect(try rows("convert", "tomato").first?.title == "OKLCH")

    // From then on the new folder's file is the one read, even emptied.
    var delete = Request(command: "history")
    delete.action = "delete"
    for hex in ["#FF6347", "#FF8000"] {
      delete.data = ["hex": hex]
      _ = try commands.answer(delete)
    }
    #expect(try rows("history").isEmpty)

    var copy = Request(command: "convert")
    copy.action = "copy"
    copy.data = try #require(
      try rows("convert", "tomato").first { $0.title == "RGB" }?.actions.first?.data)
    _ = try commands.answer(copy)
    #expect(try rows("convert", "tomato").first?.title == "RGB")
    #expect(
      try String(contentsOf: old.appending(path: "color-picker-format"), encoding: .utf8)
        == "oklch")
  }

  @Test func leavesAnUnreadableOldHistoryWhereItIs() throws {
    let old = try folder()
    defer { try? FileManager.default.removeItem(at: old) }
    let new = try folder()
    defer { try? FileManager.default.removeItem(at: new) }
    try Data("not json".utf8).write(to: old.appending(path: "colors.json"))
    _ = try Commands(folder: new, oldFolder: old).picked(orange, Request(command: "pick"))
    #expect(try FileManager.default.contentsOfDirectory(atPath: old.path) == ["colors.json"])
    #expect(try FileManager.default.contentsOfDirectory(atPath: new.path) == ["colors.json"])
  }

  @Test func listsInTheDefaultFormatAndCopiesTheRest() throws {
    let folder = try folder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let commands = Commands(folder: folder)
    _ = try commands.picked(orange, Request(command: "pick"))
    func rows(_ command: String, _ query: String = "", format: String = "rgb") throws
      -> [Answer.Item]
    {
      let request = Request(command: command, query: query, preferences: ["format": format])
      return try #require(try commands.answer(request)?.sections).flatMap(\.items)
    }
    let row = try #require(try rows("history").first)
    #expect(row.title == "rgb(255, 127.5, 0)" && row.icon == ["color": "#FF8000"])
    // Raycast's Organize Colors: copy and paste the default format, Copy as… every format.
    #expect(
      row.actions.map(\.title) == [
        "Copy to Clipboard", "Paste", "Copy as…", "Add to Favorites", "Delete Color",
        "Delete All Colors",
      ])
    #expect(row.actions.map(\.type) == ["copy", "paste", "menu", "run", "run", "run"])
    #expect(
      row.actions[2].actions?.map(\.text) == ColorFormat.allCases.map { $0.string(for: orange) })
    // Any format matches the search; the code formats' labels don't match every color.
    #expect(try !rows("history", "ff80").isEmpty)
    #expect(try !rows("history", "255, 127", format: "hex").isEmpty)
    #expect(try rows("history", "red").isEmpty)
    // A favorite is listed first under its own title, and alone in Favorite Colors.
    _ = try commands.picked(PickedColor(rgb: 0x112233), Request(command: "pick"))
    #expect(try rows("favorites").isEmpty)
    var favorite = Request(command: "history")
    favorite.action = "favorite"
    favorite.data = ["hex": "#FF8000"]
    #expect(try commands.answer(favorite)?.hud == "Added to favorites")
    let sections = try #require(try commands.answer(Request(command: "history"))?.sections)
    #expect(sections.map(\.title) == ["Favorites", "History"])
    let only = try #require(try rows("favorites").first)
    #expect(only.id == "#FF8000")
    #expect(only.actions.map(\.title).contains("Remove from Favorites"))
    // Favorite Colors lists only what Delete All Colors keeps, so it isn't offered there.
    #expect(!only.actions.contains { $0.title == "Delete All Colors" })
    // Delete All Colors asks first, then keeps the favorites.
    var deleteAll = Request(command: "history")
    deleteAll.action = "delete-all"
    #expect(try commands.answer(deleteAll)?.confirm?.action.action == "delete-all-yes")
    #expect(try rows("history").count == 2)
    deleteAll.action = "delete-all-yes"
    _ = try commands.answer(deleteAll)
    #expect(try rows("history").map(\.id) == ["#FF8000"])
  }

  @Test func namesAndConvertsWhatsTyped() throws {
    let folder = try folder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let commands = Commands(folder: folder)
    func rows(_ command: String, _ query: String) throws -> [Answer.Item] {
      try #require(try commands.answer(Request(command: command, query: query))?.sections)
        .flatMap(\.items)
    }
    #expect(ColorNames.css.count == 148)
    #expect(ColorNames.nearest(to: PickedColor(rgb: 0xFE6448), count: 1).first?.name == "tomato")
    #expect(try rows("names", "#00ff00").first?.title == "lime")
    #expect(try rows("names", "rebecca").map(\.title) == ["rebeccapurple"])
    #expect(try rows("names", "").count == 148)
    #expect(try rows("convert", "nope").isEmpty)
    let converted = try rows("convert", "tomato")
    #expect(converted.count == ColorFormat.allCases.count && converted.first?.title == "HEX")
    #expect(converted.contains { $0.title == "HEX" && $0.subtitle == "#FF6347" })
    // The format copied comes first the next time.
    var copy = Request(command: "convert")
    copy.action = "copy"
    copy.data = try #require(converted.first { $0.title == "OKLCH" }?.actions.first?.data)
    #expect(try commands.answer(copy)?.copy?.hasPrefix("oklch(") == true)
    #expect(try rows("convert", "tomato").first?.title == "OKLCH")
  }
}
