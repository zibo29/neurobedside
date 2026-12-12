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

final class PathologyTests: XCTestCase {
    func testNIHSSStructure() {
        XCTAssertEqual(NIHSS.items.count, 15)
        let maxTotal = NIHSS.items.map { $0.options.compactMap(\.score).max()! }.reduce(0, +)
        XCTAssertEqual(maxTotal, 42)
    }
    func testNIHSSTotalExcludesUN() {
        var p = NIHSSPayload()
        for i in NIHSS.items { p.scores[i.id] = .some(1) }
        p.scores["nihss.10"] = .some(nil)
        XCTAssertEqual(p.total, 14)
    }
    func testICHScore() {
        var i = ICHScoreInput()
        i.gcs = 4; i.volumeML = 30; i.intraventricular = true; i.infratentorial = true; i.age = 80
        XCTAssertEqual(i.score, 6)
        i = ICHScoreInput(); i.gcs = 13
        XCTAssertEqual(i.score, 0)
        i.gcs = 12; XCTAssertEqual(i.gcsPoints, 1)
        XCTAssertEqual(ICHScoreInput.abc2(a: 4, b: 3, c: 5), 30)
        XCTAssertEqual(ICHScoreInput.cFromSlices(full: 6, half: 2, thicknessMM: 5), 3.5)
        XCTAssertEqual(ICHScoreInput.cFromSlices(full: 4, half: 0, thicknessMM: 10), 4)
        XCTAssertNil(ICHScoreInput.cFromSlices(full: 0, half: 0, thicknessMM: 5))
    }
    func testPathologyReferencesResolve() {
        for i in NIHSS.items { for r in i.guide.referenceIDs { XCTAssertNotNil(Bibliography.reference(r)) } }
        for m in ModuleRegistry.modules { for r in m.referenceIDs { XCTAssertNotNil(Bibliography.reference(r)) } }
    }
}

final class SedationPostAnoxicTests: XCTestCase {
    func testCAMICU() {
        var c = CAMICUInput()
        c.rass = -4
        XCTAssertEqual(c.result, .unableToAssess)
        c.rass = -1; c.acuteChangeOrFluctuation = true; c.attentionErrors = 5
        XCTAssertEqual(c.result, .positive)          // F1 + F2 + F3 (RASS != 0)
        c.rass = 0; c.thinkingErrors = 1
        XCTAssertEqual(c.result, .negative)          // F3 absent, F4 not met
        c.thinkingErrors = 2
        XCTAssertEqual(c.result, .positive)
        c.attentionErrors = 2
        XCTAssertEqual(c.result, .negative)          // F2 absent
    }
    func testPostAnoxicAlgorithm() {
        var p = PostAnoxicPayload()
        p.confoundersExcluded = true; p.hoursSinceROSC = 72; p.gcsMotor = 2
        XCTAssertEqual(p.outcome, .indeterminate)
        p.unfavourable = [.bilateralAbsentN20, .highNSE]
        XCTAssertEqual(p.outcome, .poorVeryLikely)
        p.unfavourable = [.highNSE]; p.favourable = [.lowNSE]
        XCTAssertEqual(p.outcome, .goodLikely)
        p.hoursSinceROSC = 48
        XCTAssertEqual(p.outcome, .notEligible)
        p.hoursSinceROSC = 96; p.gcsMotor = 6
        XCTAssertEqual(p.outcome, .notEligible)
    }
    func testPostAnoxicTimeWindows() {
        typealias U = PostAnoxic.Unfavourable
        XCTAssertFalse(U.noPupillaryAndCornealReflexes.isAvailable(hoursSinceROSC: 36))
        XCTAssertTrue(U.bilateralAbsentN20.isAvailable(hoursSinceROSC: 24))
        XCTAssertFalse(U.suppressedEEG.isAvailable(hoursSinceROSC: 12))
        XCTAssertFalse(U.highNSE.isAvailable(hoursSinceROSC: 36))
        XCTAssertTrue(U.statusMyoclonus.isAvailable(hoursSinceROSC: 0))
        XCTAssertTrue(U.diffuseAnoxicInjuryImaging.isAvailable(hoursSinceROSC: 0))
        XCTAssertFalse(PostAnoxic.Favourable.noDiffusionChangesMRI.isAvailable(hoursSinceROSC: 36))
        var p = PostAnoxicPayload()
        p.hoursSinceROSC = 36
        p.unfavourable = [.noPupillaryAndCornealReflexes, .bilateralAbsentN20]
        XCTAssertEqual(p.countedUnfavourable, [.bilateralAbsentN20])
    }
    func testPostAnoxicGCSMotorSignFollowsGCSMotor() {
        var p = PostAnoxicPayload()
        p.confoundersExcluded = true
        p.favourable = [.gcsMotor4or5]   // stored tick that contradicts M1
        XCTAssertEqual(p.countedFavourable, [])
        XCTAssertEqual(p.outcome, .indeterminate)
        p.favourable = []
        for m in [4, 5] {
            p.gcsMotor = m
            XCTAssertEqual(p.countedFavourable, [.gcsMotor4or5])
            XCTAssertEqual(p.outcome, .goodLikely)
        }
        for m in [3, 6] { p.gcsMotor = m; XCTAssertEqual(p.countedFavourable, []) }
    }
    func testNewReferencesResolve() {
        for id in ["sessler2002", "ely2001", "nolan2025"] { XCTAssertNotNil(Bibliography.reference(id)) }
    }
}

