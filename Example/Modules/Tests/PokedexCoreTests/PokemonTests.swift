import Foundation
import PokedexCore
import Testing

@Suite struct PokemonTests {
    @Test
    func `given missing artwork, when decoding a pokemon, then artwork falls back to the available sprite`() throws {

        let sprite = "https://example.com/front.png"
        let variants = [
            "",
            #","other":null"#,
            #","other":{}"#,
            #","other":{"official-artwork":null}"#,
            #","other":{"official-artwork":{"front_default":null}}"#,
        ]
        for other in variants {
            let data = """
                {"id":1,"name":"bulbasaur","height":7,"weight":69,"stats":[],"types":[],
                 "sprites":{"front_default":"\(sprite)"\(other)}}
                """
            let pokemon = try JSONDecoder().decode(Pokemon.self, from: Data(data.utf8))
            #expect(pokemon.spriteURL?.absoluteString == sprite)
            #expect(pokemon.artworkURL == pokemon.spriteURL)
        }
    }

    @Test
    func `given no front images, when decoding a pokemon, then both image urls are nil`() throws {

        let data = #"{"id":1,"name":"bulbasaur","height":7,"weight":69,"stats":[],"types":[],"sprites":{}}"#
        let pokemon = try JSONDecoder().decode(Pokemon.self, from: Data(data.utf8))
        #expect(pokemon.spriteURL == nil)
        #expect(pokemon.artworkURL == nil)
    }

    @Test
    func `given loaded pokemon, when switching languages, then species and forms follow the selected language`() throws {

        let data = """
            [
              {"id":984,"name":"great-tusk","species":{"name":"great-tusk","names":[
                {"language":{"name":"en"},"name":"Great Tusk"},
                {"language":{"name":"it"},"name":"Grandizanne"},
                {"language":{"name":"de"},"name":"Riesenzahn"}
              ]}},
              {"id":892,"name":"urshifu-single-strike","species":{"name":"urshifu","names":[
                {"language":{"name":"de"},"name":"Wulaosu"},
                {"language":{"name":"it"},"name":"Urshifu"}
              ]},"forms":[{"name":"urshifu-single-strike","names":[
                {"language":{"name":"it"},"name":"Stile Singolcolpo","fullName":""},
                {"language":{"name":"de"},"name":"Fokussierter Stil","fullName":"Wulaosu (Fokussiert)"}
              ]}]}
            ]
            """
        let entries = try JSONDecoder().decode([Pokemon.Summary].self, from: Data(data.utf8))
        #expect(entries.map { $0.title(preferences: ["it-IT"]) } == ["Grandizanne", "Urshifu (Stile Singolcolpo)"])
        #expect(entries.map { $0.title(preferences: ["de-DE"]) } == ["Riesenzahn", "Wulaosu (Fokussiert)"])
        #expect(entries.first?.title(preferences: ["en"]) == "Great Tusk")
    }

    @Test
    func `given official artwork and a direct type, when decoding details, then the summary preserves identity and type`() throws {

        let data = """
            {"id":1,"name":"bulbasaur","height":7,"weight":69,"stats":[{"base_stat":45,"stat":{"name":"hp"}}],
             "types":[{"name":"grass"}],"sprites":{"front_default":"https://example.com/front.png",
             "other":{"official-artwork":{"front_default":"https://example.com/art.png"}}}}
            """
        let pokemon = try JSONDecoder().decode(Pokemon.self, from: Data(data.utf8))
        #expect(pokemon.artworkURL?.lastPathComponent == "art.png")
        #expect(pokemon.baseStatistics.first?.slug == "hp")
        #expect(pokemon.baseStatistics.first?.baseValue == 45)
        #expect(pokemon.summary.id == Pokemon.Identifier(rawValue: 1))
        #expect(pokemon.summary.displayTypes.map(\.slug) == ["grass"])
        let encoded = try JSONEncoder().encode(pokemon.id)
        #expect(try JSONDecoder().decode(Pokemon.Identifier.self, from: encoded).rawValue == 1)
    }

    @Test
    func `given invalid resource links, when decoding summaries and pages, then malformed identifiers and offsets fail`() {

        let decoder = JSONDecoder()
        for link in ["0", "invalid"] {
            let item = #"{"url":"https://example.com/\#(link)/","name":"unknown"}"#
            #expect(throws: URLError(.cannotParseResponse)) { try decoder.decode(Pokemon.Summary.self, from: Data(item.utf8)) }
            let page = #"{"next":"https://example.com/?offset=\#(link)","results":[]}"#
            #expect(throws: DecodingError.self) { try decoder.decode(Pokemon.SearchPage.self, from: Data(page.utf8)) }
        }
    }

    @Test
    func `given missing form translations, when displaying names, then related forms use suffixes and unrelated forms use slugs`() throws {

        let data = """
            [{"id":1,"name":"example-winter-form","species":{"name":"example"}},
             {"id":2,"name":"other-form","species":{"name":"example"}}]
            """
        let items = try JSONDecoder().decode([Pokemon.Summary].self, from: Data(data.utf8))
        #expect(items.map { $0.title(preferences: ["en"]) } == ["Example (Winter Form)", "Other Form"])
    }
}
