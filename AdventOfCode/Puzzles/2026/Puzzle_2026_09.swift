//
//  Puzzle_2026_09.swift
//  AdventOfCode
//
//  Created by Brian Prescott on 12/4/26.
//  Copyright © 2026 Wave 39 LLC. All rights reserved.
//

import Foundation

public class Puzzle_2026_09: PuzzleBaseClass {
    public func solve() {
        let part1 = solvePart1()
        print("Part 1 solution: \(part1)")

        let part2 = solvePart2()
        print("Part 2 solution: \(part2)")
    }

    public func solvePart1() -> Int {
        solvePart1(str: Puzzle_Input.final)
    }

    public func solvePart2() -> Int {
        solvePart2(str: Puzzle_Input.final)
    }

    // A tile is described by the set of directions it connects to, as a 4-bit mask.
    private static let up: UInt8 = 1
    private static let down: UInt8 = 2
    private static let left: UInt8 = 4
    private static let right: UInt8 = 8

    // Direction index d: 0 = up, 1 = down, 2 = left, 3 = right. The opposite of d is d ^ 1.
    private static let dRow = [-1, 1, 0, 0]
    private static let dCol = [0, 0, -1, 1]
    private static let dirBit: [UInt8] = [up, down, left, right]

    // Tile character -> connection mask, and base print time per mask.
    private static let maskForTile: [Character: UInt8] = [
        "|": up | down, "-": left | right,
        "F": down | right, "7": down | left,
        "L": up | right, "J": up | left,
    ]
    private static let printTime: [UInt8: Int] = [
        up | down: 2, left | right: 3,
        down | right: 5, down | left: 7,
        up | right: 11, up | left: 13,
    ]

    /// Each tile keeps a set of still-possible shapes, stored as a bitset indexed by connection mask.
    /// Obstructions and the area off the board are the "shape" with mask 0: connects to nothing.
    private func solvePart1(str: String) -> Int {
        typealias Shapes = UInt16
        func bit(_ mask: UInt8) -> Shapes { 1 << Shapes(mask) }

        let grid = str.parseIntoStringArray().map { Array($0) }
        let height = grid.count
        let width = grid[0].count

        let allTraces: Shapes = Self.maskForTile.values.reduce(0) { $0 | bit($1) }
        var possible = [[Shapes]](repeating: [Shapes](repeating: 0, count: width), count: height)
        for r in 0..<height {
            for c in 0..<width {
                switch grid[r][c] {
                case "#": possible[r][c] = bit(0)
                case ".": possible[r][c] = allTraces
                default:  possible[r][c] = bit(Self.maskForTile[grid[r][c]]!)
                }
            }
        }

        func shapes(_ r: Int, _ c: Int) -> Shapes {
            (r >= 0 && r < height && c >= 0 && c < width) ? possible[r][c] : bit(0)
        }

        // A shape fits a tile if, in every direction, some possible shape of the neighbour
        // agrees about whether the wire between them exists.
        func fits(_ mask: UInt8, _ r: Int, _ c: Int) -> Bool {
            for d in 0..<4 {
                let wantsWire = mask & Self.dirBit[d] != 0
                let theirs = shapes(r + Self.dRow[d], c + Self.dCol[d])
                let theirBit = Self.dirBit[d ^ 1]
                var agreed = false
                for t in UInt8(0)...15 where theirs & bit(t) != 0 {
                    if (t & theirBit != 0) == wantsWire { agreed = true; break }
                }
                if !agreed { return false }
            }
            return true
        }

        // Propagate until nothing changes, revisiting only the neighbours of tiles that changed.
        var queue: [(Int, Int)] = []
        var queued = [[Bool]](repeating: [Bool](repeating: false, count: width), count: height)
        func enqueue(_ r: Int, _ c: Int) {
            guard r >= 0, r < height, c >= 0, c < width, grid[r][c] != "#", !queued[r][c] else { return }
            queued[r][c] = true
            queue.append((r, c))
        }
        for r in 0..<height { for c in 0..<width { enqueue(r, c) } }

        var head = 0
        while head < queue.count {
            let (r, c) = queue[head]
            head += 1
            queued[r][c] = false

            var remaining = possible[r][c]
            for mask in UInt8(0)...15 where remaining & bit(mask) != 0 {
                if !fits(mask, r, c) { remaining &= ~bit(mask) }
            }
            if remaining != possible[r][c] {
                possible[r][c] = remaining
                for d in 0..<4 { enqueue(r + Self.dRow[d], c + Self.dCol[d]) }
            }
        }

        // Add up the tiles whose shape is now certain.
        var total = 0
        for r in 0..<height {
            for c in 0..<width {
                let set = possible[r][c]
                guard set.nonzeroBitCount == 1 else { continue }
                let mask = UInt8(set.trailingZeroBitCount)
                guard let base = Self.printTime[mask] else { continue }   // obstruction
                total += base * (1 + r + 1000 * c)
            }
        }
        return total
    }

    private func solvePart2(str: String) -> Int {
        let grid = str.parseIntoStringArray().map { Array($0) }
        let solver = LoopSolver(grid: grid)
        guard let edges = solver.solve() else {
            print("No single closed loop fits this board")
            return 0
        }

        var total = 0
        for r in 0..<solver.height {
            for c in 0..<solver.width {
                let cell = r * solver.width + c
                guard solver.isOpen[cell] else { continue }
                var mask: UInt8 = 0
                for d in 0..<4 where edges[cell * 4 + d] == LoopSolver.present {
                    mask |= Self.dirBit[d]
                }
                total += Self.printTime[mask]! * (1 + r + 1000 * c)
            }
        }
        return total
    }

