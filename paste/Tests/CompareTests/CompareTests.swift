import AppKit
import XCTest
import DocumentRecords
import DocumentXPC
import InputView
import InputTextView
import Old

final class CompareTests: XCTestCase {
    func testRandomDocumentsPasteTheSame() {
        var random = SystemRandomNumberGenerator()
        let pieces = ["a", "bold", " ", "\n", "\r\n", "\u{2028}", "\u{2029}", "\u{85}", "\t0", "мир", "عربي", "👨‍👩‍👧", "e\u{301}", "https://telegram.org", "telegram.org", "me@example.com", "x\ny"]
        let fonts: [String?] = [nil, nil, "Menlo-Regular", "Menlo-Bold", "Menlo-BoldItalic", "Helvetica", "Helvetica-Bold", "Helvetica-Oblique", "Courier", "Times-BoldItalic", "NoSuchFont"]
        let links: [String?] = [nil, nil, nil, "https://telegram.org", "https://telegram.org/", "mailto:me@example.com", "tg://settings"]
        var documents = 0, styled = 0, files = 0, code = 0, urls = 0, different = 0
        for _ in 0 ..< 20000 {
            var text = "", runs: [DocumentTextRun] = []
            for _ in 0 ..< Int.random(in: 0 ... 7, using: &random) {
                let piece: String, hasFile = Int.random(in: 0 ..< 9, using: &random) == 0
                piece = hasFile ? "\u{fffc}" : pieces.randomElement(using: &random)!
                let start = text.utf16.count
                text += piece
                guard hasFile || Bool.random(using: &random) else { continue }
                runs.append(DocumentTextRun(location: start, length: piece.utf16.count, fontName: fonts.randomElement(using: &random)!, fontSize: Bool.random(using: &random) ? 13 : nil, bold: Int.random(in: 0 ..< 3, using: &random) == 0, italic: Int.random(in: 0 ..< 3, using: &random) == 0, underline: [nil, 0, 1, 9].randomElement(using: &random)!, strikethrough: [nil, 0, 1].randomElement(using: &random)!, link: links.randomElement(using: &random)!, attachment: hasFile ? DocumentTextAttachment(data: Data([UInt8.random(in: 0 ... 255, using: &random)]), filename: "f\(start).png") : nil))
            }
            let document = DocumentAttributedText(text: text, runs: runs)
            guard let old = document.mapSpans({ Old.RichTextPaste.Run(text: $0.text, font: $0.font, link: $0.link, underline: $0.underline, strikethrough: $0.strikethrough, attachment: $0.attachment) }).map({ Old.RichTextPaste(runs: $0) }),
                  let new = document.mapSpans({ InputTextView.RichTextPaste.Run(text: $0.text, isBold: $0.isBold, isItalic: $0.isItalic, isMonospaced: $0.isMonospaced, link: $0.link, underline: $0.underline, strikethrough: $0.strikethrough, attachment: $0.file.map { .init(data: $0.data, filename: $0.filename) }) }).map({ InputTextView.RichTextPaste(runs: $0) }) else { continue }
            documents += 1
            if !old.state.attributes.isEmpty { styled += 1 }
            for case .code in old.state.attributes { code += 1 }
            for case .url in old.state.attributes { urls += 1 }
            let before = old.attachments.compactMap(\.fileWrapper), after = new.attachments.compactMap(\.fileWrapper)
            files += before.count
            let sameFiles = before.map(\.filename) == after.map(\.filename) && before.map(\.preferredFilename) == after.map(\.preferredFilename) && before.map(\.regularFileContents) == after.map(\.regularFileContents) && after.allSatisfy(\.isRegularFile)
            if old.state != new.state || !old.state.string.utf8.elementsEqual(new.state.string.utf8) || !sameFiles {
                different += 1
                if different < 10 { print("DIFF", text.debugDescription, old.state, new.state) }
            }
        }
        print("RESULT documents", documents, "styled", styled, "code", code, "urls", urls, "files", files, "different", different)
        XCTAssertEqual(different, 0)
        XCTAssertGreaterThan(styled, 1000); XCTAssertGreaterThan(code, 1000); XCTAssertGreaterThan(urls, 1000); XCTAssertGreaterThan(files, 1000)
    }
}
