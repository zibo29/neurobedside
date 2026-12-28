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
        p.unfavourable = [.bilateralAbsentN20]; p.favourable = [.lowNSE]
        XCTAssertEqual(p.outcome, .goodLikely)
        p.hoursSinceROSC = 48
        XCTAssertEqual(p.outcome, .notEligible)
        p.hoursSinceROSC = 96; p.gcsMotor = 6
        XCTAssertEqual(p.outcome, .notEligible)
    }
    func testPostAnoxicM6ExcludesUnconscious() {
        var p = PostAnoxicPayload()
        XCTAssertTrue(p.isUnconscious)
        p.gcsMotor = 6
        XCTAssertFalse(p.isUnconscious)
        p.gcsMotor = 3                               // a mistaken M6 leaves no trace
        XCTAssertTrue(p.isUnconscious)
    }
    func testPostAnoxicOppositeFindingsExcludeEachOther() {
        XCTAssertEqual(PostAnoxic.Unfavourable.diffuseAnoxicInjuryImaging.opposite, .noDiffusionChangesMRI)
        XCTAssertNil(PostAnoxic.Unfavourable.bilateralAbsentN20.opposite)
        for f in PostAnoxic.Favourable.allCases {
            guard let u = f.opposite else { continue }
            XCTAssertEqual(u.opposite, f)
            var p = PostAnoxicPayload()              // 72 h: every window is open
            p.set(u, true)
            XCTAssertEqual(p.exclusion(of: f), u)
            p.set(f, true)
            XCTAssertEqual(p.countedFavourable, [])
            p.set(u, false)
            XCTAssertNil(p.exclusion(of: f))
            p.set(f, true)
            XCTAssertEqual(p.exclusion(of: u), f)
            p.set(u, true)
            XCTAssertEqual(p.countedUnfavourable, [])
        }
        var p = PostAnoxicPayload()                  // MRI ticked, then hours lowered: the old tick must not come back
        p.set(.noDiffusionChangesMRI, true)
        p.hoursSinceROSC = 24
        p.set(.diffuseAnoxicInjuryImaging, true)
        p.hoursSinceROSC = 72
        XCTAssertEqual(p.countedUnfavourable, [.diffuseAnoxicInjuryImaging])
        XCTAssertEqual(p.countedFavourable, [])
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

final class ModifiedFisherTests: XCTestCase {
    func testGrades() {
        XCTAssertEqual(ModifiedFisher.grade(sah: ModifiedFisher.SAH.none, ivh: false), 0)
        XCTAssertEqual(ModifiedFisher.grade(sah: .thin, ivh: false), 1)
        XCTAssertEqual(ModifiedFisher.grade(sah: .thin, ivh: true), 2)
        XCTAssertEqual(ModifiedFisher.grade(sah: .thick, ivh: false), 3)
        XCTAssertEqual(ModifiedFisher.grade(sah: .thick, ivh: true), 4)
        XCTAssertNil(ModifiedFisher.grade(sah: ModifiedFisher.SAH.none, ivh: true))
        XCTAssertNil(ModifiedFisher.grade(sah: .thick, ivh: nil))
    }
}

final class BrainDeathTests: XCTestCase {
    private func complete(_ region: BrainDeath.Region) -> BrainDeathPayload {
        var p = BrainDeathPayload(protocolChoice: region)
        for c in BrainDeath.prerequisites(region) + BrainDeath.reflexes(region) { p.answers[c.id] = true }
        p.breathingObserved = false
        p.baselinePaCO2 = 40
        p.finalPaCO2 = 65
        p.finalPH = 7.25
        if region == .italy { p.eegSilenceStart = true; p.eegSilenceEnd = true; p.observationHours = 6 }
        return p
    }
    func testInternationalMet() {
        XCTAssertEqual(complete(.international).status, .criteriaMet)
    }
    func testApneaThresholdsDifferByRegion() {
        var p = complete(.international)
        p.finalPH = 7.35                       // ≤ 7.40 is enough in Italy, not internationally
        XCTAssertNotEqual(p.status, .criteriaMet)
        var i = complete(.italy)
        i.finalPH = 7.35
        XCTAssertEqual(i.status, .criteriaMet)
        p.finalPH = 7.25; p.chronicHypercapnia = true; p.baselinePaCO2 = 50   // rise 15 < 20
        XCTAssertNotEqual(p.status, .criteriaMet)
    }
    func testInternationalApneaLimitsFollowAAN2023() {
        var p = complete(.international)
        p.finalPH = 7.30                                    // strictly below 7.30
        XCTAssertEqual(p.apneaTestValid, false)
        p.finalPH = 7.29
        XCTAssertEqual(p.apneaTestValid, true)
        p.baselinePaCO2 = 45; p.finalPaCO2 = 64             // ≥ 60 but a rise of 19, without chronic hypercapnia
        XCTAssertEqual(p.apneaTestValid, false)
        p.finalPaCO2 = 65
        XCTAssertEqual(p.apneaTestValid, true)
        p.baselinePaCO2 = nil
        XCTAssertNil(p.apneaTestValid)
        XCTAssertEqual(p.status, .incomplete([tr("Apnea test: baseline PaCO2")]))
        var i = complete(.italy)                            // the decree: pH 7.40 included, no rise required
        i.baselinePaCO2 = nil; i.finalPaCO2 = 60; i.finalPH = 7.40
        XCTAssertEqual(i.status, .criteriaMet)
    }
    func testChronicHypercapniaWithUnknownUsualPaCO2NeedsAncillaryTest() {
        var p = complete(.international)
        p.chronicHypercapnia = true; p.baselinePaCO2 = 50; p.finalPaCO2 = 72
        XCTAssertEqual(p.status, .incomplete([tr("Apnea test: usual PaCO2 known?")]))
        p.usualPaCO2Known = true
        XCTAssertEqual(p.status, .criteriaMet)
        p.usualPaCO2Known = false
        XCTAssertEqual(p.status, .needsInstrumental([tr("Chronic hypercapnia with unknown usual PaCO2")]))
        p.flowStudyAbsent = true
        XCTAssertEqual(p.status, .criteriaMet)
    }
    func testVAECMONeedsBothSamples() {
        for region in BrainDeath.Region.allCases {
            var p = complete(region)
            p.ecmo = .vv                           // one arterial sample is enough
            XCTAssertEqual(p.status, .criteriaMet)
            p.ecmo = .va
            XCTAssertNil(p.apneaTestValid)
            XCTAssertEqual(p.status, .incomplete([tr("Apnea test: post-oxygenator PaCO2 and pH")]))
            p.postOxyPaCO2 = 62
            XCTAssertNil(p.apneaTestValid)     // pH still missing
            p.postOxyPH = 7.28
            XCTAssertEqual(p.status, .criteriaMet)
            p.postOxyPaCO2 = 54                    // arterial above 60, circuit below: not valid (Ihle 2020)
            XCTAssertEqual(p.apneaTestValid, false)
            XCTAssertNotEqual(p.status, .criteriaMet)
            p.postOxyPaCO2 = 62; p.postOxyPH = 7.45
            XCTAssertEqual(p.apneaTestValid, false)
            p.postOxyPH = 7.28; p.finalPaCO2 = 50  // circuit above, arterial below
            XCTAssertEqual(p.apneaTestValid, false)
            p.finalPaCO2 = nil
            XCTAssertEqual(p.status, .incomplete([tr("Apnea test: final PaCO2 and pH")]))
            p.postOxyPaCO2 = 50                    // one sample below target is already enough
            XCTAssertEqual(p.apneaTestValid, false)
            p.finalPaCO2 = 65; p.ecmo = nil        // ECMO off: second sample ignored
            XCTAssertEqual(p.status, .criteriaMet)
        }
        var h = complete(.international)           // chronic hypercapnia: +20 in both samples
        h.ecmo = .va; h.chronicHypercapnia = true; h.baselinePaCO2 = 50
        h.finalPaCO2 = 72; h.postOxyPaCO2 = 66; h.postOxyPH = 7.2
        XCTAssertEqual(h.apneaTestValid, false)
        h.postOxyPaCO2 = 70
        XCTAssertEqual(h.apneaTestValid, true)
    }
    func testBrainDeathRecordsFromBeforeECMOStillOpen() throws {
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(complete(.italy))) as? [String: Any])
        for k in ["ecmo", "postOxyPaCO2", "postOxyPH", "usualPaCO2Known"] { XCTAssertNil(json[k]); json[k] = nil }
        let old = try JSONDecoder().decode(BrainDeathPayload.self, from: JSONSerialization.data(withJSONObject: json))
        XCTAssertEqual(old, complete(.italy))
        var new = complete(.italy); new.ecmo = .va; new.postOxyPaCO2 = 61; new.postOxyPH = 7.3
        XCTAssertEqual(try JSONDecoder().decode(BrainDeathPayload.self, from: JSONEncoder().encode(new)), new)
    }
    func testBrainDeathGuideReferencesExist() {
        for region in BrainDeath.Region.allCases {
            for id in BrainDeath.flowStudyGuide(region).referenceIDs + ["sady2020", "saritasNakip2022"] {
                XCTAssertNotNil(Bibliography.reference(id), id)
            }
        }
    }
    func testDocumentedFlowIsNeverMet() {
        for region in BrainDeath.Region.allCases {
            var p = complete(region)
            p.flowStudyAbsent = false              // nothing requires the study, but flow is present
            if case .notMet = p.status {} else { XCTFail("expected notMet") }
        }
    }
    func testNotTestableReflexNeedsInstrumentalTest() {
        for region in BrainDeath.Region.allCases {
            var p = complete(region)
            p.answers["rx.corneal"] = nil
            p.notTestable = ["rx.corneal"]
            if case .needsInstrumental = p.status {} else { XCTFail("expected instrumental test") }
            p.flowStudyAbsent = true
            XCTAssertEqual(p.status, .criteriaMet)
        }
    }
    func testComaCannotBeNotTestable() {
        for region in BrainDeath.Region.allCases {
            var p = complete(region)
            p.answers["rx.coma"] = nil
            p.notTestable = ["rx.coma"]
            p.flowStudyAbsent = true
            if case .incomplete = p.status {} else { XCTFail("coma must be assessed") }
        }
    }
    func testReflexTitlesAreNeutral() {
        // The buttons say "Absent / Present", so a title like "No corneal reflex" would be a double negative.
        for region in BrainDeath.Region.allCases {
            for c in BrainDeath.reflexes(region) where c.id != "rx.coma" {
                XCTAssertFalse(c.title.hasPrefix("No "), c.title)
            }
        }
    }
    func testPrerequisiteTitlesAreNeutral() {
        for region in BrainDeath.Region.allCases {
            for c in BrainDeath.prerequisites(region) {
                XCTAssertFalse(c.title.hasPrefix("No "), c.title)
            }
            var p = complete(region)
            p.answers["pre.nmb"] = false             // stored meaning unchanged: false = blockade present
            let title = BrainDeath.prerequisites(region).first { $0.id == "pre.nmb" }!.title
            XCTAssertEqual(p.status, .notReady([trf("Present: %@", title)]))
        }
    }
    func testReflexPresentIsNotMet() {
        var p = complete(.italy)
        p.answers["rx.cough"] = false
        if case .notMet = p.status {} else { XCTFail("expected notMet") }
    }
    func testItalyObservationAndFlowTriggers() {
        var p = complete(.italy)
        p.observationHours = 5
        if case .incomplete = p.status {} else { XCTFail("expected incomplete") }
        p.observationHours = 6
        p.ageUnderOneYear = true
        if case .needsInstrumental = p.status {} else { XCTFail("expected flow study") }
        p.flowStudyAbsent = true
        XCTAssertEqual(p.status, .criteriaMet)
        p.ageUnderOneYear = false
        p.answers["pre.drugs"] = false        // drugs present → flow study, not a stop
        p.flowStudyAbsent = nil
        if case .needsInstrumental = p.status {} else { XCTFail("expected flow study for drugs") }
    }
}