    /// Works on wires instead of tile shapes. Each wire between two neighbouring open tiles
    /// is unknown, present or absent, and every open tile must end up with exactly two present wires.
    ///
    /// Deduction (repeated until nothing changes):
    ///  - a tile with two present wires drops its other wires;
    ///  - a tile that can only still reach two neighbours must use both;
    ///  - a wire joining two tiles that are already on the same path would close a loop too early, so it is dropped.
    /// When deduction stalls, guess one wire (present, then absent) and recurse, abandoning a guess as soon as
    /// it contradicts itself or cuts a part of the board off (every tile must stay on a cycle, so the graph of
    /// possible wires must have no cut tiles).
    private final class LoopSolver {
        static let unknown: UInt8 = 0
        static let present: UInt8 = 1
        static let absent: UInt8 = 2

        private enum Outcome { case contradiction, stuck, solved }

        let height: Int
        let width: Int
        let cellCount: Int
        let isOpen: [Bool]
        let totalOpen: Int
        private let tiles: [Character]
        private let neighbor: [Int]      // neighbor[cell * 4 + d], or -1 if no open tile that way

        init(grid: [[Character]]) {
            height = grid.count
            width = grid[0].count
            cellCount = height * width

            var flat: [Character] = []
            for row in grid { flat.append(contentsOf: row) }
            tiles = flat

            let open = flat.map { $0 != "#" }
            isOpen = open
            totalOpen = open.filter { $0 }.count

            var nb = [Int](repeating: -1, count: cellCount * 4)
            for r in 0..<height {
                for c in 0..<width where open[r * width + c] {
                    for d in 0..<4 {
                        let nr = r + Puzzle_2026_09.dRow[d]
                        let nc = c + Puzzle_2026_09.dCol[d]
                        if nr >= 0 && nr < height && nc >= 0 && nc < width && open[nr * width + nc] {
                            nb[(r * width + c) * 4 + d] = nr * width + nc
                        }
                    }
                }
            }
            neighbor = nb
        }

        /// Returns the state of every wire (indexed cell * 4 + direction), or nil if no loop fits.
        func solve() -> [UInt8]? {
            var edges = [UInt8](repeating: Self.unknown, count: cellCount * 4)
            var work: [Int] = []
            for cell in 0..<cellCount where isOpen[cell] {
                guard tiles[cell] != "." else { continue }
                guard let mask = Puzzle_2026_09.maskForTile[tiles[cell]] else { continue }
                for d in 0..<4 {
                    let value = (mask & Puzzle_2026_09.dirBit[d] != 0) ? Self.present : Self.absent
                    if !setEdge(&edges, &work, cell, d, value) { return nil }
                }
            }
            return search(edges)
        }

        // MARK: Deduction

        private func setEdge(_ edges: inout [UInt8], _ work: inout [Int], _ cell: Int, _ d: Int, _ value: UInt8) -> Bool {
            let n = neighbor[cell * 4 + d]
            if n < 0 { return value == Self.absent }       // nothing to connect to
            let current = edges[cell * 4 + d]
            if current == value { return true }
            if current != Self.unknown { return false }    // contradicts what we already knew
            edges[cell * 4 + d] = value
            edges[n * 4 + (d ^ 1)] = value
            work.append(cell)
            work.append(n)
            return true
        }

        /// Each tile needs exactly two wires. Returns false on a contradiction.
        private func propagate(_ edges: inout [UInt8], _ work: inout [Int]) -> Bool {
            while let cell = work.popLast() {
                guard isOpen[cell] else { continue }
                var wires = 0
                var unknowns = 0
                for d in 0..<4 where neighbor[cell * 4 + d] >= 0 {
                    let state = edges[cell * 4 + d]
                    if state == Self.present { wires += 1 } else if state == Self.unknown { unknowns += 1 }
                }
                if wires > 2 || wires + unknowns < 2 { return false }
                if unknowns > 0 && (wires == 2 || wires + unknowns == 2) {
                    let value = (wires == 2) ? Self.absent : Self.present
                    for d in 0..<4 where neighbor[cell * 4 + d] >= 0 && edges[cell * 4 + d] == Self.unknown {
                        if !setEdge(&edges, &work, cell, d, value) { return false }
                    }
                }
            }
            return true
        }

        /// Looks at the paths made by the present wires. A finished loop must contain every tile,
        /// and an unknown wire inside one path would close it too early, so it is dropped.
        private func applyLoopRules(_ edges: inout [UInt8], _ work: inout [Int]) -> (outcome: Outcome, changed: Bool) {
            var parent = Array(0..<cellCount)
            func find(_ start: Int) -> Int {
                var x = start
                while parent[x] != x {
                    parent[x] = parent[parent[x]]
                    x = parent[x]
                }
                return x
            }

            for cell in 0..<cellCount where isOpen[cell] {
                for d in [1, 3] where edges[cell * 4 + d] == Self.present {   // down and right: each wire once
                    let a = find(cell)
                    let b = find(neighbor[cell * 4 + d])
                    if a != b { parent[a] = b }
                }
            }

            var size = [Int](repeating: 0, count: cellCount)
            var degree = [Int](repeating: 0, count: cellCount)
            for cell in 0..<cellCount where isOpen[cell] {
                let root = find(cell)
                size[root] += 1
                for d in 0..<4 where edges[cell * 4 + d] == Self.present { degree[root] += 1 }
            }

            // A path whose wires all have two ends joined is a closed loop.
            for root in 0..<cellCount where size[root] > 0 && degree[root] == 2 * size[root] {
                return (size[root] < totalOpen ? .contradiction : .solved, false)
            }

            var changed = false
            for cell in 0..<cellCount where isOpen[cell] {
                for d in [1, 3] {
                    let n = neighbor[cell * 4 + d]
                    guard n >= 0, edges[cell * 4 + d] == Self.unknown else { continue }
                    let root = find(cell)
                    if root == find(n) && size[root] < totalOpen {
                        if !setEdge(&edges, &work, cell, d, Self.absent) { return (.contradiction, false) }
                        changed = true
                    }
                }
            }
            return (.stuck, changed)
        }

