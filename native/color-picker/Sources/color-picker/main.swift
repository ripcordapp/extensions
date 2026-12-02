import AppKit
import ColorPickerCore

// One line of JSON in, one answer out. Pick Color alone shows something: macOS's loupe.
func fail(_ message: String) -> Never {
  FileHandle.standardError.write(Data((message + "\n").utf8))
  exit(1)
}

func write(_ answer: Answer) -> Never {
  let encoder = JSONEncoder()
  encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
  guard let data = try? encoder.encode(answer) else { fail("Couldn't write the answer.") }
  FileHandle.standardOutput.write(data + Data("\n".utf8))
  exit(0)
}

let input = FileHandle.standardInput.readDataToEndOfFile()
guard let request = try? JSONDecoder().decode(Request.self, from: input) else {
  fail("Couldn't read the request.")
}
// The folder the Color Picker built into Ripcord kept its colors in, so they carry over.
let folder =
  ProcessInfo.processInfo.environment["COLOR_PICKER_FOLDER"].map { URL(fileURLWithPath: $0) }
  ?? FileManager.default.homeDirectoryForCurrentUser.appending(
    path: "Library/Application Support/Ripcord")
let commands = Commands(folder: folder)

do {
  if let answer = try commands.answer(request) { write(answer) }
} catch {
  fail(error.localizedDescription)
}
// Color Wheel is a pick too: Ripcord shows the wheel meanwhile.
guard ["pick", "wheel"].contains(request.command) else {
  fail("No such command: \(request.command)")
}

let app = NSApplication.shared
// No Dock icon, and the app in front stays there.
app.setActivationPolicy(.accessory)
let sampler = NSColorSampler()
DispatchQueue.main.async {
  sampler.show { picked in
    // Esc: nothing copied, nothing said.
    guard let rgb = picked?.usingColorSpace(.sRGB) else { exit(0) }
    let color = PickedColor(
      red: Double(rgb.redComponent), green: Double(rgb.greenComponent),
      blue: Double(rgb.blueComponent))
    // The loupe answers on the main thread.
    MainActor.assumeIsolated {
      do { write(try commands.picked(color, request)) } catch { fail(error.localizedDescription) }
    }
  }
}
app.run()
