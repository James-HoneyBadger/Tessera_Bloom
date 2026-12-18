import Foundation

enum Seed: String, CaseIterable, Identifiable {
    case bloom = "Bloom", wander = "Wander", sprinkle = "Sprinkle"
    var id: String { rawValue }
    var offsets: [(Int, Int)] {
        switch self {
        case .bloom: return [(0,-1),(-1,0),(0,0),(1,0),(0,1),(1,1),(-1,-1)]
        case .wander: return [(0,-1),(1,0),(-1,1),(0,1),(1,1)]
        case .sprinkle: return [(-2,-1),(0,-2),(1,-1),(-1,0),(0,0),(2,0),(-2,2),(0,2),(1,2)]
        }
    }
}

struct Garden {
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
        for (dx,dy) in seed.offsets { set(x+dx,y+dy) }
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
    static func starter() -> Garden {
        var g = Garden()
        g.plant(.bloom, x: 10, y: 12)
        g.plant(.wander, x: 26, y: 8)
        g.plant(.sprinkle, x: 20, y: 25)
        g.plant(.bloom, x: 29, y: 34)
        g.plant(.wander, x: 8, y: 37)
        return g
    }
}