final class ISNCSCITests: XCTestCase {
    func testAllNormalIsIntactE() {
        var p = ISNCSCIPayload()
        p.fillNormal(through: "S4-5")
        p.vac = true; p.dap = true
        let r = p.result
        XCTAssertEqual(r.nli, "INT")
        XCTAssertEqual(r.ais, .e)
        XCTAssertEqual(r.uems[.right], 25)
        XCTAssertEqual(r.lightTouch[.left], 56)
    }
    func testCompleteC6() {
        var p = ISNCSCIPayload()
        p.fillNormal(through: "C5")
        for s in ISNCSCI.Side.allCases {
            p.motor[ISNCSCIPayload.key(s, "C6")] = 3
            p.lightTouch[ISNCSCIPayload.key(s, "C6")] = 2
            p.pinPrick[ISNCSCIPayload.key(s, "C6")] = 2
        }
        p.fillAbsent(below: "C6")
        p.vac = false; p.dap = false
        let r = p.result
        XCTAssertEqual(r.sensoryLevel[.right], "C6")
        XCTAssertEqual(r.motorLevel[.left], "C6")
        XCTAssertEqual(r.nli, "C6")
        XCTAssertEqual(r.complete, true)
        XCTAssertEqual(r.ais, .a)
        XCTAssertEqual(r.motorZPP[.right], "C6")
    }
    /// Worked example 1 of the Catalyst University video (muscles above C7 set to 5, as the app needs them).
    func testWorkedExampleC6Complete() {
        var p = ISNCSCIPayload()
        p.fillNormal(through: "C6")
        p.pinPrick["R.C7"] = 2
        for s in ISNCSCI.Side.allCases {
            p.motor[ISNCSCIPayload.key(s, "C7")] = 5
            p.motor[ISNCSCIPayload.key(s, "C8")] = 3
        }
        p.motor["R.T1"] = 3
        p.motor["L.T1"] = 0
        p.fillAbsent(below: "C6")
        p.vac = false; p.dap = false
        let r = p.result
        XCTAssertEqual(r.sensoryLevel, [.right: "C6", .left: "C6"])
        XCTAssertEqual(r.motorLevel, [.right: "C8", .left: "C8"])
        XCTAssertEqual(r.nli, "C6")
        XCTAssertEqual(r.ais, .a)
        XCTAssertEqual(r.sensoryZPP, [.right: "C7", .left: "C6"])
        XCTAssertEqual(r.motorZPP, [.right: "T1", .left: "C8"])
        XCTAssertEqual(p.enteredCount, ISNCSCIPayload.totalCount)
    }
    func testQuickFillOneSideOnly() {
        var p = ISNCSCIPayload()
        p.fillNormal(through: "T4", sides: [.left])
        p.fillAbsent(below: "T4", sides: [.left])
        XCTAssertEqual(p.sensoryLevel(.left), "T4")
        XCTAssertNil(p.sensoryLevel(.right))
        XCTAssertEqual(p.enteredCount, 66)
    }
    func testEveryLevelHasATip() {
        for l in ISNCSCI.dermatomes { XCTAssertFalse(ISNCSCITips.tip(for: l).isEmpty) }
    }
    func testMotorLevelFollowsSensoryInThoracicRegion() {
        var p = ISNCSCIPayload()
        p.fillNormal(through: "T8")
        p.fillAbsent(below: "T8")
        p.lightTouch[ISNCSCIPayload.key(.right, "S4-5")] = 1   // sacral sparing: sensory incomplete
        p.vac = false; p.dap = false
        let r = p.result
        XCTAssertEqual(r.motorLevel[.right], "T8")
        XCTAssertEqual(r.nli, "T8")
        XCTAssertEqual(r.complete, false)
        XCTAssertEqual(r.ais, .b)
    }
    func testMotorIncompleteCvsD() {
        var p = ISNCSCIPayload()
        p.fillNormal(through: "T12")
        p.fillAbsent(below: "T12")
        p.vac = true; p.dap = true
        for s in ISNCSCI.Side.allCases {
            p.lightTouch[ISNCSCIPayload.key(s, "S4-5")] = 1
            p.pinPrick[ISNCSCIPayload.key(s, "S4-5")] = 1
        }
        // 10 key muscles below T12: 4 with grade ≥ 3 → C
        for k in ["L2", "L3"] { for s in ISNCSCI.Side.allCases { p.motor[ISNCSCIPayload.key(s, k)] = 3 } }
        XCTAssertEqual(p.result.ais, .c)
        // 5 of 10 → D (half or more)
        p.motor[ISNCSCIPayload.key(.right, "L4")] = 4
        XCTAssertEqual(p.result.ais, .d)
    }
    /// T8, sensory incomplete: an untested VAC or key muscle could turn B into C/D.
    func testUntestedMotorFunctionIsNotB() {
        var p = ISNCSCIPayload()
        p.fillNormal(through: "T8"); p.fillAbsent(below: "T8")
        p.dap = true
        XCTAssertNil(p.result.ais)
        p.vac = false
        XCTAssertEqual(p.result.ais, .b)
        p.motor[ISNCSCIPayload.key(.right, "L4")] = nil
        p.nonKeyLevel = ["R": "none", "L": "none"]
        XCTAssertNil(p.result.ais)
    }
    func testZPPNotDeterminableWhenUntested() {
        var p = ISNCSCIPayload()
        p.fillNormal(through: "C6"); p.fillAbsent(below: "C6")
        p.dap = false
        XCTAssertEqual(p.result.motorZPP[.right], "ND")          // VAC not tested
        p.vac = false
        XCTAssertEqual(p.result.motorZPP[.right], "C6")
        p.motor[ISNCSCIPayload.key(.right, "C8")] = nil
        p.lightTouch[ISNCSCIPayload.key(.right, "T2")] = nil
        XCTAssertEqual(p.result.motorZPP[.right], "ND")
        XCTAssertEqual(p.result.sensoryZPP[.right], "ND")
        XCTAssertEqual(p.result.motorZPP[.left], "C6")
        p.motor[ISNCSCIPayload.key(.right, "L2")] = 1            // function further down settles it
        XCTAssertEqual(p.result.motorZPP[.right], "L2")
        p.vac = true; p.dap = true
        XCTAssertTrue(p.result.motorZPP.isEmpty && p.result.sensoryZPP.isEmpty)   // not applicable
    }
    func testUntestedGivesND() {
        var p = ISNCSCIPayload()
        p.fillNormal(through: "C4")
        XCTAssertNil(p.result.nli)
        XCTAssertNil(p.result.ais)
    }
}

