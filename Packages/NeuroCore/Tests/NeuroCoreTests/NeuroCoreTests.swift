import XCTest
@testable import NeuroCore

final class GCSTests: XCTestCase {
    func testTotalRequiresAllComponents() {
        XCTAssertEqual(GCS.total(eye: 4, verbal: 5, motor: 6), 15)
        XCTAssertNil(GCS.total(eye: 3, verbal: nil, motor: 5))
        XCTAssertEqual(GCS.notation(eye: 3, verbal: nil, motor: 5), "E3 VNT M5")
    }
    func testGCSP() {
        XCTAssertEqual(GCS.gcsP(total: 3, pupils: .bothUnreactive), 1)
        XCTAssertEqual(GCS.gcsP(total: 15, pupils: .bothReact), 15)
    }
}

final class FOURTests: XCTestCase {
    func testRange() {
        XCTAssertEqual(FOUR.total(e: 4, m: 4, b: 4, r: 4), 16)
        XCTAssertEqual(FOUR.total(e: 0, m: 0, b: 0, r: 0), 0)
        for item in FOUR.items { XCTAssertEqual(item.options.count, 5) }
    }
}

final class ClassifierTests: XCTestCase {
    private func session(_ pairs: [(FastItem, FastItemResult)], arousal: ArousalObservation = .spontaneous) -> FastSession {
        var s = FastSession()
        for (i, r) in pairs { s.results[i.id] = r }
        s.arousal = arousal
        return s
    }
    private var allCoreAbsent: [(FastItem, FastItemResult)] { CRSRFast.coreItems.map { ($0, .absent) } }

    func testStopRuleOnFirstPresentItem() {
        let s = session([(CRSRFast.commandFollowing, .present)])
        XCTAssertTrue(s.stopRuleReached)
        let c = DoCClassifier.classify(session: s, confounders: [])
        XCTAssertEqual(c.fastConscious, true)
        XCTAssertEqual(c.category, .mcsPlus)
    }
    func testMCSMinus() {
        let s = session([(CRSRFast.commandFollowing, .absent), (CRSRFast.visual, .present)])
        XCTAssertEqual(DoCClassifier.classify(session: s, confounders: []).category, .mcsMinus)
    }
    func testEmergence() {
        let s = session([(CRSRFast.commandFollowing, .present), (CRSRFast.functionalObjectUse, .present)])
        XCTAssertEqual(DoCClassifier.classify(session: s, confounders: []).category, .emerged)
    }
    func testVSUWSvsComa() {
        XCTAssertEqual(DoCClassifier.classify(session: session(allCoreAbsent, arousal: .withStimulation), confounders: []).category, .vsUws)
        XCTAssertEqual(DoCClassifier.classify(session: session(allCoreAbsent, arousal: .never), confounders: []).category, .coma)
    }
    func testConfoundedNeverCalledUnconscious() {
        let c = DoCClassifier.classify(session: session(allCoreAbsent), confounders: [.psychoactiveNotLifted])
        XCTAssertEqual(c.category, .indeterminateConfounded)
        XCTAssertEqual(c.fastConscious, false)
    }
    func testIncomplete() {
        let s = session([(CRSRFast.commandFollowing, .absent)])
        XCTAssertEqual(DoCClassifier.classify(session: s, confounders: []).category, .incomplete)
    }
    func testAllReferencesResolve() {
        var ids = Set<String>()
        for i in CRSRFast.allItems { ids.formUnion(i.guide.referenceIDs) }
        for i in GCS.items + FOUR.items { ids.formUnion(i.guide.referenceIDs) }
        for c in DoCCategory.allCases { ids.formUnion(c.referenceIDs) }
        for id in ids { XCTAssertNotNil(Bibliography.reference(id), "Missing reference \(id)") }
    }
    func testPayloadRoundTrip() throws {
        var p = CRSRFastPayload()
        p.session.results[CRSRFast.visual.id] = .present
        p.confounders = [.intubation]
        let data = try JSONEncoder().encode(p)
        XCTAssertEqual(try JSONDecoder().decode(CRSRFastPayload.self, from: data), p)
    }
}
