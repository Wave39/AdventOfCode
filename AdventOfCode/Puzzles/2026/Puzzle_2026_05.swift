//
//  Puzzle_2026_05.swift
//  AdventOfCode
//
//  Created by Brian Prescott on 12/4/26.
//  Copyright © 2026 Wave 39 LLC. All rights reserved.
//

import Foundation

public class Puzzle_2026_05: PuzzleBaseClass {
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

    func combinations(of items: [String], upTo maxCount: Int = 3) -> [[String]] {
        var results: [[String]] = []
        var current: [String] = []

        func build(start: Int) {
            if !current.isEmpty { results.append(current) }
            guard current.count < maxCount else { return }

            for i in start..<items.count {
                current.append(items[i])
                build(start: 0)
                current.removeLast()
            }
        }

        build(start: 0)
        return results
    }

    private func getNextDisplay(originalDisplay: String, keyPress: String) -> String {
        let key = String(keyPress.dropFirst().dropLast())
        let newDisplay: String
        if key == "oct" {
            newDisplay = String(Int(originalDisplay)!, radix: 8)
        } else if key == "bksp" {
            if originalDisplay.count == 1 {
                newDisplay = "0"
            } else {
                newDisplay = String(originalDisplay.dropLast())
            }
        } else if key.hasPrefix("/") {
            newDisplay = String(Int(originalDisplay)! / Int(String(key.last!))!)
        } else if key.hasPrefix("*") {
            newDisplay = String(Int(originalDisplay)! * Int(String(key.last!))!)
        } else if key.contains("->") {
            let from = String(key.first!)
            let to = String(key.last!)
            newDisplay = originalDisplay.replacingOccurrences(of: from, with: to)
        } else {
            if originalDisplay == "0" {
                newDisplay = key
            } else {
                newDisplay = originalDisplay + key
            }
        }

        return newDisplay
    }

    private func solvePart1(str: String) -> Int {
        let arr = str.parseIntoStringArray(separator: " ")
        let sequences = combinations(of: arr)
        var resultSet: Set<Int> = Set()
        for sequence in sequences {
            var display = "0"
            for keyPress in sequence {
                display = getNextDisplay(originalDisplay: display, keyPress: keyPress)
            }

            resultSet.insert(Int(display)!)
        }

        return resultSet.reduce(0, +)
    }

    private func solvePart2(str: String) -> Int {
        let keyArray = str.parseIntoStringArray(separator: " ")
        var displayDict: Dictionary<Int, [String]> = [ : ]

        // set up the initial display array from the single digit keys
        for key in keyArray {
            if key.count == 3 {
                displayDict[Int(key.dropFirst().dropLast())!] = keyArray
            }
        }

        while let key = displayDict.first(where: { !$0.value.isEmpty })?.key {
            for keyPress in displayDict[key]! {
                let display = Int(getNextDisplay(originalDisplay: String(key), keyPress: keyPress))!
                if display > 0 && display < 10000 && displayDict[display] == nil {
                    displayDict[display] = keyArray
                }
            }

            displayDict[key] = []
        }

        return displayDict.keys.reduce(0, +)
    }
}

private class Puzzle_Input: NSObject {
    static let test = """
[9] [*9] [/2] [1->9] [oct] [bksp]
"""

    static let final = """
[0->7] [/2] [1] [*8] [1->9] [oct] [*7] [bksp] [3]
"""
}