/// Rick Hansen Institute ISNCSCI validation cases (82 cases: InStep, ASIA special article, NT cases, original cases).
/// The file is not redistributed with the app: put it in resources/isncsci-test-cases/ (git-ignored), from
/// https://github.com/thbland/core/blob/master/spec/domain/isncsci-validation-tests.ts. Without it the test is skipped.
/// 8 cases use the older notation: "0!" = impairment not due to SCI, counted as normal (the app's "*", counted as normal);
/// "5*" = assumed normal, no longer recommended in 2019, entered as 5. Sums use the examined score.
/// The cases predate ISNCSCI 2019, so ZPP is compared only for AIS A (unchanged rule).
final class ISNCSCIReferenceCasesTests: XCTestCase {
    private static var fixture: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("resources/isncsci-test-cases/isncsci-validation-tests.ts")
    }

    func testRHIValidationCases() throws {
        // In the simulator, reading from the Mac's Documents folder raises a privacy pop-up and blocks the run.
        #if !os(macOS)
        throw XCTSkip("Run on the Mac: cd Packages/NeuroCore && swift test")
        #else
        try runRHIValidationCases()
        #endif
    }

    private func runRHIValidationCases() throws {
        guard let text = try? String(contentsOf: Self.fixture, encoding: .utf8) else {
            throw XCTSkip("RHI test cases not found at \(Self.fixture.path)")
        }
        guard let marker = text.range(of: "isncsciValidationTests = "),
              let start = text[marker.upperBound...].firstIndex(of: "["),
              let end = text.lastIndex(of: "]") else { return XCTFail("unexpected file format") }
        let data = Data(text[start...end].utf8)
        let cases = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [[String: Any]])
        XCTAssertEqual(cases.count, 82)

        func level(_ s: String) -> String { s.replacingOccurrences(of: "S4_5", with: "S4-5") }
        var checked = 0, tagged = 0
        for c in cases {
            var p = ISNCSCIPayload()
            func enter(_ score: ISNCSCI.Score, _ side: ISNCSCI.Side, _ d: String, _ key: String) {
                guard let v = c[key] as? String else { return }
                p.set(Int(v.trimmingCharacters(in: CharacterSet(charactersIn: "*!"))), score, side, d)
                if v.hasSuffix("!") { p.setTag(.normal, score, side, d); tagged += 1 }
            }
            for d in ISNCSCI.dermatomes {
                let base = d.lowercased().replacingOccurrences(of: "-", with: "_")
                for side in ISNCSCI.Side.allCases {
                    let name = side == .right ? "Right" : "Left"
                    enter(.lightTouch, side, d, "\(base)\(name)Touch")
                    enter(.pinPrick, side, d, "\(base)\(name)Prick")
                    enter(.motor, side, d, "\(base)\(name)Motor")
                }
            }
            func yn(_ s: Any?) -> Bool? { (s as? String) == "Yes" ? true : ((s as? String) == "No" ? false : nil) }
            p.vac = yn(c["analContraction"]); p.dap = yn(c["analSensation"])
            for (side, key) in [("R", "right"), ("L", "left")] {
                if let nk = c["\(key)LowestNonKeyMuscleWithMotorFunction"] as? String, !nk.isEmpty, nk != "0" {
                    p.nonKeyLevel[side] = level(nk)
                }
            }
            let t = try XCTUnwrap(c["totals"] as? [String: Any])
            let r = p.result
            let id = "case \(c["id"] ?? "?") (\(c["group"] ?? ""))"
            // Expected: one value, or a comma list of possible values when NT makes it undeterminable (app: nil/ND).
            func check(_ name: String, _ mine: String?, _ key: String) {
                let expected = (t[key] as? String ?? "").split(separator: ",").map { level(String($0)) }
                if expected.count > 1 {
                    XCTAssertTrue(mine == nil || mine == "ND", "\(id) \(name): app \(mine ?? "nil"), expected one of \(expected)")
                } else if id.hasPrefix("case 47 "), name == "AIS" {
                    XCTAssertNil(mine)   // reference: E; the app waits for VAC, which was not tested
                } else if let e = expected.first {
                    let ok = mine == e || (mine == "INT" && (e == "INT" || e == "S4-5"))
                    XCTAssertTrue(ok, "\(id) \(name): app \(mine ?? "nil"), expected \(e)")
                }
            }
            check("right sensory", r.sensoryLevel[.right], "rightSensory")
            check("left sensory", r.sensoryLevel[.left], "leftSensory")
            check("right motor", r.motorLevel[.right], "rightMotor")
            check("left motor", r.motorLevel[.left], "leftMotor")
            check("NLI", r.nli, "neurologicalLevelOfInjury")
            check("AIS", r.ais?.rawValue, "asiaImpairmentScale")
            for (mine, key) in [(r.uems[.right], "rightUpperMotorTotal"), (r.uems[.left], "leftUpperMotorTotal"),
                                (r.lems[.right], "rightLowerMotorTotal"), (r.lems[.left], "leftLowerMotorTotal"),
                                (r.lightTouch[.right], "rightTouchTotal"), (r.lightTouch[.left], "leftTouchTotal"),
                                (r.pinPrick[.right], "rightPrickTotal"), (r.pinPrick[.left], "leftPrickTotal")] {
                if let mine { XCTAssertEqual(String(mine), (t[key] as? String)?.replacingOccurrences(of: "!", with: ""), "\(id) \(key)") }
            }
            if r.ais == .a {
                check("right sensory ZPP", r.sensoryZPP[.right], "rightSensoryZpp")
                check("left sensory ZPP", r.sensoryZPP[.left], "leftSensoryZpp")
                // Cases 77–79 extend the motor ZPP to a non-key muscle in a complete injury: not in the 2019 rules.
                if p.nonKeyLevel.isEmpty {
                    check("right motor ZPP", r.motorZPP[.right], "rightMotorZpp")
                    check("left motor ZPP", r.motorZPP[.left], "leftMotorZpp")
                }
            }
            checked += 1
        }
        XCTAssertEqual(checked, 82)
        XCTAssertEqual(tagged, 275)
    }
}

