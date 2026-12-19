import SwiftUI

/// The two languages Nami speaks. Arabic turns the whole app right-to-left.
enum Lang: String, Codable, CaseIterable, Identifiable {
    case en, ar
    var id: String { rawValue }
    var isRTL: Bool { self == .ar }
    var nativeName: String { self == .en ? "English" : "العربية" }
    /// Arabic with Western digits, as most Gulf and Levant finance apps show numbers.
    var locale: Locale { self == .en ? Locale(identifier: "en_US") : Locale(identifier: "ar@numbers=latn") }

    static var deviceDefault: Lang {
        (Locale.preferredLanguages.first ?? "en").hasPrefix("ar") ? .ar : .en
    }
}

/// The language in use right now. The root view rebuilds everything when it changes.
enum Loc {
    static var lang: Lang = .en

    /// Lessons are written with Arabic-Indic digits (٥٠٪); prices and charts use 0–9, as Gulf
    /// finance apps do. Showing one kind everywhere keeps numbers easy to compare.
    static func westernDigits(_ s: String) -> String {
        guard s.unicodeScalars.contains(where: { (0x0660...0x0669).contains($0.value) || $0.value == 0x066B || $0.value == 0x066C }) else { return s }
        var out = String.UnicodeScalarView()
        for u in s.unicodeScalars {
            switch u.value {
            case 0x0660...0x0669: out.append(Unicode.Scalar(u.value - 0x0660 + 0x30)!)
            case 0x066B: out.append(".")      // Arabic decimal separator
            case 0x066C: out.append(",")      // Arabic thousands separator
            default: out.append(u)
            }
        }
        return String(out)
    }
}

/// A piece of text in both languages. All lesson content and news is written as `T`.
struct T: Hashable, Codable {
    let en: String
    let ar: String
    init(_ en: String, _ ar: String) { self.en = en; self.ar = ar }
    var s: String { Loc.lang == .ar ? Loc.westernDigits(ar) : en }
    func callAsFunction() -> String { s }
    func with(_ pairs: [String: String]) -> String {
        var out = s
        for (k, v) in pairs { out = out.replacingOccurrences(of: "{\(k)}", with: v) }
        return out
    }
}

/// UI text: `tr("Today", "اليوم")`.
func tr(_ en: String, _ ar: String) -> String { Loc.lang == .ar ? Loc.westernDigits(ar) : en }

// MARK: - Numbers

enum Fmt {
    static func money(_ v: Double, decimals: Int? = nil, sign: Bool = false) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.locale = Locale(identifier: "en_US")
        let d = decimals ?? (abs(v) >= 1000 ? 0 : 2)
        f.minimumFractionDigits = d
        f.maximumFractionDigits = d
        let body = f.string(from: NSNumber(value: abs(v))) ?? "0"
        let s = v < 0 ? "−" : (sign && v > 0 ? "+" : "")
        return "\u{2066}\(s)N$\(body)\u{2069}"   // isolated left-to-right so it reads well inside Arabic
    }

    static func price(_ v: Double) -> String { money(v, decimals: 2) }

    static func pct(_ v: Double, sign: Bool = true, decimals: Int = 1) -> String {
        let s = v < 0 ? "−" : (sign && v > 0 ? "+" : "")
        return "\u{2066}\(s)\(String(format: "%.\(decimals)f", abs(v) * 100))%\u{2069}"
    }

    static func num(_ v: Double, decimals: Int = 0) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.locale = Locale(identifier: "en_US")
        f.minimumFractionDigits = decimals
        f.maximumFractionDigits = decimals
        return f.string(from: NSNumber(value: v)) ?? "\(v)"
    }

    static func shares(_ v: Double) -> String {
        let d = v >= 100 ? 0 : (v >= 10 ? 2 : 3)
        return num(v, decimals: d)
    }

    static func date(_ d: Date, _ style: String = "EEEE d MMMM") -> String {
        let f = DateFormatter()
        f.locale = Loc.lang.locale
        f.setLocalizedDateFormatFromTemplate(style)
        return f.string(from: d)
    }

    static func shortDate(_ d: Date) -> String { date(d, "d MMM") }
}