final class FastTrialsTests: XCTestCase {
    func testCommandThreeOfFour() {
        var p = CRSRFastPayload()
        p.trials.command[1] = [.correct, .correct, .noResponse, .correct]
        p.applyTrials()
        XCTAssertEqual(p.session.result(for: CRSRFast.commandFollowing), .present)
        XCTAssertEqual(p.classification.category, .mcsPlus)
    }
    func testCommandAbsentOnlyWhenAllTrialsDone() {
        var p = CRSRFastPayload()
        p.trials.command[0] = [.correct, .correct, .noResponse, .noResponse]
        p.applyTrials()
        XCTAssertEqual(p.session.result(for: CRSRFast.commandFollowing), .notTested)
        p.trials.command[1] = [.noResponse, .noResponse, .noResponse, .incorrect]
        p.applyTrials()
        XCTAssertEqual(p.session.result(for: CRSRFast.commandFollowing), .absent)
    }
    func testVisualTwoPursuits() {
        var t = FastTrials()
        t.visual[0] = .pursuit; t.visual[5] = .pursuit
        XCTAssertEqual(t.derived(CRSRFast.visual), .present)
    }
    func testAutomaticEpisodesAndExplicitAbsent() {
        var p = CRSRFastPayload()
        p.session.results[CRSRFast.automaticMotor.id] = .absent
        p.applyTrials()
        XCTAssertEqual(p.session.result(for: CRSRFast.automaticMotor), .absent)
        p.trials.automaticEpisodes = 2
        p.applyTrials()
        XCTAssertEqual(p.session.result(for: CRSRFast.automaticMotor), .present)
    }
    func testIntentionalCommunicationNeedsClappingControl() {
        var t = FastTrials()
        t.communication = [.incorrect, .correct, .noResponse, .noResponse, .noResponse, .noResponse]
        XCTAssertEqual(t.derived(CRSRFast.intentionalCommunication), .absent)
        t.moreThanAfterClapping = true
        XCTAssertEqual(t.derived(CRSRFast.intentionalCommunication), .present)
        XCTAssertEqual(t.derived(CRSRFast.functionalCommunication), .absent)
    }
    func testBaselineSetsArousal() {
        var p = CRSRFastPayload()
        p.baseline.eyeOpening = .withStimulation
        p.applyTrials()
        XCTAssertEqual(p.session.arousal, .withStimulation)
    }
    func testItalianResourcesPresent() {
        XCTAssertNotNil(Bundle.module.path(forResource: "Localizable", ofType: "strings", inDirectory: nil, forLocalization: "it"))
    }
}

final class PayloadCompatibilityTests: XCTestCase {
    func testOldCRSRFastRecordStillDecodes() throws {
        // A record saved before tap-to-score trials existed (no baseline/trials/posture/rass keys).
        let old = #"{"session":{"results":{},"arousal":"notRecorded","baselineCompleted":true},"confounders":["fever"],"restingPosture":{},"spontaneousBehaviours":{},"medications":"","arousalFacilitationCount":1,"cmd":"notAssessed","notes":""}"#
        let p = try JSONDecoder().decode(CRSRFastPayload.self, from: Data(old.utf8))
        XCTAssertEqual(p.arousalFacilitationCount, 1)
        XCTAssertTrue(p.confounders.contains(.fever))
        XCTAssertEqual(p.trials, FastTrials())
        XCTAssertNil(p.rass)
    }

