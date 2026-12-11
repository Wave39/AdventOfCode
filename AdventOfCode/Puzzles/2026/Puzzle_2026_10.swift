//
//  Puzzle_2026_10.swift
//  AdventOfCode
//
//  Created by Brian Prescott on 12/4/26.
//  Copyright © 2026 Wave 39 LLC. All rights reserved.
//

import Foundation

public class Puzzle_2026_10: PuzzleBaseClass {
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

    private func solvePart1(str: String) -> Int {
        let mazes = str.parseIntoStringArray(separator: "\n\n")
        var product = 1
        for maze in mazes {
            let labyrinth = maze.parseIntoCharacterMatrix()
            let robots = labyrinth.findInstancesOf("@")
            var moves = 0
            for robot in robots {
                moves += labyrinth.shortestSteps(from: robot, to: "S")!
            }

            product *= moves
        }

        return product
    }

    private func solvePart2(str: String) -> Int {
        let mazes = str.parseIntoStringArray(separator: "\n\n")
        var product = 1
        for maze in mazes {
            let labyrinth = maze.parseIntoCharacterMatrix()
            product *= fewestBroadcastInstructions(labyrinth)!
        }

        return product
    }

    /// One robot's walled-off area, reduced to a lookup table.
    /// Cells are numbered in the order they are discovered, so the robot always starts in cell 0.
    private struct Chamber: Hashable {
        /// next[cell][direction] is the cell the robot ends up in; itself if a crystal blocks the move.
        var next: [[Int]] = []
        var isShelter: [Bool] = []
        var cellCount: Int { next.count }
    }

    private func buildChambers(_ labyrinth: CharacterGrid) -> [Chamber] {
        var chambers: [Chamber] = []
        var claimed: Set<Point2D> = []
        for robot in labyrinth.findInstancesOf("@") {
            // The search treats robots as independent, which only holds if they can never meet.
            precondition(!claimed.contains(robot), "Two robots share a chamber")

            var cells = [robot]
            var indexOf = [robot: 0]
            var head = 0
            while head < cells.count {
                let cell = cells[head]
                head += 1
                for direction in CompassDirection.orthogonal {
                    let neighbor = cell.moved(to: direction)
                    if labyrinth.pointIsValid(neighbor) && labyrinth.characterAtPoint(neighbor) != "#" && indexOf[neighbor] == nil {
                        indexOf[neighbor] = cells.count
                        cells.append(neighbor)
                    }
                }
            }

            var chamber = Chamber()
            for cell in cells {
                chamber.next.append(CompassDirection.orthogonal.map { indexOf[cell.moved(to: $0)] ?? indexOf[cell]! })
                chamber.isShelter.append(labyrinth.characterAtPoint(cell) == "S")
            }

            claimed.formUnion(cells)

            // Robots in identically-shaped chambers always move in lockstep, so one of them is enough.
            if !chambers.contains(chamber) {
                chambers.append(chamber)
            }
        }

        return chambers
    }

    /// Exact number of broadcast instructions needed to shelter just these two robots, from every pair of cells
    /// (indexed by cellA * b.cellCount + cellB; -1 if impossible). Found by searching backward from the shelters.
    private func pairDistances(_ a: Chamber, _ b: Chamber) -> [Int] {
        func predecessors(_ chamber: Chamber) -> [[[Int]]] {
            var retval = [[[Int]]](repeating: [[Int]](repeating: [], count: chamber.cellCount), count: 4)
            for cell in 0..<chamber.cellCount {
                for direction in 0..<4 {
                    retval[direction][chamber.next[cell][direction]].append(cell)
                }
            }

            return retval
        }

        let predecessorsA = predecessors(a)
        let predecessorsB = predecessors(b)
        var distances = [Int](repeating: -1, count: a.cellCount * b.cellCount)
        var queue: [Int] = []
        for cellA in 0..<a.cellCount where a.isShelter[cellA] {
            for cellB in 0..<b.cellCount where b.isShelter[cellB] {
                distances[cellA * b.cellCount + cellB] = 0
                queue.append(cellA * b.cellCount + cellB)
            }
        }

        var head = 0
        while head < queue.count {
            let state = queue[head]
            head += 1
            let cellA = state / b.cellCount
            let cellB = state % b.cellCount
            for direction in 0..<4 {
                for previousA in predecessorsA[direction][cellA] {
                    for previousB in predecessorsB[direction][cellB] {
                        let previous = previousA * b.cellCount + previousB
                        if distances[previous] < 0 {
                            distances[previous] = distances[state] + 1
                            queue.append(previous)
                        }
                    }
                }
            }
        }

        return distances
    }

