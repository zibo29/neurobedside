import Foundation
import XCTest
@testable import NeuroCore

/// The five official example cases for the 2019 revision:
/// Kirshblum S, Schmidt Read M, Rupp R. Spinal Cord. 2022;60(1):11-17. doi:10.1038/s41393-021-00648-y (CC BY 4.0),
/// plus an exhaustive check of untested (NT) values.
final class ISNCSCI2019CasesTests: XCTestCase {
    private static let columns = ["sensory R", "sensory L", "motor R", "motor L", "NLI", "AIS", "sensory ZPP R", "sensory ZPP L", "motor ZPP R", "motor ZPP L"]

    private func answers(_ r: ISNCSCI.Result) -> [String] {
        let levels = [r.sensoryLevel[.right], r.sensoryLevel[.left], r.motorLevel[.right], r.motorLevel[.left], r.nli, r.ais?.rawValue]
        let zones = [r.sensoryZPP[.right], r.sensoryZPP[.left], r.motorZPP[.right], r.motorZPP[.left]]
        return levels.map { $0 == "INT" ? "S4-5" : $0 ?? "ND" } + zones.map { $0 ?? "NA" }
    }

    // MARK: Committee cases (ISNCSCI 2019)

    private func row(_ s: String, _ levels: [String], _ side: ISNCSCI.Side) -> [String: Int] {
        precondition(s.count == levels.count)
        return Dictionary(uniqueKeysWithValues: zip(levels, s).compactMap { l, c in Int(String(c)).map { (ISNCSCIPayload.key(side, l), $0) } })
    }
    private func form(vac: Bool, dap: Bool, r: (String, String, String), l: (String, String, String)) -> ISNCSCIPayload {
        var p = ISNCSCIPayload()
        p.vac = vac; p.dap = dap
        for (side, v) in [(ISNCSCI.Side.right, r), (.left, l)] {
            p.motor.merge(row(v.0, ISNCSCI.keyMuscles, side)) { a, _ in a }
            p.lightTouch.merge(row(v.1, ISNCSCI.dermatomes, side)) { a, _ in a }
            p.pinPrick.merge(row(v.2, ISNCSCI.dermatomes, side)) { a, _ in a }
        }
        return p
    }
    private let normal = String(repeating: "2", count: 28)

