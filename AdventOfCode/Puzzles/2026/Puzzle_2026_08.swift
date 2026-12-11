//
//  Puzzle_2026_08.swift
//  AdventOfCode
//
//  Created by Brian Prescott on 12/4/26.
//  Copyright © 2026 Wave 39 LLC. All rights reserved.
//

import Foundation

public class Puzzle_2026_08: PuzzleBaseClass {
    public func solve() {
        let part1 = solvePart1()
        print("Part 1 solution: \(part1)")

        let part2 = solvePart2()
        print("Part 2 solution: \(part2)")
    }

    public func solvePart1() -> String {
        solvePart1(str: Puzzle_Input.final)
    }

    public func solvePart2() -> String {
        solvePart2(str: Puzzle_Input.final)
    }

    private func solvePart1(str: String) -> String {
        let arr = str.parseIntoStringArray()
        let seed = arr[0].parseIntoStringArray(separator: " ")[1]
        let start = Int(arr[1].parseIntoStringArray(separator: " ")[2])!
        let length = Int(arr[2].parseIntoStringArray(separator: " ")[2])!

        var password = seed
        var step = 1
        print(password)
        while password.count < start + length {
            let substr = password[(step - 1)...(step - 1 + step - 1)].reversed()
            password += substr
            print(password)
            step += 1
        }

        return String(password[(start - 1)...(start - 1 + length - 1)])
    }

    func letter(at position: Int, seed: [Character]) -> Character {
        let s = seed.count
        var p = position

        while p > s {
            // Step N appends N letters, so the string is s + N(N+1)/2 long after step N.
            // Find the step N whose appended block contains position p.
            var n = Int((Double(8 * (p - s) + 1).squareRoot() - 1) / 2)   // estimate
            while s + n * (n + 1) / 2 < p { n += 1 }                      // fix rounding either way
            while n > 1 && s + (n - 1) * n / 2 >= p { n -= 1 }

            let lengthBeforeStep = s + (n - 1) * n / 2
            let k = p - lengthBeforeStep        // 1...n, index inside the appended block

            // The block is letters n ... 2n-1 reversed, so index k came from position 2n - k.
            p = 2 * n - k
        }
        return seed[p - 1]
    }

    func password(seed: String, start: Int, length: Int) -> String {
        let chars = Array(seed)
        return String((0..<length).map { letter(at: start + $0, seed: chars) })
    }

    private func solvePart2(str: String) -> String {
        let arr = str.parseIntoStringArray()
        let seed = arr[0].parseIntoStringArray(separator: " ")[1]
        let start = Int(arr[1].parseIntoStringArray(separator: " ")[2])!
        let length = Int(arr[2].parseIntoStringArray(separator: " ")[2])!

        return password(seed: seed, start: 100_000_000_000_000 + start, length: length)
    }
}

private class Puzzle_Input: NSObject {
    static let test = """
Seed: abcde
Password start: 60
Password length: 8
"""

    static let final = """
Seed: wfcvhqpj
Password start: 1673
Password length: 16
"""
}
