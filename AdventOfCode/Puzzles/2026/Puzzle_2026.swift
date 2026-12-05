//
//  Puzzle_2026.swift
//  AdventOfCode
//
//  Created by Brian Prescott on 12/4/26.
//  Copyright © 2026 Wave 39 LLC. All rights reserved.
//

import Foundation

public class Puzzle_2026 {
    public func solve(puzzleNumber: Int) {
        if puzzleNumber == 1 {
            Puzzle_2026_01().solve()
        } else if puzzleNumber == 2 {
            Puzzle_2026_02().solve()
        } else if puzzleNumber == 3 {
            Puzzle_2026_03().solve()
        } else if puzzleNumber == 4 {
            Puzzle_2026_04().solve()
        } else if puzzleNumber == 5 {
            Puzzle_2026_05().solve()
        } else if puzzleNumber == 6 {
            Puzzle_2026_06().solve()
        } else if puzzleNumber == 7 {
            Puzzle_2026_07().solve()
        } else if puzzleNumber == 8 {
            Puzzle_2026_08().solve()
        } else if puzzleNumber == 9 {
            Puzzle_2026_09().solve()
        } else if puzzleNumber == 10 {
            Puzzle_2026_10().solve()
        } else if puzzleNumber == 11 {
            Puzzle_2026_11().solve()
        } else if puzzleNumber == 12 {
            Puzzle_2026_12().solve()
        } else {
            print("The puzzle number \(puzzleNumber) was not found.")
        }
    }
}

// template for new puzzle classes

public class Puzzle_2026_XX: PuzzleBaseClass {
    public func solve() {
        let part1 = solvePart1()
        print("Part 1 solution: \(part1)")

        let part2 = solvePart2()
        print("Part 2 solution: \(part2)")
    }

    public func solvePart1() -> Int {
        solvePart1(str: Puzzle_Input.test)
    }

    public func solvePart2() -> Int {
        solvePart2(str: Puzzle_Input.test)
    }

    private func solvePart1(str: String) -> Int {
        let arr = str.parseIntoIntArray()
        return arr.count
    }

    private func solvePart2(str: String) -> Int {
        let arr = str.parseIntoIntArray()
        return arr.count
    }
}

private class Puzzle_Input: NSObject {
    static let test = """
Line 1
Line 2
"""

    static let final = """
Line 1
Line 2
"""
}