        private func settle(_ edges: inout [UInt8], _ work: inout [Int]) -> Outcome {
            while true {
                if !propagate(&edges, &work) { return .contradiction }
                let (outcome, changed) = applyLoopRules(&edges, &work)
                if outcome != .stuck { return outcome }
                if !changed { return .stuck }
            }
        }

        // MARK: Pruning

        /// A loop through every tile needs the graph of possible wires to be connected with no cut tile.
        private func isBiconnected(_ edges: [UInt8]) -> Bool {
            guard let start = (0..<cellCount).first(where: { isOpen[$0] }) else { return true }

            var disc = [Int](repeating: 0, count: cellCount)
            var low = [Int](repeating: 0, count: cellCount)
            var time = 1
            disc[start] = time
            low[start] = time
            time += 1

            var stack: [(cell: Int, parent: Int, next: Int)] = [(start, -1, 0)]
            var rootChildren = 0
            var seen = 1

            while let (u, parent, k) = stack.popLast() {
                if k < 4 {
                    stack.append((u, parent, k + 1))
                    let n = neighbor[u * 4 + k]
                    if n < 0 || edges[u * 4 + k] == Self.absent || n == parent { continue }
                    if disc[n] != 0 {
                        low[u] = min(low[u], disc[n])
                    } else {
                        disc[n] = time
                        low[n] = time
                        time += 1
                        seen += 1
                        stack.append((n, u, 0))
                    }
                } else if parent >= 0 {
                    low[parent] = min(low[parent], low[u])
                    if parent == start {
                        rootChildren += 1
                    } else if low[u] >= disc[parent] {
                        return false       // `parent` is a cut tile
                    }
                }
            }
            return seen == totalOpen && rootChildren <= 1
        }

        // MARK: Search

        private func search(_ start: [UInt8]) -> [UInt8]? {
            var edges = start
            var work = Array(0..<cellCount)
            switch settle(&edges, &work) {
            case .contradiction: return nil
            case .solved: return edges
            case .stuck: break
            }
            if !isBiconnected(edges) { return nil }

            // Guess on the tile with the fewest undecided wires.
            var bestCell = -1
            var bestDir = 0
            var bestUnknowns = 5
            for cell in 0..<cellCount where isOpen[cell] {
                var unknowns = 0
                var firstDir = -1
                for d in 0..<4 where neighbor[cell * 4 + d] >= 0 && edges[cell * 4 + d] == Self.unknown {
                    unknowns += 1
                    if firstDir < 0 { firstDir = d }
                }
                if unknowns > 0 && unknowns < bestUnknowns {
                    bestUnknowns = unknowns
                    bestCell = cell
                    bestDir = firstDir
                }
            }
            guard bestCell >= 0 else { return nil }

            for value in [Self.present, Self.absent] {
                var guess = edges
                var guessWork: [Int] = []
                if setEdge(&guess, &guessWork, bestCell, bestDir, value), let result = search(guess) {
                    return result
                }
            }
            return nil
        }
    }}

private class Puzzle_Input: NSObject {
    static let test = """
...#..
......
F...F.
L..7..
......
...#..
"""

