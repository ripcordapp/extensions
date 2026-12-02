import DatePickerCore
import Foundation

// Run by Ripcord each time the days picked on its calendar change: one line of JSON in, and out
// the days written in the format set, with Paste and Copy.
func fail(_ message: String) -> Never {
  FileHandle.standardError.write(Data((message + "\n").utf8))
  exit(1)
}

let input = FileHandle.standardInput.readDataToEndOfFile()
guard let request = try? JSONDecoder().decode(Request.self, from: input) else {
  fail("Couldn't read the request.")
}
// A Ripcord without the calendar sends no days: it can't open this command's view.
guard let dates = request.dates else { fail("Update Ripcord to use Date Picker.") }
let format = Format(preferences: request.preferences)
guard let text = format.text(for: dates) else { fail("Couldn't read the days picked.") }
print(Answer(text, copyFirst: format.copyFirst).line)