final class ISNCSCINonKeyTests: XCTestCase {
    /// Complete C4 injury with a non-key muscle working at C8: still AIS A, and the motor ZPP stays at C4 (2019 rule).
    func testNonKeyMuscleDoesNotExtendMotorZPPInCompleteInjury() {
        var p = ISNCSCIPayload()
        p.fillNormal(through: "C4"); p.fillAbsent(below: "C4")
        p.vac = false; p.dap = false
        XCTAssertEqual(p.result.motorZPP[.right], "C4")
        p.nonKeyLevel["R"] = "C8"
        XCTAssertEqual(p.result.motorZPP[.right], "C4")
        XCTAssertEqual(p.result.ais, .a)
    }
    /// NT below a certain motor level does not hide it (C5 = 5, C6 = 3 → motor C6 even if lower values are NT).
    func testMotorLevelCertainDespiteLowerNT() {
        var p = ISNCSCIPayload()
        p.fillNormal(through: "S4-5")
        for s in ISNCSCI.Side.allCases { p.motor[ISNCSCIPayload.key(s, "C6")] = 3; p.motor[ISNCSCIPayload.key(s, "L3")] = nil }
        p.lightTouch[ISNCSCIPayload.key(.right, "L3")] = nil
        XCTAssertEqual(p.result.motorLevel[.right], "C6")
        XCTAssertEqual(p.result.nli, "C6")
    }
}

final class StrokeBPTests: XCTestCase {
    private func payload(_ l: StrokeBP.Thrombolysis?, _ e: StrokeBP.Thrombectomy?, _ t: StrokeBP.TICI? = nil) -> StrokeBPPayload {
        var p = StrokeBPPayload(); p.thrombolysis = l; p.thrombectomy = e; p.tici = t
        return p
    }
    func testScenarioAndLimits() {
        XCTAssertNil(payload(.no, nil).scenario)
        XCTAssertNil(payload(.given, .done).scenario)                       // TICI still missing
        XCTAssertEqual(payload(.no, .no).scenario, .noReperfusion)
        XCTAssertEqual(payload(.planned, .no).scenario, .beforeThrombolysis)
        XCTAssertEqual(payload(.planned, .planned).scenario, .beforeThrombolysis)
        XCTAssertEqual(payload(.given, .no).scenario, .afterThrombolysis)
        XCTAssertEqual(payload(.given, .planned).scenario, .duringThrombectomy)
        for t in StrokeBP.TICI.allCases {
            let ok = ["2b", "2c", "3"].contains(t.rawValue)
            XCTAssertEqual(payload(.no, .done, t).scenario, ok ? .reperfused : .notReperfused)
        }
        // Before the bolus the limit is the HIGHER one: some published tables have the two rows swapped.
        XCTAssertEqual(StrokeBP.Scenario.beforeThrombolysis.limit.sbp, 185)
        XCTAssertEqual(StrokeBP.Scenario.beforeThrombolysis.limit.dbp, 110)
        XCTAssertEqual(StrokeBP.Scenario.afterThrombolysis.limit.sbp, 180)
        XCTAssertEqual(StrokeBP.Scenario.afterThrombolysis.limit.dbp, 105)
    }
    func testVerdict() {
        var p = payload(.given, .done, .t3)
        XCTAssertNil(p.verdict)
        p.sbp = 180; p.dbp = 90
        XCTAssertEqual(p.verdict, .aboveLimit)                              // strictly below 180
        p.sbp = 160; p.dbp = 105
        XCTAssertEqual(p.verdict, .aboveLimit)
        p.dbp = 80
        XCTAssertEqual(p.verdict, .withinLimit)
        p.sbp = 135
        XCTAssertEqual(p.verdict, .lowSystolic)
        p.tici = .t2a
        XCTAssertEqual(p.verdict, .withinLimit)                             // no floor from trials here
        p.sbp = 85160
        XCTAssertTrue(p.isImplausible)
        XCTAssertNil(p.verdict)
        p.sbp = 70
        XCTAssertNil(p.verdict)                                             // systolic below diastolic: typing error
    }
    func testReferences() {
        for r in StrokeReferences.all { XCTAssertNotNil(Bibliography.reference(r.id)) }
    }
}

final class PathologyMenuTests: XCTestCase {
    func testEveryPathologyModuleIsReachableOnce() {
        let inMenu = Pathology.allCases.flatMap(\.modules)
        let inSection = ModuleRegistry.modules.filter { $0.section == .pathology }.map(\.id)
        XCTAssertEqual(inMenu.count, Set(inMenu).count)
        XCTAssertEqual(Set(inMenu), Set(inSection))
    }
}

final class TCCDTests: XCTestCase {
    private typealias M = TCCD.Measurement

    /// Side of a line on the map for a probe on the right.
    private func side(_ p: TCCD.MapSegment.Place) -> TCCD.Side? {
        switch p {
        case .near, .right: return .right
        case .far, .left: return .left
        case .middle: return nil
        }
    }

    func testMapShowsEveryArteryOfItsWindowOnce() {
        for w in TCCD.Window.allCases {
            let drawn = TCCD.mapFrame(w).segments.compactMap { s in s.vessel.map { TCCD.Site($0, side(s.place)) } }
            XCTAssertEqual(drawn.count, Set(drawn).count, "\(w)")
            let expected = TCCD.Site.all.filter { TCCD.expectedFlow($0.vessel, side: $0.side, window: w, probeSide: .right) != nil }
            XCTAssertTrue(Set(expected).isSubset(of: Set(drawn)), "\(w): \(Set(expected).subtracting(drawn).map(\.id))")
            XCTAssertTrue(drawn.allSatisfy { $0.vessel.window == w }, "\(w)")
        }
    }

    func testMapLinesStayInTheFrame() {
        for w in TCCD.Window.allCases {
            let f = TCCD.mapFrame(w)
            for s in f.segments {
                XCTAssertGreaterThan(s.points.count, 1, s.label)
                for p in s.points + [s.labelAt] {
                    XCTAssertEqual(p.count, 2)
                    XCTAssertTrue((0...f.width).contains(p[0]) && (0...f.height).contains(p[1]), "\(w) \(s.label) \(p)")
                }
            }
        }
    }

    /// The drawn direction of the flow must agree with the colour: red comes closer to the probe, blue goes away.
    func testMapDirectionsAgreeWithTheColours() {
        for w in TCCD.Window.allCases {
            let f = TCCD.mapFrame(w)
            for s in f.segments {
                guard let v = s.vessel, v != .acaA2, v != .vaV3,        // almost across the beam; a loop
                      let flow = TCCD.expectedFlow(v, side: side(s.place), window: w, probeSide: .right), flow != .both else { continue }
                func depth(_ p: [Double]) -> Double { hypot(p[0] - f.probe[0], p[1] - f.probe[1]) }
                let change = depth(s.points[s.points.count - 1]) - depth(s.points[0])
                XCTAssertEqual(change < 0 ? TCCD.Flow.toward : .away, flow, "\(w) \(v) \(s.place)")
            }
        }
    }