    static let final = """
.........................7..##..F.#..7.......#....#.........#.......F...#..##........-.#......#.-....F.......F7........#..#...#....-.#..#...
...F-7.||L.-.L.LJL.|.|..-...7...||..F.....L7....7....L7|..J...|..-7..-.......J|L.7.7......L.F.......JL.7|..|...|.||..-.........|.|..........
.-..#L...F......-........#...L....J..#|F.|..F.LJ.7.JL........|.#......J.J|.JL...7.......J.....|F............|.|.......7L7...J.J...|#...7L..7
L..|....|.7..7.J..J....F..J|....L...........J#..7.7...|F.J#.7....-..L-.|#.|......#........L.......#.||.L.7.J....|..J...F.......JL........-.|
.....|......7.#.J..7..F.......J..J..JL7.J.|....7.#...J|..F...L.L..J|....7..L..|#F.JF..J..#.7|.|F..F.L.L7F....J.J......7.-7L.JL.....JF.F.....
.F.LJ...-.F.|L....#....#..L.....|....-......J.F.L7|....F.|L.....J.7...F-.....................|...-.F.-..........LJ..F...#.....F.#....#...J..
L........L.#...-.#.7..L.....F.|..|..#..#.....J....|.|.|..L...L7|.7....|.7..L.7FJF.#F.7..|..7...F7...#..#LJF...-..........J.....7..J...L...-.
.....|.....#F.#.--.....J...F.|L.F.#F.....J....#FJ|||.....-JL..J...J....|..|.7...JL.....7.7...-.....7......L..7.7..-.J....F.-.L.J..-J...#.7..
..L7#.-..-.F....F.7L..L.|.7|........L..L.7.J...J....J.......J..-...-.|F....|....F.J.J.......F...L.||...J.L7.J.J.F......|..F...#..#...7.....7
#.7..7..|F7.7F-.J#..-.F.....|.J..|.L....-....|L7.7|F-....L....-.|.F....7.||..|...F....|F......7F....|...|......J.7..#F7....L.....F....7L.F7.
.7.|.......#..........|##.7.....#.....7L.-7...-.......7.7......JL..F....L.L..|L.L...#|.|.J...F.|.L.L...|.....L-...#....|..F.-..|..7.........
........7.|.-7...L-.-7..##...J.-...-.7L.#..F.....#...J.#|.-.F.JF..L....7.7.....--.-J..|.......-...|.-.7.|.L.|...JL7.-..|.-.F..7.L...7...7..#
|F.-..7...|..|#.|.....7...J.J...JF..7.......LJ..#...F......7........-...J....7|..#....||F..|...-.....7.J|.F..||L.7.#.JL...#.F...FJ..........
L...L.......J....|.|.7..|L.F7.#...L..#...|....#......-.L7L...|||.........7.....J.....J....J..#F...J....7.|......F..-...F.L...-.|..F.|.F.#|..
......J.|..L.--.|.|...#..#....7.7.....J.7..-..F.|L.7F..#..L.7|....F.-...|...F.F.JL.-..L.L7...7..F..L-.J....L.J...-7..JL....F...|F..7..|F....
|...|..|..F......|.|..F.|.7#...#..F-......L.-7....#..#...|.....J...-...........#..-.7...7.|.||.J.....-..L-.....##......#LJ....#....J.J..L...
.....FJ......--...|....7.|..J..FJ|L...F.F.....#....J..L.|..L......#..|FJ.7...JL....7...|...|.|L..J.J#....F.|.JF......-....#....J.-....J|....
.L..J.7..|.L-..J.J...|.............J.J..|#LJ.J.J|....J...J...J.7#.......#.7L...L..-..L..-...J...L-....|...7....||.J.J..|F..J..F.....-...|...
..7|..|......7.....LJ...||.|..7F.|..L.........J..L.........-..-J..L.||.......J.........F.|.F..L7...J...|...F.J..J..7......|..-...||.FJ.F..7#
#F..JL..JL..7....-.......J..F-....#......-J.L.....|F.JF.L--.F...L..F....|.L.#..|L.J..JF.L...7#...7..#|..|.....L7..|..F.-....-.-.||..........
...7..F...LJ..7.-....--...||....L-.F..L.L........|..7......J..|.......F....#......-.7..#...FJ...-.|....|.F.|.L..L.....-...-..-....|.|.F..-..
....J..|.L7...|..F-....-......L...J.........7..J..L.|.F..7#.J...7.J|.7.7.7.......7...|F.||...|FJ....-...|.7....|..7.-..J....#F.-.|.....7...7
|.......J.......|..-.-..-..7|#..|...F.F.L-...|L..|.......L.L...7....#...7...7.7.......J....F...#..F..J.-.#.F..F.L.|.-....F.L.|....L.L...|...
.J...F.#...7..L........-....|F.L.F.J||.7F..|L.......7..|F.J...|.F.|..7.F.#...#...|F-...-.J...J....||.7L.....F..F.J.7...J..F.J...7....F.#..-.
...|..|.JFJ......-.L-.-..|F...7...F...#.L.......J.-7|..J.F7........||.......L..-7.....F...|||..J....#....||...|...#......-.#...J.#F..|#..L..
....L..L...J.F...FJ........|L..L....J..|..JF7.|.......L....7|...7.|..-...|.|F.#....#||..|....|.....J.J..|...|L..J.7F..7F..F....-J.....-...-.
#..7.....7....L....||.-.......J.J....7...F.....JL-J|....|........|....J..||..F.L.7.F..J...|L...|.|..L7.J....|....-..|......L7....J.-...7.#..
..7.J....|#L.-....J.....F.....7...F7#..|.||..L.......|.F.FJ.|..F..J.L-..L...|...#...-...F...7.....||..|.J..L...--..J...J.7..J...|.....J.....
...#..J.7......L.L.L.|.....7.J..F...F......||....|.7||.......7|.-..L..#L.7L......|.#.J.....#...-.....F.L7LJ..F...J....-....L..L.JL.....L.J.|
F........7F........-J...-.7...-.L..|.-...JL...LJF...|..F.F.|.....#..-...#.7..F.....7..L--...-J........#....J...7.7||.7...7|..F.-..7.....7...
...F.|.J#...J........7.L...-.L...|....7......L...#.L..|.F....7|...J..-...-........F.F......L-...-J..|F....#..#..J.....JL.|.|..#..7..F...|.F.
......F..J.F.......|#.....-....F..|F.||L.|.F...||.J.............||..--.JL..F.#|.L7.#..|#F..-.#||..L...|F.|..L.|...|..-..-....F......|.L.||.#
#..#.-....|.7.J|L-...JF....JL.L.....7|....L.|.L..|....L.7L.|.|.|......7.....7..L..L......|.........|.|...||..J...-.|..#..F.F.|L7|F.....J..L.
......-......-....F7L...F.F........F..FJ...-....|.L7LJ.7.7..|.L...||.|..|....L..|...L7F.|...L..J..L.|...|.....J.J.........F.#......7..--.F..
.-..#F.#.7F...JL.....-.....||..|..7.#.....|.7.7..|......#....L.7.|...|||..|F......|....#.|.-.....L....7..F.-.|....LJL.F-.7...J...L..J|....F.
F..L....7.J#.....-..-..-J.J..#.....L.|||...J...||..7.|....|.L.F...|...|.|.|.|.LJ||...||..|..||....7|...L..#.....7#........-.-..-.....J|..F..
.-..L..7..F.#...7..-.-...#......F...L.L..J..||...L7.|.||.7.......J.......|.J.L.....|||.|....|....#.|.--.......L....|...-J..#.7...J..........
F...F........F...J.....7.-.L.......L.-..-..L...||.J.....F.#.J...7..|.J|.|.#...J.......|......|.J..L.....-.|..-...J..|....J.....L-.-.JL.L.JL.
|....F.-J.L.|.-...|.....F........F....7..|L...|....J.LJ|...L..|F.L..7....L..F...J..|.|.|F.|.|....|.-.--....L..|....L..--..7F.F...-....-.....
.|.L7....L...-..7...7..F.#...F.....-...J...#.-J.|.L..#...7L.|........L..L.||.7.............|||.7|...--....7F-..F..7F.L...7LJ.J....-..L..J.7#
L....#.JL..J..-....#....F7.J..L.JF....-..F.FJ..|...JL....|....LJ.7.J#..|.J..F.FJ.#|.|....J...|...|F...J......7.......---.......J|F.J..J..J..
....|..-7|....-JL.-.......#.7..#...JL-.J.J#.7....J....#|.|L..#........-....|.#..L.....J.....F.L7....-.-...L...#.7.7......F..-.F.....#.......
.-.7..-..........-.7.F...|.......F....#...F..J.|....L7..|..7....JF...-..-J|...-.FJL.||....F..-..7.7..#..#..-7F.|....L.F...7....L.LJL.J..L7F7
#..L...L-.JF.F--..-...L7|.L-...--..-7......|..L.....F.....J.|.....#...|.....J|.....#L.|L...F...F.....F.L......|.|......L...L..-..F-.-...7..|
..|...L.-........F..-....|#..F...#.7.7||.....L....F7.#L.....|..JL....L....J...J......#|..|..F...#L..J.7.-..--JL....--.-..JF..L.....-......7.
|......-..-..#L.|..-..J.7...L.L...-.#|..F7.....7|.|.L...|.-.|.....J.....7..J...J|..7....|.....|...J.....F-..--7.--.....F.F.#.--J..F...L.|..J
..---.|.-..J.-.-.|..7....7F........-...-....J.|....L..-J..#....J...-.J|...F..-....J..|....F.-...-..-...#.........-....L...-.-...7|.-.-.#....
.........F-.-...7.7#L.F7#..L..L..JF.JF..7.7F.|....|FJ....-..#|..-...-.|.F..#..J....7..||...-.7.F.....7L.--.--.|.7....#.....-.-J...-.....--..
L.#F.F7#L..7.-.7.-.......-.....J...--J..LJ....-.|...F.7F.7.J..|F...F.|...||.J........|...-..-.|..-.....-.7...#L...L....L-.-...-..-.|.L.F....
..........J.....#..L....F..J.#..J.-....F.-..J#...........||#L...-...||.|||....#.|..7.L.7L....F..L7.7F.|.-..F...F...-....-.7.7F....J.J.J..7L.
..-...--...F..-...L.-.7.....L..-.-..|...-..J...|...F.J|......||....7.......#|..|..F..--..7.J..#...#...J...J.-J......F.J..#.|...-.#.....-....
F..7.J...J..|...JF.-.7..-.-..JF.#.............J.7#..#......7|...7...|..--.F...JL.L.....#|...#F.#F..-...--..F...F.......J....L...L.|..#F7..-J
||||..|.#..#......#..J|.....L.....LJ.|.|...L......#.......FJ..J#...|.....J.-...7..F.LJ.....L......J..-..-..J|..J|.....J...-..|.L-J......-...
|......|.JL.F..F......|#F-....-.-........JL...#.......F.....|#.......|..J....L..J|....L..7.7F..F-.....F-..F..L...-..J..|....|L...#|.|F.-..-.
|..L.......|........7..F..-.L7F-.L..7.7....-.-.7.7F....7.-.|....7|#.J....L-.......#.|..F..|.......-....F....L...F.#.......#.......J...-.-..7
.|L-.F..7...-..--.|...|.-.......L..-........-.-.#.....#...J.7L.FJ....JF7|.-J|#.|.-..|...#||...7|.-....F.#....--.....7..-.-.F...JL...--...-7.
L......7...7..|..........#...F7...F-...JL.7F.F...L-.F...|L.#|.....-J..|......7....7...7.....|#..#..L...F..7F.....-.|......J.....--.F...F...J
....F.-.F...|.....-.-..7L.-.-..-....-.........F..................|..#|.F....F..J.-....|..#.....F..L..L...7...L..-.7..||#F7.7.|F...#..-J...F.
...|...-..JL.#.--..-..-J........|.J..|.--.-.....7.7...|.#.7....J..J.7..|.7.7|#.....|...|F....|L.F...L..-..F.L--.--.|.J.......|..|..J..-J.7..
L.7.F7F.-...-.J.7F..7F...F.|F.-J...-......7.JF7.|..LJ....J.-.|.......|....|....|F..J...J||L.#......L..-..-........#|..-..7..-.|....F.......|
.-.L.L....JF...||..J..#.J.....F.F....-.7.|.L......F...-.J.....J.7|L.#.||||.L-J|....7.-..J..#..#.JF...-..-.--.7F...F..F.L...F.#..|.-...F7#F..
.7......L.-J..L..J...|...#.J.......L....|....|.-7...J..F.....-.....-.........#.-......-...J....#...L..F.....#L...#...J..#F.|..|....-7....J..
F..FJ.|..F..--.#..L..J..|.-.L...-.|...F7.J.L-.....#|.JL.|L..7.-.|.7.J|.||..7..7....L.-...L.J.7...7..7..L.LJ...#.7.-...7......J|F.7........J#
.....J.-..-.....J..7..#..L..F7#.-....-....|..F.L--.L...#......7...|L..|.||..|.L..J..-.-.7...J.7.F..J.#..#...7L...L7..#.-J...J......#.7.|.|..
...J........-.F7.-..J.....|....-.F.F7..F...|..|...J..J..L...|F......J..|.......-..|..-...|F..#...F....J....J..L.|#.L.......-.J..J.J.J...J.J.
..L.J|.L.-.-..|.J....F7....|.|L.|.L..J..LJ|.LJ..#..|F..........7...|.-..J.JF....-...7..F7.......-J#L.-.7.7..#.....J..JL...-.-......L.F......
.-......-...-..-..........7....J....F.-.F...F.#..||....-J..#..-.L.LJ...#.7.....7F7.#.....L...F.J...-..#....L....J......-...F..7..|.7...7F--.
L.....--.-....-.|......-.-....J.-.JL.F-....7.........7....J....F......-........|....-.F...J#..F...7.....F-7.J.-...|F..L7....|..||.F..L......
.7F.....F...|.7..L.-7.-...7F....F........||..|L.|.F...J.7..|.|...JF7...-.JF-.|F..|.L.....F.#.7.7.J...-7.......F.|........#...J..L...J.-...-7
|....7.......F.F.......-J..|...|.|..F......F.....J.-...J......F.......J.-.....|.J..#.-.....F.L-...LJ...L-J..-..#..|F..|.L.|.-.....F..J.7.F.J
..J.J||.L.L.F.#...7.F....|....L.|.#L..JL....-...-....-..-..|LJ....---.7L....F.....#.7..|......7F...........7.-..|L...|...J....|.F.L....|L...
.F....JL.J...F.-...|..F.J.#F...-.L...-..J....-7...J.J..#.7..F.--..--.-..7..-.L.-...........7|#...J...J.J#.-.|.-.......L.|...7....-.7.....-..
L..........L.....-7.||L..J........F-..-..#|....-..--.........#..F...7.........F...F.-.F...-..7....#.-...-J.....-.J.-.J..L.....L.F.7.....-..|
..7..#..L.....7F...|......L.--.......F.7L...J........|.-.-..F..L...-..F7|L..J..#...7.......F..F....L-..-..JF.L....7...JL...--..#.....J|..#.J
.7..|.7#.7|.L.....7||L.|...#.7.J.-.J..#..7.7.7L.|..#F.L7..F..||.....#|........7......-..J....-.F.7L..-.---..|...7#..-...#....-.F7L.....7L...
F....J|.....F..-......7...J..|L......-..|.J....-.|L.........|...F...-.|F..7.L..|..F........7..F....7......7#.J....L...7....|..#|.....J#....J
..-....L.....-..-.7|...LJL.....7.7....J..F..7#..#...-J#.J.J.JF7......-.|.F...J..J#.LJLJ..F...J.#L.....J.......7.7....|..-.|......L.....LJF..
.-.-.J..J..L-..-.....F-....7....J.L.--.F..L......J.-....F........-..#...|....F.F.FJ..F.J#...7....|..J.-.L-7.7..#.J||..#..#..-.F.|.-...J...F.
.---...-.F...F.....7....|...F.-....-..J.--...-..F-..7.-.....7##L......||.FJ.J.#.......F.--.#......|..7.7..J#...-.-...-....|.#..L.|......L...
F....7F.J..J.....--....F.|.L.....F---...F.J..-7......L.|.7....#..|...J....-..L....F..7....|.-...|...7....-...L........-.FJ...F..#L..F.-..-..
.7|...J......|..L.-.JL..#.J....-.....J...F.-...-....|.J.|.....-.L.F...J.|F.7..F....-.|#....L..7|......7...--....#..|L.........7L..7L.#..#..#
F....7...|..7..-.F.-...|....L7..-...F...J.-...F.|....L...#.|L7..--..7#.J....F..7.7.....JLJ.......|..LJ...7F.-...F.#.--....F-.#..|...7.......
....F..F...|.J.7....-.-..L.F..J..L-J.....-.F.|.L..7....|......J...#.L...||..L.......J.L.7..LJ.-7...L..7L...F.L-..|.-....-.........F.|.F.7...
.7.|.7...|..#..L.-.F......-....|....|..|....#.J....7.J|...|..F........F....J...7.|.....#.........|L........|.-.-..|....|F.7L7||.|..L......|.
....#..#L.F...L...F.F.|..F.F.7|.7..L....F.|..F.|..7....|....F.L...-..#|.J...|.......|...7F7F.-.L....F.F.F..J..#..F...F.|.#........L.#..L.#..
...|..#..7L.-..-7...|#....|......#..7..|...7|.......#....J.J........#..L.....J|.-.F7.|FJ....F....F.-........JL..L.......L.7F..-.L....7.F...#
#...J...F....7F..|.J.-J.-..#...7.7L.....-.....F....-.|.||...7.J..|||.......-........J......7.7..L.F-.-..-.-...F..-J.7.J|..|....J...7|.......
.......JL7L.7............7..J.|.|..J|....7|..7L..7.FJ...|.-7...F7...L..-..F.J.7F..L.7.#.7||L..F-.#..--.-....#..|.-.#.J..|...7L..J...JF-.....
....F........L.L.F7|...-..|..|.|.-.7..-.-..L7..--.....7.....L......|.J.....7.-.........J.....7.....#..#...7...F.....-....#...7....J....#|.-.
#....F.#L-.F-.-.-...L.-..7.#|...#.7......7L...7.....|..#F.|.7.-J..F...L-..FJ....-....L...LJ.7|.JF........J.--......-..|.F7.|F..7.F.|........
..-....-....F.--.-.F....7.....||....-.-.-......L.F....-7...#....-...-........-...JF7L...7..-.|L..||.7..7....F.-..7...-.......F-..J....F-..7#
|...--J..F.|......L..JLJ..FJ.|..L.-.....7#||.F..J..7....F.L.F7.--.|......|..L.7...|..#...L.....7F..#..#..LJ|....|..-...-.-..7...F.L..|.#....
.|.7....|....-.|#.--7..........L.-..J.|..-.LJ....|..JL-..7....#..|..#...J....#|..J.7..|.#..-J..|.7..-...#...JL.F.L..F.L.-...|F.....-..L.....
||....J|.JL.L.F.......#..F.F.-..7..--...F...--.F..JF.-..#.|F......FJ...|.J..........FJ.......LJ.-.|...7L-.L-...JF.7....-.J.....-.J..-..7||..
L..........-.L...F.-.J..L......|.J#....F.#|.....F.-.#.-7....7FJ.|..#L.7....JLJF..-.|..JFJF7....7....-......-.....F.F7L....-.|L...-.F-.|....|
..J.F7F.L.-.....F.....J.-....F7.#.......F..JL-.7.F.F.L7.L........|L..#....F....#F-.JF.F......J#....7..-.#F.-J#..#L7....-.-....F.......|.|...
L-....||..#L...F.F.F7F.7....7.....L-.JF..L......|.|.|..|...J.|..J...J.J.J...J.L.......J#..J.J..7..-.|..-.....-.-...|.L....F.7..L.L.||...|...
...-J|.....7L.L.#.-...#....|.JL.L-........J||..JL....|...........JL-...L..#....-..F.7...|....L7..-...|..-..F7...J...|...7..F..-...7.|.JLJ#|.
.......F..7L...-.-..--.7#..........J|.-..-.......7F.J||.7.7F....J....F..-J.J..L.-......L.|...F..7..|F.|...-..L-7.7LJL.|..LJ.-JF.--.L......J.
.J.J.7F...J..-..-.-...7....J.7F.--.......F7..L..|..#........-.......7|....J..|.-..|.......F.|..-........--..|...........|F.....#........J...
#.7.7..#..-.#..F..7..-...|..#..#...-.|.|...J#..J..F..-7.J.......|..|...7L...7.|..#...-.L...7.J..#F.F..-...-J..L-.F--..|....L---..F..7.....7#
...|.#..#..#.....J....-.......7..F.7....F..F.L-...........J.-7|..L..-....#.7.......7........F..|..|...F.F....F.....7F.....|....F-..-..-.F.L.
L..J............F.L..-.J....|..L..F..J.J....L..#|.7|.|...L.........#.7.F....|..F-J....7.F.L..#..L....F.L...-..7.F..|..-..F.|.||....F.7......
.....-..-...#F...L.F.....LJ...7..7.......L.L..|.......7|.FJL.7FJ.F7.....7|.7......J.F..L...|L....J.......J..7#....J.|..-..7....7F-..#.|.L...
....J..-.-.|..L-....7..|.7..-....J#FJ.|L..J.7..L.|.7.7......F.L....L.|.....|..|F.|.J.|L......--.L.F..7.|..L.L..L.....|...7.......-.........7
.-.-.J..7...J...--.-.L..#..F..L.L..J.....|.J|.L...||F.|.|F7..-.|.J.FJ...L7......F...J...|L7.|...F..7..J......-...J.7.......--.JL..-.J.L.....
.7F.F..#......L...7...-...7..7....F.|#|.#....L.|.|...#...|..7.....|..#.|.....|.|.#|...|......L...7#....#..-7....L....L.F.L...-.-.-...L..LJ..
F.....-.-..7.-.......-.F.7.-..||.|..........L.J.|..|L.F...|F.L.F.|.F.......F....L....F...J..|FJ.....F...J..|.7.|.-.F....|..F....-...J.-...LJ
L...J...7....F.L..7.-..J#|..-...JL...|L.J.L-.7.J.L...J.LJ...#.J...L.#.7.L.....FJ.J.J..#.L..F...#.7....7L..J...|.|.J..J.|..L....L.--....--...
.......-.L.L.....F.........F..|#.....|.-....7|....F-..J.7.|L7....L.........F.....F...|.J......|.-....7.....|.L.....L..L..-....|F-...LJ....J|
.L.LJ.....7..F7L...7L--.--J......L....J..F.|.|..FJ..F......7..7FJ...L7..F.|.-.FJ#..F...7|..|.L..-7.L...J.7..J......F...7.7.J.....7#.7...J..|
L.....F.J|..L............-.-J..J....F..J#...||.......L..J..L7....|..7..|.|.F-....-...L7........#...-.--....#....7.......#...||..7..#..L..J..
.7.||L.F...7..-...-.L.L.F.....L-.|...|L..L.F.|.L.J|...7.....JL.7|..-.|..|.......L..|...L..-J.7....7.......-..F.-.FJ.#|.-.J........L..--.-.|.
|...|....-..L..........F.|.F....-.........#.7.......F..#|L.|..F..L...J...#.J.FJ...J...L..|..|.7.L...#LJ..7..7.-...F.F...F..#.JL.#L.-........
...7...JL.7L..|FJ...--..#L....-7.7|..||.7..7...F..7L..7....|..|FJ...L...L..7...|.F.7...7.....#....|..7..7.L....F.L.#L....#..#..#..7..#..F..7
|.J.-....#...7...|F.....7..--..........#.F................F...|..J.-.J....F..7..||#.....J|..|.-..L.F7..F.|..L...#.7..J.|...L..L7....L.|..LJ.
...7F7.7..J.#.|.J..7.#L-..7..F-.|..|L-..|..|.L..J.7..-...#.....|....F7.L.#..F..|...J|.|.....J.-.....|.....L....J......|.F7...F..-JL..J......
#.J......F.L....-J#.|....7....F..-........|...L..J.-.-.L-.||..|...#||...7.-J|....-...L..F...7F.J...|.|L-.|....F.|....J...|..L......-J..-.|L7
#..J........|#.....J.....L-...J..F.|...L.#......|.7..F7..J....L-.#.....7.|............#...F-..-.F.......#|..L-.L.L..F...|.7..#|L-....JF.....
...7|..-.|..|...7F7...--J....-.|L.#...-...J|..J#L.|....L..||.J..J...J|..|L.L..J...|F.L.......F.......LJL......-...|..|...#..J.....-....|.-.7
..||..|......L.....J#..--..-.......J....#.7|...-.-....J.7|||..J..JF.F..|.......J.7..F.-J..J.....FJ..7.....-.-..-...|..L-7.J..L.....7.JFJF...
#L.LJ|..7.F.-.-...#..#F...J..7..F.|..F.L.7...J..7..|.7.......L..-..#.7..7FJL....J....#...L....J...-.J.7|.7.7..F..7.......|.....F7F..-.....J#
..-...|..|L-..7.-......7F...F..L.....|..F..J...7.J..#.|.-..||F.F..L.F..F......7...|.-.|....#.|..-.....|.J|.......|.7|.||...F.......F...--...
|...F..L.......F.--..L-....#....7.7......#F..LJ...J|...J.J.J..#|.7.JL.|.7|.F...F.......J.|#........|...F....J.....7..||.||L.|FJ...|...J..-..
..#|..L.|F.L..7....-J...J.|.-....#.....|.7.....F-...L.......--....|..L.F..L...|.||||..#....L...J.|...|..||....7..F..|........L.7..|F....-.|.
|...|..J..F..J...--..J|.#..L....-.|.|...-.#F..J....F.J..F.F...L.7.......7....|......F.-..7....L.J..L..7.J.F..-....7...J.JF.L-....7...J......
.|.7.......|F......J.....F....7....|.7...7F..7.-..-.F.|L.|..J..-...-7..#LJ.-..|...J..7....F.#F...J..7#.L..|.L..|...|L.........L--.||..-....7
..#...7...|..-..L.-.J.7.J|......-7|...F...L.|...........#.L...L...L....#....J|.7|.F.#..L.L.#...J.7.7..|.JL...........F...FJL.........F.F...J
.-.--..-.-..#.--.---.#....F..-...J.JL.|.|..J.|.7....|....|...L.FJ..J.....F.....|...#.7......L...J....|..-.....-.--.7L.|.#....-.7..|F....7|..
..-..-..-..|...........|.......L...F.|....F.J.|.F.L..F.FJ.......--..|.#....|.7...||....|.-.L.....J.....F.F.|..-.--7..#.J..L.-.......LJ.F...J
|..--.-..-..JF.F..-..7F.|...|...F7..|..#...F7.|..F7.....#L7.7.|F...J....-.L.#.L7#|.L.L..#.J..7F.F..|.|..|...|......7....JF...FJ.F.|..#.J#.L.
.|.7.7..F.F.7.#..7...|.#L.L..|..J.-..#..J.J|...|||..|LJF...|....#...L.|L.L.F.J.............J#..|.#.....J|.-.|.7.7.#.-J..7L.......#.......L..
L.#.....|L.#.......|..L........-.7..7.J...#L.FJ...F.....|......|........L.....J#..J..|L7.7...F..L..FJ.F..........L.....-..-..J.......-.7L...
..-.-.|...-.F..-.F...L.|.7F..|..7....L..F-.....7F...F..J.7.F..L..F.#L-..#|L-J....F..|..|.......7.......F7.|..-.#.-..|.......#...-J....7..|..
.7...-..J.........-.#...#L..7.L..F....L..........F.|....7...|.7......-7#.....7F-........|#..-...L-..|F.....F-.L.-......#|..L......7....#|.||
..|F-.....J.JF.F...L..7...-..............#..|.F7..#.J#.J..||.-..7...L..-.........-...|...7...|.7......F..-......F-.F.||...-.|.F.7F.#|.......
|.....-..J.-....|....#.|.F..F...|L.F.#.7..F-....#....#...-....#....-.....L..FJ|...7|.|..F..|.......L.|.#..F.J.|...#......J.....7......7|.||.
.....-.....FJ.....|.#.J.L....|....L..--..J..7..L..L..........J.J.-..J.|#.........J.....J..|..7..F.....|.-....|......L.#.L.L..7F....J.J...|..
F.....F.|.|..|..|......|.-....L....F....L7.||.|F...F..F.|.L.-...L.7..J..JL.-....7.-..-J.7|.F7.F..||..7...F....|..F7..|......|..7..-...7.J.|.
....#......#...J.....#......#....#....#...........L...........#..............#..................J......#....#.......L....#....-......-......
"""
}
