//
//  AdventOfCode2026Tests.swift
//  AdventOfCode
//
//  Created by Brian Prescott on 12/4/26.
//  Copyright © 2026 Wave 39 LLC. All rights reserved.
//

import XCTest

final class AdventOfCode2026Tests: XCTestCase {
    public func test2026day01() {
        let part1 = Puzzle_2026_01().solvePart1()
        XCTAssertEqual(part1, 225_441_216)
        let part2 = Puzzle_2026_01().solvePart2()
        XCTAssertEqual(part2, 62_025_920)
    }

    public func test2026day02() {
        let part1 = Puzzle_2026_02().solvePart1()
        XCTAssertEqual(part1, 3_568)
        let part2 = Puzzle_2026_02().solvePart2()
        XCTAssertEqual(part2, 5_845)
    }

    public func test2026day03() {
        let part1 = Puzzle_2026_03().solvePart1()
        XCTAssertEqual(part1, 275)
        let part2 = Puzzle_2026_03().solvePart2()
        XCTAssertEqual(part2, 906)
    }

    public func test2026day04() {
        let part1 = Puzzle_2026_04().solvePart1()
        XCTAssertEqual(part1, 8_048)
        let part2 = Puzzle_2026_04().solvePart2()
        XCTAssertEqual(part2, 1_846)
    }

    public func test2026day05() {
        let part1 = Puzzle_2026_05().solvePart1()
        XCTAssertEqual(part1, 14_502)
        let part2 = Puzzle_2026_05().solvePart2()
        XCTAssertEqual(part2, 41_934_935)
    }

    public func test2026day06() {
        let part1 = Puzzle_2026_06().solvePart1()
        XCTAssertEqual(part1, 1_480)
        let part2 = Puzzle_2026_06().solvePart2()
        XCTAssertEqual(part2, "38,37")
    }

    public func test2026day07() {
        let part1 = Puzzle_2026_07().solvePart1()
        XCTAssertEqual(part1, "10475,11012")
        let part2 = Puzzle_2026_07().solvePart2()
        XCTAssertEqual(part2, "14327,13754")
    }

    public func test2026day08() {
        let part1 = Puzzle_2026_08().solvePart1()
        XCTAssertEqual(part1, "hfcwjvcpqhvwjpqh")
        let part2 = Puzzle_2026_08().solvePart2()
        XCTAssertEqual(part2, "cwjppcvhfcwjhqhf")
    }

    public func test2026day09() {
        let part1 = Puzzle_2026_09().solvePart1()
        XCTAssertEqual(part1, 8_033_657_479)
        let part2 = Puzzle_2026_09().solvePart2()
        XCTAssertEqual(part2, 8_730_964_912)
    }

    public func test2026day10() {
        let part1 = Puzzle_2026_10().solvePart1()
        XCTAssertEqual(part1, 41_844_940_800)
        let part2 = Puzzle_2026_10().solvePart2()
        XCTAssertEqual(part2, 837_496_800)
    }

    public func test2026day11() {
        let part1 = Puzzle_2026_11().solvePart1()
        XCTAssertEqual(part1, 17_278_216)
        let part2 = Puzzle_2026_11().solvePart2()
        XCTAssertEqual(part2, 129_567_849_907_352)
    }

    public func test2026day12() {
        let part1 = Puzzle_2026_12().solvePart1()
        XCTAssertEqual(part1, 992_837_375_367_356)
    }

}