    /// K1: old fracture, left L5 = 1 for a non-SCI reason, counted as normal. 9 of 18 muscles ≥ 3 → D.
    func testCommitteeCase1() {
        let half = "2222" + String(repeating: "1", count: 24)
        var p = form(vac: true, dap: true, r: ("5221012012", half, half), l: ("5554355515", normal, normal))
        XCTAssertEqual(p.result.nli, "C5")
        XCTAssertEqual(p.result.uems[.left]! + p.result.lems[.left]!, 43)
        XCTAssertEqual(p.result.ais, .c)          // without the clinical assumption
        p.setTag(.normal, .motor, .left, "L5")    // as classified by the committee: AIS D*, sum still 43
        XCTAssertEqual(p.result.text(.ais), "D*")
        XCTAssertEqual(p.result.text(.nli), "C5")
        XCTAssertEqual(p.result.uems[.left]! + p.result.lems[.left]!, 43)
        p.setTag(.notNormal, .motor, .left, "L5") // any grade 1–4 possible: AIS ND*
        XCTAssertEqual(p.result.text(.ais), "ND*")
    }
    /// K2: thoracic level; the motor ZPP does not follow the sensory ZPP.
    func testCommitteeCase2() {
        let right = "2222222222222121000000000000"
        let left = "2222222222222100000000000000"
        let p = form(vac: false, dap: false, r: ("5555500000", right, right), l: ("5555500000", left, left))
        XCTAssertEqual(p.result.lightTouch, [.right: 30, .left: 27])
        XCTAssertEqual(answers(p.result), ["T6", "T6", "T6", "T6", "T6", "A", "T9", "T7", "T6", "T6"])
    }
    /// K3: walking, but no sacral sparing → complete.
    func testCommitteeCase3() {
        let right = "2222222222222222222000000000"
        let p = form(vac: false, dap: false, r: ("5555555402", right, right),
                     l: ("5555555533", "2222222222222222222222001100", "2222222222222222222222000000"))
        XCTAssertEqual(p.result.lightTouch, [.right: 38, .left: 46])
        XCTAssertEqual(p.result.pinPrick, [.right: 38, .left: 44])
        let r = answers(p.result)
        XCTAssertEqual(r[4], "T12")
        XCTAssertEqual(Array(r[5...]), ["A", "T12", "S2", "S1", "S1"])
    }
    /// K4: voluntary right hip adduction (non-key, L2) makes it AIS C and is then the motor ZPP.
    func testCommitteeCase4() {
        let right = "2222222220000000000000000000", left = "2222222220000000000000000001"
        var p = form(vac: false, dap: true, r: ("5555500000", right, right), l: ("5555500000", left, left))
        XCTAssertEqual(p.result.ais, .b)
        p.nonKeyLevel = ["R": "L2"]
        XCTAssertEqual(answers(p.result), ["T2", "T2", "T2", "T2", "T2", "C", "NA", "NA", "L2", "T2"])
        // Not used to determine AIS C: the motor ZPP stays on the key muscles.
        p.motor["R.S1"] = 1; p.nonKeyLevel = ["R": "T4"]
        XCTAssertEqual(p.result.motorZPP, [.right: "S1", .left: "T2"])
        p.motor["R.S1"] = 0
        p.dap = false; p.lightTouch["L.S4-5"] = 0; p.pinPrick["L.S4-5"] = 0; p.nonKeyLevel = ["R": "L2"]
        XCTAssertEqual(p.result.ais, .a)
        XCTAssertEqual(p.result.motorZPP, [.right: "T2", .left: "T2"])
    }
    /// K5: right forearm amputation. NT → undetermined; counted as normal → T6.
    func testCommitteeCase5() {
        let sens = "2222222222222100000000000000"
        let amputated = "2222---" + sens.dropFirst(7)
        var p = form(vac: false, dap: false, r: ("5-5--00000", amputated, amputated), l: ("5555500000", sens, sens))
        XCTAssertNil(p.result.nli)
        XCTAssertNil(p.result.lightTouch[.right])
        XCTAssertEqual(p.result.ais, .a)
        for l in ["C6", "C7", "C8"] { p.setTag(.normal, .lightTouch, .right, l); p.setTag(.normal, .pinPrick, .right, l) }
        for l in ["C6", "C8", "T1"] { p.setTag(.normal, .motor, .right, l) }
        let fields: [ISNCSCI.Field] = [.sensoryLevel(.right), .motorLevel(.right), .sensoryLevel(.left), .motorLevel(.left), .nli, .ais]
        XCTAssertEqual(fields.map { p.result.text($0) }, ["T6*", "T6*", "T6", "T6", "T6*", "A"])
        XCTAssertNil(p.result.lightTouch[.right])   // still not tested: no sum
        XCTAssertEqual(p.taggedScores.count, 9)
    }
    /// Tags: not on normal scores, dropped when the score becomes normal, kept by the quick fills, saved and reopened.
    func testTagRules() throws {
        var p = ISNCSCIPayload()
        p.set(1, .motor, .left, "L5"); p.setTag(.normal, .motor, .left, "L5")
        p.setTag(.notNormal, .pinPrick, .right, "C6")                       // NT*
        p.fillNormal(through: "S4-5"); p.fillAbsent(below: "C4")
        XCTAssertEqual(p.m(.left, "L5"), 1)
        XCTAssertNil(p.pp(.right, "C6"))
        XCTAssertEqual(p.taggedScores.map(\.id), ["PP.R.C6", "M.L.L5"])
        XCTAssertEqual(try JSONDecoder().decode(ISNCSCIPayload.self, from: JSONEncoder().encode(p)), p)
        p.set(5, .motor, .left, "L5"); p.setTag(.normal, .motor, .left, "C5")
        XCTAssertEqual(p.taggedScores.map(\.id), ["PP.R.C6"])
        XCTAssertEqual(try JSONDecoder().decode(ISNCSCIPayload.self, from: Data(#"{"motor":{"R.C5":4},"notes":"x"}"#.utf8)).motor, ["R.C5": 4])
    }
    /// Random forms with 1–3 untested or "*" (not normal) values: whatever the app states must hold for every value those boxes could have.
    func testStatedResultsHoldForEveryPossibleValue() {
        struct LCG: RandomNumberGenerator {
            var s: UInt64
            mutating func next() -> UInt64 { s = s &* 6364136223846793005 &+ 1442695040888963407; return s ^ (s >> 29) }
        }
        var g = LCG(s: 20261218), stated = 0
        typealias Box = (path: WritableKeyPath<ISNCSCIPayload, [String: Int]>, key: String, top: Int)
        let boxes: [Box] = ISNCSCI.Side.allCases.flatMap { s -> [Box] in
            ISNCSCI.keyMuscles.map { (\.motor, ISNCSCIPayload.key(s, $0), 5) }
                + ISNCSCI.dermatomes.flatMap { l -> [Box] in [(\.lightTouch, ISNCSCIPayload.key(s, l), 2), (\.pinPrick, ISNCSCIPayload.key(s, l), 2)] }
        }
        for _ in 0..<1500 {
            var p = ISNCSCIPayload()
            p.vac = Bool.random(using: &g); p.dap = Bool.random(using: &g)
            for s in ISNCSCI.Side.allCases {
                let lesion = Int.random(in: 1...30, using: &g)      // normal above, mostly impaired below
                for b in boxes where b.key.hasPrefix(s.rawValue) {
                    let i = ISNCSCI.index(String(b.key.dropFirst(2)))
                    p[keyPath: b.path][b.key] = i < lesion ? b.top : (Int.random(in: 0...2, using: &g) == 0 ? Int.random(in: 0...b.top, using: &g) : 0)
                }
            }
            let nt = (0..<Int.random(in: 1...3, using: &g)).map { _ in boxes.randomElement(using: &g)! }
            // Each box is untested, NT* or an examined grade*, the last two "not normal": grades from the examined one to below normal.
            var possible: [ClosedRange<Int>] = []
            for (n, b) in nt.enumerated() {
                let first = !nt[..<n].contains { $0.path == b.path && $0.key == b.key }
                guard first else { possible.append(possible[nt.firstIndex { $0.path == b.path && $0.key == b.key }!]); continue }
                let kind = Int.random(in: 0...2, using: &g)
                let v = kind == 2 ? Int.random(in: 0..<b.top, using: &g) : nil
                p[keyPath: b.path][b.key] = v
                let score: ISNCSCI.Score = b.path == \.motor ? .motor : (b.path == \.lightTouch ? .lightTouch : .pinPrick)
                if kind > 0 { p.nonSCI["\(score.rawValue).\(b.key)"] = .notNormal }
                possible.append((v ?? 0)...(kind == 0 ? b.top : b.top - 1))
            }
            let got = answers(p.result)
            var full = [p]
            full[0].nonSCI = [:]
            for (b, values) in zip(nt, possible) { full = full.flatMap { q in values.map { v in var c = q; c[keyPath: b.path][b.key] = v; return c } } }
            let all = full.map { answers($0.result) }
            for i in got.indices where got[i] != "ND" {
                stated += 1
                XCTAssertTrue(all.allSatisfy { $0[i] == got[i] || (i == 5 && $0[i] == "ND") }, "\(Self.columns[i]) \(got[i]) not certain, NT \(nt.map(\.key))")
            }
        }
        XCTAssertGreaterThan(stated, 10_000)
    }
}