    func testAnatomicalModelIsCredited() {
        let credit = TCCD.mapGuide.referenceIDs.compactMap(Bibliography.reference).first { $0.id == "mitsuhashi2009" }
        XCTAssertTrue(credit?.note?.contains("CC BY 4.0") == true)
        XCTAssertTrue(credit?.note?.contains("The Database Center for Life Science") == true)
    }

    func testExpectedColours() {
        func f(_ v: TCCD.Vessel, _ s: TCCD.Side?, _ w: TCCD.Window) -> TCCD.Flow? {
            TCCD.expectedFlow(v, side: s, window: w, probeSide: .right)
        }
        XCTAssertEqual(f(.mca, .right, .temporal), .toward)
        XCTAssertEqual(f(.aca, .right, .temporal), .away)
        XCTAssertEqual(f(.pcaP1, .right, .temporal), .toward)
        XCTAssertEqual(f(.pcaP2, .right, .temporal), .both)
        // Opposite side through the same window: inverted.
        XCTAssertEqual(f(.mca, .left, .temporal), .away)
        XCTAssertEqual(f(.aca, .left, .temporal), .toward)
        XCTAssertEqual(f(.pcaP1, .left, .temporal), .away)
        XCTAssertEqual(f(.ophthalmic, .right, .orbital), .toward)
        XCTAssertNil(f(.ophthalmic, .left, .orbital))
        XCTAssertEqual(f(.vaV3, .left, .suboccipital), .toward)
        XCTAssertEqual(f(.vaV4, .left, .suboccipital), .away)
        XCTAssertEqual(f(.basilar, nil, .suboccipital), .away)
        XCTAssertNil(f(.basilar, nil, .temporal))
    }

    func testMeanAndPulsatility() throws {
        let m = M(psv: 100, edv: 40)
        XCTAssertEqual(try XCTUnwrap(m.mean), 60, accuracy: 0.001)
        XCTAssertEqual(try XCTUnwrap(m.pulsatilityIndex), 1, accuracy: 0.001)
        XCTAssertEqual(M(psv: 100, edv: 40, machineMean: 65).mean, 65)
        XCTAssertNil(M(psv: 40, edv: 100).mean)
        XCTAssertTrue(M(psv: 100, edv: 40, machineMean: 120).isInconsistent)
        XCTAssertNil(M(psv: 0, edv: 0).mean)
        // A mean typed later still gives the ratio, but no PI with the old PSV and EDV.
        XCTAssertEqual(M(psv: 100, edv: 40, machineMean: 160).mean, 160)
        XCTAssertNil(M(psv: 100, edv: 40, machineMean: 160).pulsatilityIndex)
        XCTAssertNil(M(machineMean: 6060).mean)
    }

    func testNormalVelocities() {
        XCTAssertEqual(TCCD.level(79, in: .mca), .normal)
        XCTAssertEqual(TCCD.level(80, in: .mca), .high)
        XCTAssertEqual(TCCD.level(30, in: .mca), .low)
        XCTAssertEqual(TCCD.level(60, in: .basilar), .high)
        XCTAssertEqual(TCCD.level(49, in: .vaV4), .normal)
        XCTAssertEqual(TCCD.level(50, in: .vaV4), .high)
        XCTAssertNil(TCCD.level(50, in: .icaNeck))
    }

    func testMCASpasm() {
        XCTAssertEqual(TCCD.mcaSpasm(mean: 119, ratio: 2), .unlikely)
        XCTAssertEqual(TCCD.mcaSpasm(mean: 110, ratio: 4), .ratioOnly)
        XCTAssertEqual(TCCD.mcaSpasm(mean: 120, ratio: nil), .needsNeckVessel)
        XCTAssertEqual(TCCD.mcaSpasm(mean: 210, ratio: 2.9), .hyperaemia)
        XCTAssertEqual(TCCD.mcaSpasm(mean: 120, ratio: 3), .mild)
        XCTAssertEqual(TCCD.mcaSpasm(mean: 150, ratio: 5), .moderate)
        XCTAssertEqual(TCCD.mcaSpasm(mean: 200, ratio: 5), .severe)
        XCTAssertEqual(TCCD.mcaSpasm(mean: 160, ratio: 6.1), .severe)
    }

    func testArteriovenousIndex() throws {
        var p = TCCDPayload()
        p.rosenthalRight = 12
        XCTAssertFalse(p.isEmpty)
        XCTAssertNil(p.arteriovenousIndex(.right))
        p[.init(.mca, .right)].machineMean = 150
        XCTAssertEqual(try XCTUnwrap(p.arteriovenousIndex(.right)), 12.5, accuracy: 0.001)
        XCTAssertEqual(p.mcaSpasm(.right), .suspected)
        XCTAssertNil(p.arteriovenousIndex(.left))
        p.rosenthalRight = 15                                                // exactly 10 is not above the cut-off
        XCTAssertEqual(p.mcaSpasm(.right), .hyperaemia)
        p[.init(.icaNeck, .right)].machineMean = 30                          // Lindegaard 5 takes over and grades
        XCTAssertEqual(p.mcaSpasm(.right), .moderate)
        XCTAssertEqual(p.veinSpasm(.right), .hyperaemia)
        XCTAssertTrue(p.ratiosDisagree(.right))
        XCTAssertFalse(p.ratiosDisagree(.left))
        p.rosenthalRight = 12
        XCTAssertFalse(p.ratiosDisagree(.right))
        XCTAssertEqual(TCCD.mcaSpasm(mean: 100, arteriovenousIndex: 11), .ratioOnly)
        p.rosenthalRight = 0
        XCTAssertNil(p.arteriovenousIndex(.right))
        p.rosenthalRight = 150
        XCTAssertNil(p.arteriovenousIndex(.right))
    }

    func testBasilarSpasm() {
        XCTAssertEqual(TCCD.basilarSpasm(mean: 70, ratio: 1.5), .unlikely)
        XCTAssertEqual(TCCD.basilarSpasm(mean: 80, ratio: 2), .hyperaemia)
        XCTAssertEqual(TCCD.basilarSpasm(mean: 80, ratio: 3.5), .mild)
        XCTAssertEqual(TCCD.basilarSpasm(mean: 90, ratio: 2.6), .moderate)
        XCTAssertEqual(TCCD.basilarSpasm(mean: 90, ratio: 3.1), .severe)
        var p = TCCDPayload()
        p[.init(.basilar)].machineMean = 90
        p[.init(.vaV3, .right)].machineMean = 20
        XCTAssertEqual(try XCTUnwrap(p.sviri), 4.5, accuracy: 0.001)
        p[.init(.vaV3, .left)].machineMean = 40                              // average of the two sides = 30
        XCTAssertEqual(try XCTUnwrap(p.sviri), 3, accuracy: 0.001)
        XCTAssertEqual(p.basilarSpasm, .moderate)
    }

