import Foundation

enum Seed: String, CaseIterable, Identifiable {
    case bloom = "Bloom", wander = "Wander", sprinkle = "Sprinkle", island = "Island", ripple = "Ripple"
    var id: String { rawValue }
    var offsets: [(Int, Int)] {
        switch self {
        case .bloom: return [(0,-1),(1,-1),(-1,0),(0,0),(0,1)]
        case .wander: return [(0,-1),(1,0),(-1,1),(0,1),(1,1)]
        case .sprinkle: return [(-2,-1),(0,-2),(1,-1),(-1,0),(0,0),(2,0),(-2,2),(0,2),(1,2)]
        case .island: return [(0,0),(1,0),(0,1),(1,1)]
        case .ripple: return [(-1,0),(0,0),(1,0)]
        }
    }
}

struct Garden: Codable {
    let columns: Int
    let rows: Int
    private(set) var cells: [Bool]
    private(set) var age: [UInt8]
    init(columns: Int = 40, rows: Int = 48) {
        precondition(columns > 2 && rows > 2)
        self.columns = columns
        self.rows = rows
        cells = Array(repeating: false, count: columns * rows)
        age = Array(repeating: 0, count: columns * rows)
    }
    func index(_ x: Int, _ y: Int) -> Int {
        ((y % rows + rows) % rows) * columns + ((x % columns + columns) % columns)
    }
    var population: Int { cells.filter { $0 }.count }
    mutating func set(_ x: Int, _ y: Int, alive: Bool = true) {
        let i = index(x,y)
        cells[i] = alive
        age[i] = alive ? 1 : 0
    }
    mutating func plant(_ seed: Seed, x: Int, y: Int) {
        // Planting into an existing pattern does not make living cells young again.
        for (dx,dy) in seed.offsets {
            let ix = index(x+dx, y+dy)
            if !cells[ix] { set(x+dx, y+dy) }
        }
    }
    // Fill the gaps between touch samples without changing the seed or Life rule.
    mutating func plantStroke(_ seed: Seed, fromX: Int, fromY: Int, toX: Int, toY: Int) {
        guard (0..<columns).contains(fromX), (0..<columns).contains(toX),
              (0..<rows).contains(fromY), (0..<rows).contains(toY) else { return }
        var x = fromX, y = fromY
        let dx = abs(toX - x), dy = -abs(toY - y)
        let sx = x < toX ? 1 : -1, sy = y < toY ? 1 : -1
        var error = dx + dy
        while x != toX || y != toY {
            let twice = 2 * error
            if twice >= dy { error += dy; x += sx }
            if twice <= dx { error += dx; y += sy }
            plant(seed, x: x, y: y)
        }
    }
    mutating func clear() {
        cells = Array(repeating: false, count: cells.count)
        age = Array(repeating: 0, count: cells.count)
    }
    mutating func step() {
        var next = cells
        var nextAge = age
        for y in 0..<rows {
            for x in 0..<columns {
                let i = index(x,y)
                var neighbors = 0
                for dy in -1...1 {
                    for dx in -1...1 where dx != 0 || dy != 0 {
                        if cells[index(x+dx,y+dy)] { neighbors += 1 }
                    }
                }
                let alive = neighbors == 3 || (cells[i] && neighbors == 2)
                next[i] = alive
                nextAge[i] = alive ? (cells[i] ? min(age[i], 254) + 1 : 1) : 0
            }
        }
        cells = next
        age = nextAge
    }
    static func starter(columns: Int = 40, rows: Int = 48) -> Garden {
        var g = Garden(columns: columns, rows: rows)
        g.plant(.bloom, x: columns/4, y: rows/4)
        g.plant(.wander, x: columns*2/3, y: rows/6)
        g.plant(.sprinkle, x: columns/2, y: rows/2)
        g.plant(.bloom, x: columns*3/4, y: rows*3/4)
        g.plant(.wander, x: columns/5, y: rows*3/4)
        g.plant(.sprinkle, x: columns*4/5, y: rows/3)
        g.plant(.bloom, x: columns/3, y: rows*4/5)
        return g
    }
}

enum GardenStorage {
    static func decode(_ data: Data, columns: Int, rows: Int) -> Garden? {
        guard let garden = try? JSONDecoder().decode(Garden.self, from: data),
              garden.columns == columns, garden.rows == rows,
              garden.cells.count == columns * rows, garden.age.count == garden.cells.count,
              zip(garden.cells, garden.age).allSatisfy({ $0 == ($1 > 0) }) else { return nil }
        return garden
    }
    static func location() throws -> URL {
        let folder = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
        return folder.appendingPathComponent("garden-v1.json")
    }
    static func load(columns: Int, rows: Int) -> Garden {
        if let url = try? location() { return load(from: url, columns: columns, rows: rows) }
        return Garden.starter(columns: columns, rows: rows)
    }
    static func load(from url: URL, columns: Int, rows: Int) -> Garden {
        for candidate in [url, url.appendingPathExtension("backup")] {
            if let data = try? Data(contentsOf: candidate),
               let restored = decode(data, columns: columns, rows: rows) { return restored }
        }
        return Garden.starter(columns: columns, rows: rows)
    }
    static func save(_ garden: Garden, to url: URL) throws {
        if let previous = try? Data(contentsOf: url),
           decode(previous, columns: garden.columns, rows: garden.rows) != nil {
            try previous.write(to: url.appendingPathExtension("backup"), options: .atomic)
        }
        try JSONEncoder().encode(garden).write(to: url, options: .atomic)
    }
    static func save(_ garden: Garden) {
        do { try save(garden, to: location()) }
        catch { NSLog("Tessera Bloom: unable to save local garden") }
    }
}
