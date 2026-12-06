//
//  Puzzle_2026_02.swift
//  AdventOfCode
//
//  Created by Brian Prescott on 12/4/26.
//  Copyright © 2026 Wave 39 LLC. All rights reserved.
//

import Foundation

public class Puzzle_2026_02: PuzzleBaseClass {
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

    // red (r), orange (o), yellow (y), green (g), blue (b), and violet (v)
    let charMap: [Character: Int] = ["r": 0, "o": 1, "y": 2, "g": 3, "b": 4, "v": 5]
    private func getIndex(_ char: Character) -> Int {
        charMap[char] ?? 0
    }

    private func solvePart1(str: String) -> Int {
        var currentPosition = 0
        var distance = 0
        for c in str {
            let nextPosition = getIndex(c)
            var travel = nextPosition - currentPosition
            if travel < 1 {
                travel += 6
            }

            distance += travel
            currentPosition = nextPosition
        }

        return distance
    }

    let charSequence: [Character] = [ "r", "o", "y", "g", "b", "v" ]
    private func getFurthestLetters(_ letter: Character) -> [Character] {
        let originalIndex = charSequence.firstIndex(of: letter) ?? 0
        var letterArr: [Character] = [ letter ]
        for idx in 1...5 {
            var idx2 = originalIndex - idx
            if idx2 < 0 {
                idx2 += 6
            }

            letterArr.append(charSequence[idx2])
        }

        return letterArr
    }

    private func distanceBetween(from: Character, to: Character) -> Int {
        let fromPosition = getIndex(from)
        let toPosition = getIndex(to)
        var travel = toPosition - fromPosition
        if travel < 1 {
            travel += 6
        }

        return travel
    }

    private func solvePart2(str: String) -> Int {
        var counts = Dictionary(str.map { ($0, 1) }, uniquingKeysWith: +)
        var currentPosition: Character = "r"
        var distance = 0
        while counts.count > 0 {
            let letters = getFurthestLetters(currentPosition)
            let pos1 = letters.first { counts[$0] != nil }
            distance += distanceBetween(from: currentPosition, to: pos1!)
            distance += (counts[pos1!]! - 1) * 6
            counts[pos1!] = nil
            currentPosition = pos1!
        }

        return distance
    }
}

private class Puzzle_Input: NSObject {
    static let test = """
roygbvroygbvroygbv
"""

    static let final = """
bobbvyororrybbyyyyvvbrobrborrbrybvbbryryrobbryvboyvyrbrbvbyryvvrrbrrybbryryyobrrvrvrbrbyoybbrryoroyvvyyyvyyyyyybyrrrbyvroryyybyyybbybyovyvyyryrrobryvryryyyrryrooyoborvyvrvryrrrryrbrrrybryvrrryryborvrvyvryobryrroroyrryoobvyborybryyoybryoybyrororbyorrbroybbrvybryyyoryryoyrroyorvryoyvyroorrrrobrvvrobvbryyobrobbryyybrrvybrrryryybovorrbryorbrorobbrbbyoybvooyvrvrbyobrrybyyoybrrvryvobborvbrbbybvryrbbrryyyorvoyorbrbyybbyrrbyobybvvobbbrorrbvvrrybbyobvvyvoybyyryorboyybrroorrbrrrbbyvbyrrbobybryvorryoyrrvrryrrrrbbvvryyrrvybbbyybbrbyyvoyyobryybvoyyyrbyvorryyrybvbbyyovyyyoovrobrbyooryybybbrbyryrbbrybyyvyyrrbrbbbbbybyrbroyyyobyrrrbvrbrrvvbboyrbyyrvbovrrrvryyrryybryyorrvyborbbyoyoyyyrvrryyybbyrvvorybryyvbobrbyyrrybybvobbyyryoyyybbyooryrovrrvbvvrovoybyvybyryyyvyrbyyyrobrbbyrybybboyyyrryovoyybrrrroyoyoybryybryrryrrborrrvvrbobrybrvrvvyyrrvobyryyyryborryyvybobryybvrbvvyyorrryvyybrobyyyryrbbrybrbbyrryybryrrvbroryyorrryyyoyvbovoybyvbryvbyvybbrbyrborrbbvryvorrbybbrvorbbyrrovrroybyrob
"""
}