    func testPressure() throws {
        // MAP 90, EDV 40, mean 60: CPP 74, ICP 16
        let normal = try XCTUnwrap(TCCD.pressure(map: 90, edv: 40, mean: 60))
        XCTAssertEqual(normal.cpp, 74, accuracy: 0.001)
        XCTAssertEqual(normal.icp, 16, accuracy: 0.001)
        XCTAssertEqual(normal.suspicion, .unlikely)
        // MAP 90, EDV 15, mean 40: CPP 47.75, ICP 42.25
        XCTAssertEqual(try XCTUnwrap(TCCD.pressure(map: 90, edv: 15, mean: 40)).suspicion, .suspected)
        XCTAssertEqual(TCCD.PressureEstimate(cpp: 0, icp: 20).suspicion, .borderline)
        XCTAssertEqual(TCCD.PressureEstimate(cpp: 0, icp: 22).suspicion, .borderline)
        XCTAssertNil(TCCD.pressure(map: 90, edv: 70, mean: 60))
        XCTAssertEqual(TCCD.piFinding(1.2, edv: 30), .normal)
        XCTAssertEqual(TCCD.piFinding(0.7, edv: 60), .normal)
        XCTAssertEqual(TCCD.piFinding(0.6, edv: 60), .low)
        XCTAssertEqual(TCCD.piFinding(1.6, edv: 15, in: .mca), .lowFlow)
        XCTAssertEqual(TCCD.piFinding(1.6, edv: 15, in: .basilar), .raised)
        XCTAssertNil(TCCD.piFinding(1.6, edv: 15, in: .ophthalmic))
        XCTAssertEqual(TCCD.piFinding(1.6, edv: 25), .raised)
        XCTAssertEqual(TCCD.piFinding(1.6, edv: 15), .lowFlow)
        XCTAssertEqual(TCCD.midlineShift(right: 62, left: 74), 6, accuracy: 0.001)
        var p = TCCDPayload()
        p.midlineRight = 62; p.midlineLeft = 74
        XCTAssertEqual(p.midlineShiftToward, .right)
        p.midlineLeft = 62
        XCTAssertNil(p.midlineShiftToward)
    }

    func testOpticNerveSheath() {
        XCTAssertEqual(TCCD.sheath(4.9), .normal)
        XCTAssertEqual(TCCD.sheath(5), .borderline)
        XCTAssertEqual(TCCD.sheath(6), .borderline)
        XCTAssertEqual(TCCD.sheath(6.1), .enlarged)
        XCTAssertEqual(TCCD.sheath(5.6, baseline: 5.1), .widened)
        XCTAssertEqual(TCCD.sheath(4.6, baseline: 4.2), .normal)
        XCTAssertNil(TCCD.sheath(62))                                        // typing error
        var p = TCCDPayload()
        p.sheathRight = 4.5; p.sheathLeft = 6.4
        XCTAssertFalse(p.isEmpty)
        XCTAssertEqual(p.worstSheath, .enlarged)
        XCTAssertEqual(p.state(.sheath), .abnormal)
        p.sheathNotUsable = true
        XCTAssertNil(p.state(.sheath))
    }

    func testICPScreen() {
        var p = TCCDPayload()
        XCTAssertEqual(p.icpScreen, .incomplete)
        p.sheathRight = 4.5
        XCTAssertEqual(p.icpScreen, .incomplete)                             // one sign alone never excludes
        p.map = 90
        p[.init(.mca, .right)] = M(psv: 100, edv: 45)                        // mean 63.3, nICP 12, PI 0.87
        XCTAssertEqual(p.icpScreen, .unlikely)
        p.midlineRight = 62; p.midlineLeft = 74                              // 6 mm shift
        XCTAssertEqual(p.icpScreen, .uncertain)
        p.midlineRight = nil
        p.sheathRight = 6.4
        XCTAssertEqual(p.icpScreen, .uncertain)                              // one abnormal sign
        p[.init(.mca, .right)] = M(psv: 90, edv: 15)
        XCTAssertEqual(p.state(.nicp), .abnormal)
        XCTAssertEqual(p.state(.pulsatility), .abnormal)
        XCTAssertEqual(p.icpScreen, .suspected)
    }

    func testMachineSettings() {
        for w in TCCD.Window.allCases {
            let s = TCCD.setup(w)
            XCTAssertEqual(Set(s.settings.map(\.id)).count, s.settings.count)
            XCTAssertEqual(s.crossesEye, w == .orbital)
        }
        XCTAssertTrue(TCCD.opticNerveSetup.crossesEye)
    }

    func testWorstFindings() {
        var p = TCCDPayload()
        XCTAssertNil(p.worstSpasm)
        XCTAssertNil(p.worstPressure)
        p[.init(.mca, .right)] = M(psv: 100, edv: 40)
        XCTAssertEqual(p.worstSpasm?.finding, .unlikely)
        p[.init(.mca, .left)].machineMean = 160
        p[.init(.icaNeck, .left)].machineMean = 30
        XCTAssertEqual(p.worstSpasm?.finding, .moderate)
        p[.init(.mca, .left)] = M(psv: 90, edv: 15)
        p.map = 90
        XCTAssertEqual(p.worstPressure?.suspicion, .suspected)
    }

    func testNPi() {
        XCTAssertEqual(TCCD.npi(0), .absent)
        XCTAssertEqual(TCCD.npi(2.9), .low)
        XCTAssertEqual(TCCD.npi(3), .borderline)
        XCTAssertEqual(TCCD.npi(3.9), .borderline)
        XCTAssertEqual(TCCD.npi(4), .normal)
        XCTAssertEqual(TCCD.npi(3.7, baseline: 4.7), .fallen)
        XCTAssertEqual(TCCD.npi(4.2, baseline: 4.7), .normal)
        XCTAssertEqual(TCCD.npi(2.5, baseline: 4.7), .low)
        XCTAssertNil(TCCD.npi(43))                                           // typing error
        var p = TCCDPayload()
        p.npiRight = 4.5
        XCTAssertFalse(p.isEmpty)
        XCTAssertEqual(p.icpScreen, .incomplete)                             // never decides alone, in either direction
        p.npiLeft = 1.8
        XCTAssertEqual(p.worstNPi, .low)
        XCTAssertEqual(p.valueText(.pupils), 1.8.formatted(.number.precision(.fractionLength(1))))
        XCTAssertEqual(p.icpScreen, .uncertain)
        p.sheathRight = 6.4
        XCTAssertEqual(p.icpScreen, .suspected)
        p.npiLeft = 4.6; p.sheathRight = 4.5
        XCTAssertEqual(p.icpScreen, .unlikely)
        XCTAssertEqual(p.measuredICPSigns, 2)
        p.npiLeft = 43                                                       // typing error: the normal eye does not reassure
        XCTAssertNil(p.state(.pupils))
        XCTAssertFalse(p.summary.contains("43"))
        p.npiRight = 1.8                                                     // an abnormal one still counts
        XCTAssertEqual(p.state(.pupils), .abnormal)
        p.npiRight = 4.5; p.npiLeft = 4.6
        p.sheathLeft = 62
        XCTAssertNil(p.state(.sheath))
        p.sheathLeft = nil
        p.sheathNotUsable = true
        XCTAssertNil(p.valueText(.sheath))
        XCTAssertEqual(p.measuredICPSigns, 1)
    }

    /// Exams saved up to build 45 also hold the circulatory arrest page, which was removed.
    func testOldExamStillOpens() throws {
        let old = #"{"measurements":{},"map":90,"arrest":{"mcaRight":"oscillating"},"windowProven":true,"sheathRight":5.4,"notes":"x"}"#
        let p = try JSONDecoder().decode(TCCDPayload.self, from: Data(old.utf8))
        XCTAssertEqual(p.sheathRight, 5.4)
        XCTAssertEqual(p.notes, "x")
        XCTAssertNil(p.npiRight)
    }

    func testStorageAndReferences() throws {
        var p = TCCDPayload()
        XCTAssertTrue(p.isEmpty)
        p[.init(.mca, .left)].psv = 100
        XCTAssertFalse(p.isEmpty)
        let back = try JSONDecoder().decode(TCCDPayload.self, from: JSONEncoder().encode(p))
        XCTAssertEqual(back, p)
        p[.init(.mca, .left)].psv = nil
        XCTAssertTrue(p.isEmpty)
        for g in [TCCD.mapGuide, TCCD.vasospasmGuide, TCCD.pressureGuide, TCCD.opticNerveGuide, TCCD.highICPGuide] {
            for id in g.referenceIDs { XCTAssertNotNil(Bibliography.reference(id), id) }
        }
    }
}

final class EpilepsyTests: XCTestCase {
    private func drug(_ id: Seizure.DrugID) -> Seizure.Drug { Seizure.drug(id)! }

