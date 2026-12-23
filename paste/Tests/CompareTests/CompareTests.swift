import AppKit
import XCTest
import DocumentRecords
import DocumentXPC
import InputView
import InputTextView
import Old

func isBold(_ f: NSFont) -> Bool { NSFontManager.shared.traits(of: f).contains(.boldFontMask) }
func isItalic(_ f: NSFont) -> Bool { NSFontManager.shared.traits(of: f).contains(.italicFontMask) }
func isMono(_ f: NSFont) -> Bool { f.fontDescriptor.symbolicTraits.contains(.monoSpace) }

func pastes(_ document: DocumentAttributedText) -> (Old.RichTextPaste, InputTextView.RichTextPaste)? {
    guard let old = document.mapSpans({ Old.RichTextPaste.Run(text: $0.text, font: $0.font, link: $0.link, underline: $0.underline, strikethrough: $0.strikethrough, attachment: $0.attachment) }), let spans = document.spans else { return nil }
    return (Old.RichTextPaste(runs: old), InputTextView.RichTextPaste(runs: spans.map { span in
        InputTextView.RichTextPaste.Run(text: span.text, isBold: span.run?.bold == true, isItalic: span.run?.italic == true, isMonospaced: span.run?.monospaced == true, link: span.run?.link, underline: span.run?.underline, strikethrough: span.run?.strikethrough, attachment: span.run?.attachment.map { .init(data: $0.data, filename: $0.filename) })
    }))
}

final class CompareTests: XCTestCase {
    func testRandomDocumentsPasteTheSame() {
        var random = SystemRandomNumberGenerator()
        let pieces = ["a", "bold", " ", "\n", "\r\n", "\u{2028}", "\u{2029}", "\u{85}", "\t0", "мир", "عربي", "👨‍👩‍👧", "e\u{301}", "https://telegram.org", "telegram.org", "me@example.com", "x\ny"]
        let fonts: [String?] = [nil, nil, "Menlo-Regular", "Menlo-Bold", "Menlo-BoldItalic", "Helvetica", "Helvetica-Bold", "Helvetica-Oblique", "Courier", "Times-BoldItalic", "Avenir-Heavy", "HelveticaNeue-Medium", "HelveticaNeue-CondensedBlack"]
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
                let name = fonts.randomElement(using: &random)!, font = name.flatMap { NSFont(name: $0, size: 13) }
                runs.append(DocumentTextRun(location: start, length: piece.utf16.count, fontName: font?.fontName, fontSize: font == nil ? nil : 13, bold: font.map(isBold) ?? Bool.random(using: &random), italic: font.map(isItalic) ?? Bool.random(using: &random), monospaced: font.map(isMono) ?? false, underline: [nil, 0, 1, 9].randomElement(using: &random)!, strikethrough: [nil, 0, 1].randomElement(using: &random)!, link: links.randomElement(using: &random)!, attachment: hasFile ? DocumentTextAttachment(data: Data([UInt8.random(in: 0 ... 255, using: &random)]), filename: "f\(start).png") : nil))
            }
            let document = DocumentAttributedText(text: text, runs: runs)
            guard let (old, new) = pastes(document) else { continue }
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

    func testEveryInstalledFontPastesTheSame() throws {
        var fonts = NSFontManager.shared.availableFonts.compactMap { NSFont(name: $0, size: 13) }
        let installed = fonts.count
        for weight in [NSFont.Weight.regular, .medium, .semibold, .bold, .heavy] {
            fonts.append(.systemFont(ofSize: 13, weight: weight)); fonts.append(.monospacedSystemFont(ofSize: 13, weight: weight)); fonts.append(.monospacedDigitSystemFont(ofSize: 13, weight: weight))
        }
        var different = 0, bold = 0, mono = 0
        for (index, font) in fonts.enumerated() {
            for type in [nil, NSAttributedString.DocumentType.rtf, .html] {
                var string = NSAttributedString(string: "text", attributes: [.font: font])
                if let type {
                    let data = try string.data(from: NSRange(location: 0, length: 4), documentAttributes: [.documentType: type])
                    string = try NSAttributedString(data: data, options: [.documentType: type], documentAttributes: nil)
                }
                guard let read = string.attribute(.font, at: 0, effectiveRange: nil) as? NSFont else { continue }
                let document = DocumentAttributedText(text: "text", runs: [DocumentTextRun(location: 0, length: 4, fontName: read.fontName, fontSize: Double(read.pointSize), bold: isBold(read), italic: isItalic(read), monospaced: isMono(read))])
                guard let (old, new) = pastes(document) else { XCTFail(); continue }
                if isBold(read) { bold += 1 }; if isMono(read) { mono += 1 }
                if old.state != new.state { different += 1; print("DIFF font", index < installed ? "installed" : "system", font.fontName, type?.rawValue ?? "direct", read.fontName, "old", old.state.attributes, "new", new.state.attributes) }
            }
        }
        print("RESULT fonts", fonts.count, "bold", bold, "mono", mono, "different", different)
    }
}