    /// A* over the positions of every robot at once. Each instruction moves all robots together.
    /// The estimate of remaining instructions is the worst pair of robots, which can never overestimate.
    private func fewestBroadcastInstructions(_ labyrinth: CharacterGrid) -> Int? {
        let chambers = buildChambers(labyrinth)
        let count = chambers.count
        if count == 0 {
            return 0
        }

        var pairTables: [(a: Int, b: Int, distances: [Int])] = []
        if count == 1 {
            pairTables.append((0, 0, pairDistances(chambers[0], chambers[0])))
        }

        for a in 0..<count {
            for b in (a + 1)..<count {
                pairTables.append((a, b, pairDistances(chambers[a], chambers[b])))
            }
        }

        func estimate(_ state: [Int]) -> Int? {
            var worst = 0
            for table in pairTables {
                let distance = table.distances[state[table.a] * chambers[table.b].cellCount + state[table.b]]
                if distance < 0 {
                    return nil
                }

                worst = max(worst, distance)
            }

            return worst
        }

        let start = [Int](repeating: 0, count: count)
        guard let startEstimate = estimate(start) else {
            return nil
        }

        // Every instruction costs 1, so the open list is just an array of stacks indexed by (steps so far + estimate).
        var buckets: [[(state: [Int], steps: Int)]] = []
        func push(_ state: [Int], _ steps: Int, _ priority: Int) {
            while buckets.count <= priority {
                buckets.append([])
            }

            buckets[priority].append((state, steps))
        }

        var bestSteps = [start: 0]
        push(start, 0, startEstimate)
        var priority = 0
        while priority < buckets.count {
            guard let (state, steps) = buckets[priority].popLast() else {
                priority += 1
                continue
            }

            if bestSteps[state]! < steps {
                continue
            }

            if (0..<count).allSatisfy({ chambers[$0].isShelter[state[$0]] }) {
                return steps
            }

            for direction in 0..<4 {
                let nextState = (0..<count).map { chambers[$0].next[state[$0]][direction] }
                if nextState == state {
                    continue
                }

                if let known = bestSteps[nextState], known <= steps + 1 {
                    continue
                }

                guard let remaining = estimate(nextState) else {
                    continue
                }

                bestSteps[nextState] = steps + 1
                push(nextState, steps + 1, steps + 1 + remaining)
            }
        }

        return nil
    }
}

private class Puzzle_Input: NSObject {
    static let test = """
###################
#@#...#@....#@....#
#.#.#.#.###.#.#####
#...#.#.#.#.#.#...#
#.#####.#.#.#.#.#.#
#....S#...#S#...#S#
###################

#########################
#@..#.#@....#@..#.#@....#
#.###.#.#####.#.#.#####.#
#.....#.#...#.#.#.#.#...#
#####.#.#.###.###.#.#.###
#....S#....S#....S#....S#
#########################

#########################
#@..#...#@....#.#@......#
#.#.#.#.#.#####.#.#.#####
#.#...#.#.#.....#.#.....#
#.#######.#.###.#.#####.#
#...#...#.#...#.#.#...#.#
#.#.#.###.###.#.#.###.#.#
#.#....S#.....#S#...#..S#
#########################
"""