    func testDosesByWeight() {
        XCTAssertEqual(drug(.levetiracetam).amount(weight: 70), 4200...4200)
        XCTAssertEqual(drug(.levetiracetam).amount(weight: 90), 4500...4500)       // maximum dose
        XCTAssertEqual(drug(.valproate).amount(weight: 70), 2800...2800)
        XCTAssertEqual(drug(.valproate).amount(weight: 100), 3000...3000)
        XCTAssertEqual(drug(.fosphenytoin).amount(weight: 100), 1500...1500)
        XCTAssertEqual(drug(.lorazepam).amount(weight: 40), 4...4)
        XCTAssertEqual(drug(.lorazepam).amount(weight: 100), 4...4)
        XCTAssertEqual(drug(.diazepam).amount(weight: 100), 10...10)
        XCTAssertEqual(drug(.midazolamIV).amount(weight: 40), 8...8)
        XCTAssertEqual(drug(.midazolamIV).amount(weight: 70), 10...10)             // maximum dose
        XCTAssertEqual(drug(.midazolamIM).amount(weight: nil), 10...10)            // fixed dose, no weight needed
        XCTAssertNil(drug(.levetiracetam).amount(weight: nil))
        XCTAssertNil(drug(.levetiracetam).amount(weight: 39))                      // adults only
        XCTAssertNil(drug(.levetiracetam).amount(weight: 700))                     // typing error
        XCTAssertNotNil(drug(.propofol).infusionText(weight: 70))
        XCTAssertNil(drug(.propofol).infusionText(weight: nil))
        XCTAssertNil(drug(.levetiracetam).infusionText(weight: 70))
    }

    func testEveryDrugIsListedOnce() {
        XCTAssertEqual(Seizure.all.map(\.id).count, Seizure.DrugID.allCases.count)
        XCTAssertEqual(Set(Seizure.all.map(\.id)), Set(Seizure.DrugID.allCases))
        XCTAssertTrue(Seizure.drugs(.checks).isEmpty)
        for d in Seizure.all { XCTAssertEqual(d.infusion != nil, d.phase == .third) }
    }

    func testClock() {
        XCTAssertEqual(Seizure.Phase.at(minutes: 0), .checks)
        XCTAssertEqual(Seizure.Phase.at(minutes: 4.9), .checks)
        XCTAssertEqual(Seizure.Phase.at(minutes: 5), .first)
        XCTAssertEqual(Seizure.Phase.at(minutes: 20), .second)
        XCTAssertEqual(Seizure.Phase.at(minutes: 40), .third)
        XCTAssertEqual(Seizure.Phase.at(minutes: 600), .third)
        var p = SeizurePayload()
        let start = Date(timeIntervalSince1970: 1_000_000)
        XCTAssertNil(p.phase(at: start))
        p.startedAt = start
        XCTAssertEqual(p.phase(at: start.addingTimeInterval(25 * 60)), .second)
        p.stoppedAt = start.addingTimeInterval(10 * 60)
        XCTAssertEqual(p.minutes(at: start.addingTimeInterval(9000)), 10)          // the clock stops with the seizure
    }

    func testRepeatsAndRefractory() throws {
        var p = SeizurePayload()
        XCTAssertTrue(p.isEmpty)
        p.given.append(.init(drug: .lorazepam, at: .now, amount: "4 mg"))
        XCTAssertTrue(p.canRecord(drug(.lorazepam)))
        p.given.append(.init(drug: .lorazepam, at: .now, amount: "4 mg"))
        XCTAssertFalse(p.canRecord(drug(.lorazepam)))
        XCTAssertFalse(p.isRefractory)
        p.given.append(.init(drug: .valproate, at: .now, amount: "2800 mg"))
        XCTAssertTrue(p.isRefractory)
        p.stoppedAt = .now
        XCTAssertFalse(p.isRefractory)
        XCTAssertEqual(try JSONDecoder().decode(SeizurePayload.self, from: JSONEncoder().encode(p)).given.count, 3)
    }

    func test2HELPS2B() {
        var p = TwoHelps2BPayload()
        XCTAssertNil(p.score)
        p.toggleNone()
        XCTAssertEqual(p.score, 0)
        p.toggle(.plus)                                                            // not possible without LPD, BIPD or LRDA
        XCTAssertEqual(p.score, 0)
        p.toggle(.lateralized)
        XCTAssertEqual(p.score, 1)
        XCTAssertFalse(p.noneConfirmed)
        p.toggle(.plus)
        XCTAssertEqual(p.score, 2)
        p.toggle(.lateralized)                                                     // "plus" goes with it
        XCTAssertNil(p.score)
        for i in [TwoHelps2B.Item.lateralized, .plus, .frequency, .discharges, .priorSeizure, .birds] { p.toggle(i) }
        XCTAssertEqual(p.score, 7)
        XCTAssertEqual((0...7).map(TwoHelps2B.percent), [5, 12, 27, 50, 73, 88, 95, 95])
        XCTAssertEqual(TwoHelps2B.risk(0), .low)
        XCTAssertEqual(TwoHelps2B.risk(1), .medium)
        XCTAssertEqual(TwoHelps2B.risk(2), .high)
    }

    func testElectrodes() {
        XCTAssertEqual(CEEG.Electrode.allCases.count, 19)
        XCTAssertEqual(CEEG.Montage.reduced.electrodes.count, 10)
        XCTAssertEqual(CEEG.Electrode.c3.side, .left)
        XCTAssertEqual(CEEG.Electrode.fp2.side, .right)
        XCTAssertNil(CEEG.Electrode.cz.side)
        XCTAssertLessThan(CEEG.Electrode.t7.position.x, 0)                         // left of the patient on the left
        XCTAssertGreaterThan(CEEG.Electrode.t8.position.x, 0)
        XCTAssertGreaterThan(CEEG.Electrode.fp1.position.y, 0)
        for m in CEEG.Montage.allCases {
            for e in m.electrodes { XCTAssertTrue(m.steps.contains(e.step), e.rawValue) }
        }
    }

    func testElectrodeDistances() {
        var p = CEEGPayload()
        let cz = CEEG.marks(.midline).first { $0.name == "Cz" }!
        XCTAssertNil(p.distance(cz, .midline))
        p[.midline] = 36
        XCTAssertEqual(p.distance(cz, .midline)!, 18, accuracy: 0.001)
        p[.midline] = 360
        XCTAssertTrue(p.isImplausible(.midline))
        XCTAssertNil(p.distance(cz, .midline))
    }

    func testReferences() {
        for g in [Seizure.guide, TwoHelps2B.guide, CEEG.guide] {
            for id in g.referenceIDs { XCTAssertNotNil(Bibliography.reference(id), id) }
        }
        XCTAssertEqual(Set(EpilepsyReferences.all.map(\.id)).count, EpilepsyReferences.all.count)
    }
}

final class StrokeLowPressureTests: XCTestCase {
    private func payload(_ e: StrokeBP.Thrombectomy, _ sbp: Double?, _ dbp: Double?) -> StrokeBPPayload {
        var p = StrokeBPPayload(); p.thrombolysis = .no; p.thrombectomy = e; p.sbp = sbp; p.dbp = dbp
        if e == .done { p.tici = .t3 }
        return p
    }
    func testLowPressure() {
        XCTAssertEqual(payload(.no, 85, 50).verdict, .hypotension)
        XCTAssertEqual(payload(.no, 85, nil).verdict, .hypotension)          // systolic alone is enough
        XCTAssertNil(payload(.no, 150, nil).verdict)
        XCTAssertEqual(payload(.no, 95, 45).verdict, .hypotension)           // mean 62
        XCTAssertEqual(payload(.no, 90, 60).verdict, .low)
        XCTAssertEqual(payload(.no, 119, 70).verdict, .low)
        XCTAssertEqual(payload(.no, 120, 70).verdict, .withinLimit)
        XCTAssertEqual(payload(.planned, 135, 70).verdict, .lowForThrombectomy)
        XCTAssertEqual(payload(.planned, 140, 70).verdict, .withinLimit)
        XCTAssertEqual(payload(.done, 110, 70).verdict, .low)
        XCTAssertEqual(payload(.done, 130, 70).verdict, .lowSystolic)
        XCTAssertFalse(StrokeBP.Verdict.lowSystolic.needsCorrection)
        for s in StrokeBP.Scenario.allCases { XCTAssertEqual(StrokeBP.lowPressureSteps(s).count, 5) }
    }
}

