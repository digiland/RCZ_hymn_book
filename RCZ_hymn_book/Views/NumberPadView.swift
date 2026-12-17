import SwiftUI

/// Type the number that was announced and go straight to it.
struct NumberPadView: View {
    @Environment(HymnLibrary.self) private var library
    @Environment(AppRouter.self) private var router
    @Environment(\.dismiss) private var dismiss

    @State private var book: HymnBook = .hymn
    @State private var digits = ""

    private var match: Hymn? {
        Int(digits).flatMap { library.hymn(book: book, number: $0) }
    }

    private var hint: String {
        if let match { return match.title }
        let range = library.numberRange(in: book).map { "\($0.lowerBound)–\($0.upperBound)" } ?? ""
        if digits.isEmpty { return "\(book.title) \(range)" }
        return "No \(book.itemName) \(digits) · try \(range)"
    }

    var body: some View {
        NavigationStack {
            // Scrolls only when it doesn't fit (iPhone landscape, very large text).
            ScrollView {
            VStack(spacing: 20) {
                Picker("Book", selection: $book) {
                    ForEach(HymnBook.allCases) { book in
                        Text(book.title).tag(book)
                    }
                }
                .pickerStyle(.segmented)

                VStack(spacing: 4) {
                    Text(digits.isEmpty ? "#" : digits)
                        .font(.system(size: 64, weight: .bold, design: .rounded))
                        .foregroundStyle(digits.isEmpty ? .tertiary : .primary)
                        .monospacedDigit()
                        .contentTransition(.numericText())
                        .accessibilityIdentifier("numberPadDisplay")
                    Text(hint)
                        .font(.subheadline)
                        .foregroundStyle(match == nil && !digits.isEmpty ? .red : .secondary)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity)

                Grid(horizontalSpacing: 12, verticalSpacing: 12) {
                    ForEach([["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"]], id: \.self) { row in
                        GridRow {
                            ForEach(row, id: \.self) { digitKey($0) }
                        }
                    }
                    GridRow {
                        key(label: Image(systemName: "delete.left"), name: "Delete") {
                            if !digits.isEmpty { digits.removeLast() }
                        }
                        .disabled(digits.isEmpty)
                        digitKey("0")
                        key(label: Text("Open").fontWeight(.bold), name: "Open", prominent: true, action: open)
                            .disabled(match == nil)
                            .accessibilityIdentifier("numberPadOpen")
                    }
                }
            }
            .padding(.horizontal)
            .padding(.bottom)
            }
            .scrollBounceBehavior(.basedOnSize)
            .navigationTitle("Go to Number")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .onAppear { book = router.book }
        .sensoryFeedback(.selection, trigger: digits)
    }

    private func digitKey(_ digit: String) -> some View {
        key(label: Text(digit), name: digit) {
            guard digits.count < 3, !(digits.isEmpty && digit == "0" && library.hymn(book: book, number: 0) == nil) else { return }
            withAnimation(.snappy) {
                if digits == "0" { digits = digit } else { digits.append(digit) } // no "05"
            }
        }
    }

    private func key<Label: View>(label: Label, name: String, prominent: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            label
                .font(.title2.weight(.semibold))
                .frame(maxWidth: .infinity, minHeight: 52)
        }
        .glassButtonStyle(prominent: prominent)
        .buttonBorderShape(.capsule)
        .accessibilityLabel(name)
    }

    private func open() {
        guard let match else { return }
        router.open(match, in: library)
        dismiss()
    }
}
