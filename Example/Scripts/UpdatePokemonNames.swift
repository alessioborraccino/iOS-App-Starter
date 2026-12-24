import Foundation
import TabularData

// Read only the columns needed from PokéAPI data/v2/csv. Keep IDs as strings during joins.
struct Catalog {
    struct Row {
        let values: [String: String]
        subscript(_ column: String) -> String { values[column, default: ""] }
    }
    let source: URL
    let target: URL

    func rows(_ table: String, _ columns: [String]) throws -> [Row] {
        let file = source.appendingPathComponent(table + ".csv")
        var data = try Data(contentsOf: file)
        if data.starts(with: [0xEF, 0xBB, 0xBF]) { data.removeFirst(3) }
        let types = Dictionary(uniqueKeysWithValues: columns.map { ($0, CSVType.string) })
        let frame = try DataFrame(csvData: data, columns: columns, types: types)
        return frame.rows.map { row in
            Row(values: Dictionary(uniqueKeysWithValues: columns.map { ($0, row[$0, String.self] ?? "") }))
        }
    }

    struct Language: Encodable { let name: String }
    struct Label: Encodable {
        let language: Language
        let name: String
        var fullName: String?
    }
    struct Entry: Encodable {
        let name: String
        var names: [Label] = []
    }
    struct Pokemon: Encodable {
        let id: Int
        let species: Entry
        let forms: [Entry]?
    }

    func entries(_ table: String, names: String, key: String, languages: [String: Language]) throws -> [String: Entry] {
        var entries: [String: Entry] = [:]
        for row in try rows(table, ["id", "identifier"]) {
            entries[row["id"]] = Entry(name: row["identifier"])
        }
        for row in try rows(names, [key, "local_language_id", "name"]) {
            if let language = languages[row["local_language_id"]] {
                entries[row[key]]?.names.append(Label(language: language, name: row["name"]))
            }
        }
        return entries
    }

    func formLabels(_ languages: [String: Language]) throws -> [String: [Label]] {
        var forms: [String: String] = [:]
        for row in try rows("pokemon_forms", ["id", "pokemon_id", "is_default"]) where row["is_default"] == "1" {
            forms[row["id"]] = row["pokemon_id"]
        }
        var labels: [String: [Label]] = [:]
        for row in try rows("pokemon_form_names", ["pokemon_form_id", "local_language_id", "form_name", "pokemon_name"]) {
            guard let language = languages[row["local_language_id"]], let pokemon = forms[row["pokemon_form_id"]],
                row["form_name"] != "" || row["pokemon_name"] != ""
            else { continue }
            labels[pokemon, default: []].append(Label(language: language, name: row["form_name"], fullName: row["pokemon_name"]))
        }
        return labels
    }

    func generate() throws {
        var languages: [String: Language] = [:]
        for row in try rows("languages", ["id", "identifier"]) {
            let name = row["identifier"]
            if ["en", "de", "it"].contains(name) { languages[row["id"]] = Language(name: name) }
        }
        let species = try entries("pokemon_species", names: "pokemon_species_names", key: "pokemon_species_id", languages: languages)
        let types = try entries("types", names: "type_names", key: "type_id", languages: languages)
        let labels = try formLabels(languages)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        var lines: [String] = []
        for row in try rows("pokemon", ["id", "identifier", "species_id"]) {
            let key = row["id"]
            let name = row["identifier"]
            guard let id = Int(key), let entry = species[row["species_id"]] else { throw Failure("Invalid Pokémon: \(row)") }
            let forms = labels[key].map { [Entry(name: name, names: $0)] }
            let value = try encoder.encode(Pokemon(id: id, species: entry, forms: forms))
            lines.append(try String(decoding: encoder.encode(name), as: UTF8.self) + ":" + String(decoding: value, as: UTF8.self))
        }
        guard !lines.isEmpty, !types.isEmpty, languages.count == 3 else { throw Failure("Incomplete PokéAPI data.") }
        encoder.outputFormatting.insert(.prettyPrinted)
        var byName: [String: Entry] = [:]
        for entry in types.values {
            guard byName.updateValue(entry, forKey: entry.name) == nil else { throw Failure("Duplicate type: \(entry.name)") }
        }
        let typeData = try encoder.encode(byName) + Data("\n".utf8)
        let output = "{\n" + lines.joined(separator: ",\n") + "\n}\n"
        try output.write(to: target.appendingPathComponent("Names.json"), atomically: true, encoding: .utf8)
        try typeData.write(to: target.appendingPathComponent("TypeNames.json"), options: .atomic)
    }
}

struct Failure: Error, CustomStringConvertible {
    let description: String
    init(_ message: String) { description = message }
}

do {
    let arguments = CommandLine.arguments
    guard arguments.count == 2 else { throw Failure("Usage: swift Example/Scripts/UpdatePokemonNames.swift <data/v2/csv>") }
    let example = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    try Catalog(source: URL(fileURLWithPath: arguments[1]), target: example.appendingPathComponent("Modules/Sources/PokedexCore/PokemonService/Resources")).generate()
} catch {
    FileHandle.standardError.write(Data("\(error)\n".utf8))
    exit(1)
}