final class ESUSTests: XCTestCase {
    private func rope(age: Double, _ risk: Bool, cortical: Bool) -> Int? {
        var p = ESUSPayload()
        p.age = age; p.hypertension = risk; p.diabetes = risk; p.previousStroke = risk; p.smoker = risk; p.corticalInfarct = cortical
        return p.rope
    }
    func testRoPE() {
        XCTAssertEqual(rope(age: 25, false, cortical: true), 10)
        XCTAssertEqual(rope(age: 75, true, cortical: false), 0)
        XCTAssertEqual([18, 29, 30, 40, 50, 60, 69, 70].map { rope(age: $0, true, cortical: false) }, [5, 5, 4, 3, 2, 1, 1, 0])
        XCTAssertNil(rope(age: 17, false, cortical: true))
        XCTAssertNil(ESUSPayload().rope)
        XCTAssertEqual((0...10).map { ESUS.attributable($0).value }, [0, 0, 0, 0, 38, 34, 62, 72, 84, 88, 88])
    }
    func testESUS() {
        var p = ESUSPayload()
        for f in ESUS.Finding.allCases { XCTAssertNil(p.verdict); p.findings[f.rawValue] = false }
        XCTAssertEqual(p.verdict, .esus)
        p.findings["cardiac"] = true
        XCTAssertEqual(p.verdict, .otherCause([.cardiac]))
    }
    func testPASCAL() {
        var p = ESUSPayload()
        p.age = 35; p.hypertension = false; p.diabetes = false; p.previousStroke = false; p.smoker = false; p.corticalInfarct = true
        XCTAssertNil(p.pascal)
        p.foramenOvale = true; p.largeShunt = true; p.septalAneurysm = false
        XCTAssertEqual(p.pascal, .probable)
        p.largeShunt = false
        XCTAssertEqual(p.pascal, .possible)
        p.age = 72; p.smoker = true
        XCTAssertEqual(p.pascal, .unlikely)
        p.septalAneurysm = true
        XCTAssertEqual(p.pascal, .possible)
        for r in ESUSReferences.all.map(\.id) + ESUS.guide.referenceIDs { XCTAssertNotNil(Bibliography.reference(r)) }
    }
}

final class AntithromboticsTests: XCTestCase {
    private typealias A = Antithrombotics
    func testPCCByINR() {
        XCTAssertNil(A.pccPerKg(inr: 1.2))
        XCTAssertEqual(A.pccPerKg(inr: 1.5), 10...20)
        XCTAssertEqual(A.pccPerKg(inr: 2), 25...25)
        XCTAssertEqual(A.pccPerKg(inr: 4), 35...35)
        XCTAssertEqual(A.pccPerKg(inr: 6), 35...35)
        XCTAssertEqual(A.pccPerKg(inr: 6.1), 50...50)
        XCTAssertEqual(A.pccPerKg(inr: nil), 25...50)
    }
    func testDoses() {
        var p = AntithromboticsPayload()
        p.weight = 80; p.inr = 3
        XCTAssertTrue(A.urgent(.vka, p)[1].amount?.hasPrefix("2000 ") == true)
        p.weight = 130; p.inr = 8                                             // capped at 100 kg
        XCTAssertTrue(A.urgent(.vka, p)[1].amount?.hasPrefix("5000 ") == true)
        XCTAssertTrue(A.urgent(.xaInhibitor, p)[0].amount?.hasPrefix("5000 ") == true)
        p.inr = 35                                                            // typing error: no dose
        XCTAssertTrue(p.inrIsImplausible)
        XCTAssertEqual(A.urgent(.vka, p)[1].kind, .check)
        p.weight = 70
        XCTAssertEqual(A.urgent(.aspirin, p)[1].amount, "21 µg")
        XCTAssertTrue(A.urgent(.fondaparinux, p)[0].amount?.hasPrefix("1400 ") == true)
        XCTAssertEqual(A.urgent(.thrombolytic, p).compactMap(\.amount).dropFirst(), ["1000 mg", "2 g"])   // fixed doses
        p.weight = 20
        XCTAssertNil(A.urgent(.xaInhibitor, p)[0].amount)
    }
    func testProtamine() {
        XCTAssertEqual(A.protamine(heparinUnits: 3000), 30)
        XCTAssertEqual(A.protamine(heparinUnits: 9000), 50)
        XCTAssertEqual(A.protamine(lmwhUnits: 4000, time: .under8), 40)
        XCTAssertEqual(A.protamine(lmwhUnits: 8000, time: .under8), 50)
        XCTAssertEqual(A.protamine(lmwhUnits: 6000, time: .from8to12), 30)
        XCTAssertNil(A.protamine(lmwhUnits: 6000, time: .over12))
        var p = AntithromboticsPayload()
        XCTAssertNil(A.urgent(.lmwh, p)[0].amount)                            // dose and time missing
        p.lmwhUnits = 6000; p.lmwhTime = .from8to12
        XCTAssertEqual(A.urgent(.lmwh, p)[0].amount, "30 mg")
    }
    /// Platelets and desmopressin are given once for both drugs.
    func testDualAntiplatelets() {
        var p = AntithromboticsPayload()
        p.weight = 70
        p.toggle(.aspirin); p.toggle(.vka)
        XCTAssertEqual(A.urgentCards(p).map(\.drugs), [[.vka], [.aspirin]])
        p.toggle(.clopidogrel)
        var cards = A.urgentCards(p)
        XCTAssertEqual(cards.map(\.drugs), [[.vka], [.aspirin, .clopidogrel]])
        XCTAssertTrue(cards[1].isDual)
        XCTAssertEqual(cards[1].steps.filter { $0.amount == "21 µg" }.count, 1)
        XCTAssertEqual(cards[1].steps.first?.kind, .give)
        p.toggle(.clopidogrel); p.toggle(.ticagrelor)
        cards = A.urgentCards(p)
        XCTAssertEqual(cards[1].drugs, [.aspirin, .ticagrelor])
        XCTAssertEqual(cards[1].steps.first?.kind, .avoid)                    // platelets blocked by ticagrelor
        for c in cards { XCTAssertEqual(Set(c.steps.map(\.id)).count, c.steps.count) }
        p.toggle(.aspirin)
        XCTAssertEqual(A.urgentCards(p).map(\.drugs), [[.vka], [.ticagrelor]])
    }
    func testElective() {
        for d in A.Drug.allCases {
            XCTAssertFalse(A.urgent(d, AntithromboticsPayload()).isEmpty)
            XCTAssertEqual(A.elective(d, reducedRenalFunction: nil) == nil, d == .gpInhibitor || d == .thrombolytic)
            XCTAssertEqual(Set(A.urgent(d, AntithromboticsPayload()).map(\.id)).count, A.urgent(d, AntithromboticsPayload()).count)
        }
        XCTAssertNotEqual(A.elective(.dabigatran, reducedRenalFunction: true), A.elective(.dabigatran, reducedRenalFunction: false))
        var p = AntithromboticsPayload()
        p.toggle(.gpInhibitor); p.toggle(.aspirin)
        XCTAssertEqual(p.shown, [.aspirin, .gpInhibitor])
        p.setting = .elective
        XCTAssertEqual(p.shown, [.aspirin])
    }
    func testReferences() {
        XCTAssertEqual(Set(AntithromboticReferences.all.map(\.id)).count, AntithromboticReferences.all.count)
        for r in AntithromboticReferences.all { XCTAssertNotNil(Bibliography.reference(r.id)) }
    }
}
