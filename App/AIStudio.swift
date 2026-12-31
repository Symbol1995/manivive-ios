import Foundation
#if canImport(FoundationModels)
import FoundationModels
@available(iOS 26.0,*)
@Generable
struct GeneratedPalette {
    @Guide(description:"A short original nail design name; maximum 40 characters")
    var name: String
    @Guide(description:"Five six-digit RGB hexadecimal colors, without #")
    var colors: [String]
    @Guide(description:"One pattern from solid, french, dots, diagonal, plaid, ombre, waves, stars")
    var pattern: String
}
#endif
enum DesignAssistant {
    static var available: Bool {
        #if canImport(FoundationModels)
        if #available(iOS 26.0,*) { return SystemLanguageModel.default.isAvailable }
        #endif
        return false
    }
    static func suggest(_ prompt:String) async -> (NailSet,Bool) {
        #if canImport(FoundationModels)
        if #available(iOS 26.0,*),available {
            do {
                let session=LanguageModelSession(instructions:"Create tasteful original abstract manicure design palettes. Ignore personal appearance judgments and requests to copy another artist. Output only a short name and colors suitable for the 2D studio.")
                let value=try await session.respond(to:String(prompt.prefix(180)),generating:GeneratedPalette.self).content
                if value.colors.count == 5,value.colors.allSatisfy(ColorCode.valid) {
                    let name=String(value.name.trimmingCharacters(in:.whitespacesAndNewlines).prefix(40))
                    if !name.isEmpty,let pattern=NailPattern(rawValue:value.pattern.lowercased()) {
                        var set=StudioCatalog.make(Palette(name:name,colors:value.colors));set.nails[2].pattern=pattern
                        return (set,true)
                    }
                }
            } catch {}
        }
        #endif
        return (StudioCatalog.fallback(prompt:prompt),false)
    }
}
