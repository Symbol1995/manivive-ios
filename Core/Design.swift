import Foundation

enum NailShape: String, Codable, CaseIterable, Identifiable { case almond, oval, square, coffin; var id: String { rawValue } }
enum NailPattern: String, Codable, CaseIterable, Identifiable { case solid, french, dots, diagonal, plaid, ombre, waves, stars; var id: String { rawValue } }
enum NailFinish: String, Codable, CaseIterable, Identifiable { case gloss, matte, shimmer; var id: String { rawValue } }

struct Nail: Codable, Equatable, Hashable {
    var base: String
    var accent: String
    var shape: NailShape = .almond
    var pattern: NailPattern = .solid
    var finish: NailFinish = .gloss
}
struct NailSet: Codable, Equatable, Identifiable {
    var id = UUID()
    var name: String
    var nails: [Nail]
    var notes = ""
    var created = Date()
    var isValid: Bool { nails.count == 5 && nails.allSatisfy { ColorCode.valid($0.base) && ColorCode.valid($0.accent) } && !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
}
enum ColorCode {
    static func valid(_ s: String) -> Bool { s.count == 6 && s.unicodeScalars.allSatisfy { "0123456789abcdefABCDEF".unicodeScalars.contains($0) } }
}
struct Palette: Identifiable {
    var name: String
    var colors: [String]
    var id: String { name }
}
enum StudioCatalog {
    static let palettes: [Palette] = [
        .init(name:"Cherry Milk",colors:["F8D8D6","9B2145","EB9D9F","FFF3EF","C88D96"]),
        .init(name:"Silver Bloom",colors:["C9C4D7","8C8C9C","F5F0FC","503B67","ADB2CC"]),
        .init(name:"Matcha Cloud",colors:["C8D1AD","617852","F2EADA","9CAF89","E7D5B6"]),
        .init(name:"Midnight Petal",colors:["37293F","D3A5CF","7B6587","F5CADB","F2E8EB"]),
        .init(name:"Caramel Glaze",colors:["E8B890","9C694F","F4DCCA","B97559","EED5BC"]),
        .init(name:"Winter Plaid",colors:["F6F0DF","96334C","465A4B","C6A971","201D2B"])
    ]
    static let extras: [Palette] = [
        .init(name:"Peach Sorbet",colors:["FFAC96","FFDBC1","EBC9DF","F7E5E1","AD5C86"]),
        .init(name:"Ocean Glass",colors:["9BB9CF","3A6A94","E0F3F4","6AA49F","CCD4F1"]),
        .init(name:"Golden Hour",colors:["E9AC68","DB7A5A","F5D79C","B55E44","F3E4CE"])
    ]
    static func make(_ palette: Palette, index: Int = 0) -> NailSet {
        let patterns: [NailPattern] = [.solid,.french,.plaid,.waves,.solid]
        return NailSet(name:palette.name,nails:(0..<5).map { i in
            Nail(base:palette.colors[i % palette.colors.count],accent:palette.colors[(i+2)%palette.colors.count],shape:.almond,pattern:patterns[(i+abs(index%5))%5],finish:i==2 ? .shimmer : .gloss)
        })
    }
    static func daily(_ date: Date = Date(), calendar: Calendar = .current) -> NailSet {
        let day = calendar.ordinality(of:.day,in:.year,for:date) ?? 1
        return make(palettes[day % palettes.count],index: day)
    }
    static func fallback(prompt: String) -> NailSet {
        let s = prompt.lowercased()
        let p: Palette = s.contains("green") || s.contains("sage") ? palettes[2] : s.contains("pink") || s.contains("cherry") ? palettes[0] : s.contains("silver") || s.contains("chrome") ? palettes[1] : s.contains("dark") || s.contains("purple") ? palettes[3] : s.contains("plaid") ? palettes[5] : palettes[s.utf8.reduce(0){($0+Int($1)) % palettes.count}]
        var result = make(p)
        if let match = NailPattern.allCases.first(where:{s.contains($0.rawValue)}) { for i in 0..<5 { result.nails[i].pattern = match } }
        if let match = NailShape.allCases.first(where:{s.contains($0.rawValue)}) { for i in 0..<5 { result.nails[i].shape = match } }
        return result
    }
}
struct AdPacing {
    var completed = 0
    var last: Date?
    mutating func recordCompletion(now: Date = Date()) -> Bool {
        completed += 1
        return completed >= 4 && (last.map{ now.timeIntervalSince($0) >= 600 } ?? true)
    }
    mutating func didPresent(now: Date = Date()) { last = now; completed = 0 }
}