    static let final = """
#################################
#@......#@....#.#@......#@....#.#
#.#.#####.#####.#.#####.#.###.#.#
#.#.....#.#...#.#.....#.#...#.#.#
#.#####.#.#.#.#.#######.###.###.#
#...#...#.#.#...#...#...#.#.#...#
#####.#.#.#.#####.###.###.#.###.#
#.....#S#......S#......S#......S#
#################################

#########################################################################
#@#...#@....#@..#.#@....#@#...#@....#@..#.#@#...#@#...#@....#@#.#.#@#.#.#
#.#.#.#.#####.###.#.###.#.#.#.#.###.#.#.#.#.#.###.###.#.###.#.#.#.#.#.#.#
#...#.#.#...#.....#.#...#...#.#.#.#.#.#.#.#.#...#...#.#.#.#.#...#.#.#...#
#.###.#.#.#######.#.#.#.#####.#.#.#.###.#.#.###.#.###.###.#.#.###.#.###.#
#...#S#....S#....S#.#.#S#....S#...#S#....S#....S#....S#....S#....S#....S#
#########################################################################

#########################################
#@....#.#@#.#...#@#.....#@......#@..#...#
#.###.#.#.#.#.###.###.#.#.#.###.###.#.###
#...#...#...#...#...#.#.#.#.#...#...#...#
#######.#.#####.###.###.#.#.###.#.#####.#
#...#...#.......#...#...#.#...#.#.#...#.#
#.#.#.#########.#.###.#.#.###.#.#.#.#.#.#
#.#....S#......S#.....#S#...#.#S#...#..S#
#########################################

#################################################
#@..#...........#@........#...#.#@..............#
#.#.#.#######.#.#.#####.#####.#.#.#.#############
#.#.#...#.....#.#.#...#.#...#...#.#.#.......#...#
#.#####.#.#####.#.#.#.#.#.#.###.#.#.#.#####.#.#.#
#...#...#.#.#...#.#.#.#.#.#.....#.#...#...#...#.#
#.#.#.###.#.#.###.#.#.###.#######.#####.#.#####.#
#.#...#...#.#...#...#.#...#.....#.....#.#.....#.#
#######.###.###.#.###.#.#######.###.###.#####.#.#
#.......#.....#.#...#.#.#.....#.#...#...#...#.#.#
#.###########.#.###.#.#.#.#.#.#.#.###.###.###.#.#
#.#...........#.#.#.#...#.#.#...#.#...#...#...#.#
#.#######.###.#.#.#.#######.###.###.###.#.#####.#
#.....#...#...#.#.#.#.......#.#.#...#...#...#...#
#.###.#.#######.#.#.#.#######.#.#.#######.#.#.#.#
#.#...#........S#.....#........S#.........#...#S#
#################################################

#################################################################################################
#@..........#.........................#.........#@........#...#...................#.......#.....#
#.#########.#########.###.#############.#.#####.#.#####.#####.#######.###########.#.#####.#.###.#
#...#.....#.....#...#.#...#.............#...#...#...#...#...#.......#...#...#...#...#...#...#...#
#.#.#.###.#####.#.#.###.###.#######.#######.#.###.#.#####.#.#######.###.#.#.#.#.#####.#.###.#.#.#
#.#.....#.#...#...#...#...#...#...#...#...#.#...#.#.......#.......#.#...#.#...#.#.....#...#.#.#.#
#######.#.#.#.#######.#.#.###.#.#.###.###.#.#####.#############.###.#.#########.#.#######.#.#.###
#.....#.#.#.#.#.......#.#.#...#.#...#.....#.#...#.......#.....#.#...#.......#...#...#...#.#.#...#
#.###.###.###.#.#######.#.#.###.###.#####.#.#.#.#######.#.###.#.#.#########.#.#.###.###.#.#####.#
#.#.#...#...#.#.....#...#...#...#...#...#.#...#.#.....#.#.#.#.#...#.#.........#...#...#.#...#...#
#.#.###.###.#.#####.#########.###.#####.#.#####.#.#####.#.#.#.#####.#.###############.#.###.#.#.#
#.#...#.....#.....#.......#...#.#.....#.....#...#.....#.#...#.............#...........#...#...#.#
#.#.###########.#########.#.###.#####.#.#####.#.#.###.#.###.###########.###.#############.#####.#
#.#...#.......#.......#.#...#.....#...#.#.....#.#...#...#.#...#.......#.#...#.....#.....#...#.#.#
#.#.#.#.#.###.#.#.###.#.#####.#####.###.#.#########.#####.#.###.#####.#.#.#####.#.#.###.#.#.#.#.#
#.#.#...#.#...#.#.#.....#.....#.....#...#.#.....#.#.#...#...#...#.....#.#.....#.#...#.#.#.#.#.#.#
#.#.#####.###.###.#####.#.#.#.#.#####.###.#.###.#.#.###.#.###.###.###########.#.#####.#.#.#.#.#.#
#.#.....#...#...#.....#.#.#.#.#.#.....#.#.#...#.#.#...#.....#...#...#.........#.#.........#...#.#
#.#####.###.###.#.###.#.###.###.#.#####.#.###.#.#.###.#####.###.###.###.#######.#.#############.#
#...#.....#.#.#.#...#.#.....#...#.....#.#...#.#.#...#.....#.#...#...#...#.#.....#.....#.....#...#
###.#######.#.#.#####.#####.#.#######.#.#.###.#.#.#.#####.#.#.###.###.###.#.###.#####.#.###.#.###
#...#...#...#...#.....#.#...#.#...#...#.#.....#.#.#.....#.#.#.#.#.....#...#.#.#.....#.#.#.#...#.#
#.#.#.#.#.#####.#.#####.#.###.###.#.###.#######.#.###.###.###.#.#######.###.#.#####.#.#.#.#####.#
#.#.#.#.#.....#...#.......#...#...#.#.........#.#.#...#...#...#.#.......#...#.....#.#.#.#.#.....#
#.###.#.#####.#########.###.###.###.###.###.###.#.#####.###.###.#.###.#.#.###.#####.#.#.#.#.###.#
#...#.#...#...#.......#.#.#.#.........#...#...#.#.....#...#.#...#.#.#.#.#...#.....#.#.#.#.#.#...#
#.#.#.###.#.#.#.#####.#.#.#.#########.#######.#.#.###.###.#.###.#.#.#.#####.#####.#.###.#.#.#.###
#.#.....#.#.#.#.#...#.#...#...#.....#.......#.#.#...#...#...#...#...#.....#.......#.....#.#.#...#
#########.#.###.#.###.#.#####.#.###.#######.#.#.###.#.#######.#####.###.#########.#######.#.###.#
#...#...#.#...#.#...#.#.#.....#.#.#...#.#.....#.#...#.........#.....#.#.........#.......#.....#.#
#.#.#.#.#.#.#.#.###.#.###.#####.#.###.#.#.#####.#.#######.#####.#####.#####.###########.#######.#
#.#.#.#...#.#.#...#.#...#...#...#...#.#.....#...#...#.#...#.....#.....#...#.............#.....#.#
#.#.#.#####.#.###.#.###.###.###.#.#.#.#.#####.#.###.#.#.###.#######.#.###.###############.###.#.#
#.#...#.....#.#...#...#...#.#...#.#...#.#...#.#.#.#...#.#...#.......#...#.....#.....#.....#.....#
#.#####.#####.#.###.###.###.#.###.#####.#.#.#.#.#.###.#.#.#####.#######.#.#####.###.#.#.#######.#
#.#...#...#...#.....#...#...#.#.......#.#.#...#.#.#...#.#.#.....#.#.....#.........#...#...#...#.#
#.#.#.###.#.#.###.###.#.#.###.#######.###.#####.#.#.###.#.#.#####.#.#####################.#.#.#.#
#.#.#.#...#.#.#...#...#.#...#...#...#.....#...#.#...#.#...#.#.#...#.#.............#.....#.#.#.#.#
#.#.#.#.###.###.###.###.###.#.#.#.#.#########.#.#.###.#####.#.#.#.#.###.#########.#.###.#.#.#.#.#
#...#.#...#.......#.#.....#.#.#...#.#.........#.#.#...#.....#...#...#...#...#.....#.#.#.#...#.#.#
#.###.#####.#######.#.#####.#######.#.#.#####.#.#.#.###.#.###.#######.###.###.#####.#.#.#####.#.#
#...#.....#...#.....#.#...#.......#.#.#.#.....#.#.#.#...#.#.#.#.#.......#...#.......#.#...#...#.#
###.#####.###.#.#####.#.#.#######.#.###.#######.#.#.#.###.#.#.#.#.#####.###.#########.###.#.###.#
#...#...#.#...#.#...#.#.#.......#.#...#...#.....#.#...#...#...#.......#.#...#...........#.#.#...#
#.###.#.#.#####.#.#.###.###.###.#.###.###.#.#####.#####.###.###.#######.#.###.#######.###.#.#####
#...#.#.#.#...#...#...#.#.#...#.#...#...#.#.#...#.......#.#...#.#.....#.#...#.#...#...#...#.....#
###.#.#.#.#.#.###.###.#.#.###.#####.###.#.#.#.#.#########.###.###.###.#.#.#.#.###.#.###.#######.#
#.....#.#...#...#...#.......#...........#.....#S#.................#.....#.#.......#............S#
#################################################################################################
"""
}
