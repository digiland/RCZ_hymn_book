import UIKit

/// Builds the PDF and image exports. PDFs flow onto as many pages as a hymn needs,
/// and images are as tall as their text, so nothing is cut off.
@MainActor
enum HymnExporter {
    static let pageSize = CGRect(x: 0, y: 0, width: 612, height: 792) // US Letter
    static let pageMargin: CGFloat = 54
    /// "Create Images" for a collection stops here to keep memory and share sheets sane.
    static let maxImages = 50

    // MARK: - Text

    static func attributedText(
        for hymn: Hymn,
        bodySize: CGFloat,
        color: UIColor = .black,
        secondary: UIColor = .darkGray
    ) -> NSAttributedString {
        let result = NSMutableAttributedString()

        func style(after: CGFloat, indent: CGFloat = 0, lineSpacing: CGFloat = 0) -> NSParagraphStyle {
            let style = NSMutableParagraphStyle()
            style.paragraphSpacing = after
            style.lineSpacing = lineSpacing
            style.headIndent = indent
            style.tabStops = indent > 0 ? [NSTextTab(textAlignment: .left, location: indent)] : []
            return style
        }

        result.append(NSAttributedString(string: hymn.heading.uppercased() + "\n", attributes: [
            .font: UIFont.systemFont(ofSize: bodySize * 0.75, weight: .semibold),
            .foregroundColor: secondary,
            .kern: 1.2,
            .paragraphStyle: style(after: bodySize * 0.2),
        ]))
        result.append(NSAttributedString(string: hymn.title + "\n", attributes: [
            .font: UIFont.systemFont(ofSize: bodySize * 1.45, weight: .bold),
            .foregroundColor: color,
            .paragraphStyle: style(after: hymn.reference == nil ? bodySize : bodySize * 0.3),
        ]))
        if let reference = hymn.reference {
            result.append(NSAttributedString(string: reference + "\n", attributes: [
                .font: UIFont.italicSystemFont(ofSize: bodySize * 0.9),
                .foregroundColor: secondary,
                .paragraphStyle: style(after: bodySize),
            ]))
        }

        let numbered = hymn.verses.count > 1
        let indent = numbered ? bodySize * 1.8 : 0
        for verse in hymn.verses {
            // Line separators keep a verse in one paragraph, so wrapped and later lines share the indent.
            let lines = verse.text.replacingOccurrences(of: "\n", with: "\u{2028}")
            if numbered {
                result.append(NSAttributedString(string: "\(verse.number)\t", attributes: [
                    .font: UIFont.monospacedDigitSystemFont(ofSize: bodySize * 0.8, weight: .bold),
                    .foregroundColor: secondary,
                    .paragraphStyle: style(after: bodySize * 0.9, indent: indent, lineSpacing: bodySize * 0.25),
                ]))
            }
            result.append(NSAttributedString(string: lines + "\n", attributes: [
                .font: UIFont.systemFont(ofSize: bodySize),
                .foregroundColor: color,
                .paragraphStyle: style(after: bodySize * 0.9, indent: indent, lineSpacing: bodySize * 0.25),
            ]))
        }
        return result
    }

    static func plainText(for hymns: [Hymn], collectionName: String) -> String {
        let body = hymns.map { hymn in
            "\(hymn.heading): \(hymn.title)\n\n" + (hymn.lyrics ?? "")
        }.joined(separator: "\n\n———\n\n")
        return "\(collectionName)\n\n\(body)\n\nShared from RCZ Hymn Book"
    }

    // MARK: - PDF

    static func pdf(for hymns: [Hymn], collectionName: String? = nil) -> Data {
        UIGraphicsPDFRenderer(bounds: pageSize).pdfData { context in
            if let collectionName, hymns.count > 1 {
                drawPaginated(contents(for: hymns, title: collectionName), in: context)
            }
            for hymn in hymns {
                drawPaginated(attributedText(for: hymn, bodySize: 13), in: context)
            }
        }
    }

    private static func contents(for hymns: [Hymn], title: String) -> NSAttributedString {
        let text = NSMutableAttributedString(string: title + "\n\n", attributes: [
            .font: UIFont.systemFont(ofSize: 24, weight: .bold),
        ])
        for hymn in hymns {
            text.append(NSAttributedString(string: "\(hymn.heading) · \(hymn.title)\n", attributes: [
                .font: UIFont.systemFont(ofSize: 13),
            ]))
        }
        return text
    }

    /// Lays the text out page by page with TextKit, starting each call on a new page.
    private static func drawPaginated(_ text: NSAttributedString, in context: UIGraphicsPDFRendererContext) {
        let textRect = pageSize.insetBy(dx: pageMargin, dy: pageMargin)
        let storage = NSTextStorage(attributedString: text)
        let layout = NSLayoutManager()
        storage.addLayoutManager(layout)

        var drawn = 0
        while drawn < layout.numberOfGlyphs || drawn == 0 {
            let container = NSTextContainer(size: textRect.size)
            container.lineFragmentPadding = 0
            layout.addTextContainer(container)
            let range = layout.glyphRange(for: container)
            guard range.length > 0 else { break }
            context.beginPage()
            layout.drawGlyphs(forGlyphRange: range, at: textRect.origin)
            drawn = NSMaxRange(range)
        }
    }

    // MARK: - Images

    /// A share image as tall as the hymn needs, at 1080 px wide (1x scale keeps memory low).
    static func image(for hymn: Hymn, theme: BackgroundTheme) -> UIImage {
        let width: CGFloat = 1080
        let padding: CGFloat = 80
        let footerHeight: CGFloat = 70
        let text = attributedText(
            for: hymn,
            bodySize: 34,
            color: theme.textUIColor,
            secondary: theme.textUIColor.withAlphaComponent(0.65)
        )
        let textWidth = width - padding * 2
        let textHeight = ceil(text.boundingRect(
            with: CGSize(width: textWidth, height: .greatestFiniteMagnitude),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            context: nil
        ).height)
        let size = CGSize(width: width, height: textHeight + padding * 2 + footerHeight)

        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: size, format: format).image { context in
            theme.uiColor.setFill()
            context.fill(CGRect(origin: .zero, size: size))
            text.draw(
                with: CGRect(x: padding, y: padding, width: textWidth, height: textHeight),
                options: [.usesLineFragmentOrigin, .usesFontLeading],
                context: nil
            )
            NSAttributedString(string: "RCZ Hymn Book", attributes: [
                .font: UIFont.systemFont(ofSize: 24, weight: .medium),
                .foregroundColor: theme.textUIColor.withAlphaComponent(0.5),
            ]).draw(at: CGPoint(x: padding, y: size.height - footerHeight - padding / 2))
        }
    }

    /// Writes one PNG per hymn to a temporary folder, one at a time, and returns the files to share.
    static func imageFiles(for hymns: [Hymn], theme: BackgroundTheme) throws -> [URL] {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("HymnImages", isDirectory: true)
        try? FileManager.default.removeItem(at: folder)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return try hymns.prefix(maxImages).map { hymn in
            try autoreleasepool {
                let url = folder.appendingPathComponent("\(hymn.book.itemName) \(hymn.number).png")
                guard let data = image(for: hymn, theme: theme).pngData() else {
                    throw CocoaError(.fileWriteUnknown)
                }
                try data.write(to: url)
                return url
            }
        }
    }

    static func writePDF(_ data: Data, named name: String) throws -> URL {
        let safe = name.components(separatedBy: CharacterSet(charactersIn: "/\\:?%*|\"<>")).joined(separator: "-")
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(safe).pdf")
        try data.write(to: url)
        return url
    }
}