    func testRoundTrip() throws {
        var p = CRSRFastPayload()
        p.trials.command[0] = [.correct, .correct, .correct, .noResponse]
        p.rass = -2
        p.applyTrials()
        let back = try JSONDecoder().decode(CRSRFastPayload.self, from: JSONEncoder().encode(p))
        XCTAssertEqual(back, p)
        XCTAssertEqual(back.session.result(for: CRSRFast.commandFollowing), .present)
    }
}

final class UsabilityTipsTests: XCTestCase {
    func testWordLogCountsDistinctWords() {
        var t = FastTrials()
        t.wordLog = ["Down", "down "]
        XCTAssertNil(t.derived(CRSRFast.intelligibleExpression))
        t.wordLog.append("green")
        XCTAssertEqual(t.derived(CRSRFast.intelligibleExpression), .present)
    }

    func testAFPLocalizationCountsLikeACorrectTrial() {
        var t = FastTrials()
        t.localization = [.correct, .noResponse, .none, .none]
        XCTAssertNil(t.derived(CRSRFast.localization))
        t.afpLocalizations = 1
        XCTAssertEqual(t.derived(CRSRFast.localization), .present)
    }

    func testObjectUseNeuromuscularIsUnableToTest() {
        var t = FastTrials()
        t.objectUseNeuromuscular = true
        XCTAssertEqual(t.derived(CRSRFast.functionalObjectUse), .unableToTest)
    }

    func testCommandTypeClashAndCommunicationGate() {
        var t = FastTrials()
        t.commandTypes = [.eye, .eye]
        XCTAssertTrue(t.commandTypesClash)
        t.commandTypes = [.eye, .oral]
        XCTAssertFalse(t.commandTypesClash)
        XCTAssertFalse(t.communicationGateOpen)
        t.command[1] = [.correct, .correct, .correct, .none]
        XCTAssertTrue(t.communicationGateOpen)
    }

    func testOldTrialsStillDecode() throws {
        let old = #"{"command":[["none","none","none","none"],["none","none","none","none"]],"commandNames":["",""],"visual":["none","none","none","none","none","none","none","none"],"automaticEpisodes":0,"localization":["none","none","none","none"],"intelligibleWords":2,"objectUse":["none","none","none","none"],"communication":["none","none","none","none","none","none"],"moreThanAfterClapping":false}"#
        let t = try JSONDecoder().decode(FastTrials.self, from: Data(old.utf8))
        XCTAssertEqual(t.derived(CRSRFast.intelligibleExpression), .present)
        XCTAssertEqual(t.communicationSet, .visual)
    }
}

final class UIFeedbackTests: XCTestCase {
    func testOnlyOneUnitIsShown() {
        XCTAssertTrue(Units.usesUS(Locale(identifier: "en_US")))
        XCTAssertFalse(Units.usesUS(Locale(identifier: "it_IT")))
        XCTAssertFalse(Units.usesUS(Locale(identifier: "en_IT")))
        XCTAssertEqual(Units.feverThreshold(us: true), "99 °F")
        XCTAssertFalse(Units.feverThreshold(us: false).contains("F"))
        let label = Confounder.fever.label
        XCTAssertNotEqual(label.contains("°C"), label.contains("°F"))
        XCTAssertFalse(label.contains("%@"))
    }

    func testDrugChipsToggleInsideFreeText() {
        let drug = ICUDrug.names[0], other = ICUDrug.names[1]
        var s = ICUDrug.toggle(drug, in: "")
        XCTAssertTrue(ICUDrug.contains(drug, in: s))
        s = ICUDrug.toggle(other, in: s + " 1,5 mg/kg/h")
        XCTAssertTrue(ICUDrug.contains(drug, in: s))
        s = ICUDrug.toggle(drug, in: s)
        XCTAssertEqual(s, other)
        XCTAssertEqual(ICUDrug.toggle(other, in: "Aspirin; " + other), "Aspirin")
    }

    func testCAMICUTestsAreRecordedOnlyWhenDecided() {
        XCTAssertNil(CAMICU.recordedErrors(1, finished: false, limit: 2))
        XCTAssertEqual(CAMICU.recordedErrors(3, finished: false, limit: 2), 3)
        XCTAssertEqual(CAMICU.recordedErrors(0, finished: true, limit: 2), 0)
        XCTAssertEqual(CAMICU.attentionLetters.joined(), "SAVEAHAART")
        XCTAssertEqual(CAMICU.thinkingQuestions.count, 4)
    }
}
