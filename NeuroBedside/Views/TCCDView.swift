import SwiftUI
import SwiftData
import NeuroCore

/// Transcranial colour-coded Doppler: map with the normal colours, vasospasm, pressure, circulatory arrest.
/// Values are entered once and used on every page.
struct TCCDView: View {
    let patient: Patient
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage("lastExaminer") private var examiner = ""
    @State private var payload = TCCDPayload()
    @State private var page = Page.map
    @State private var window = TCCD.Window.temporal
    @State private var probeSide = TCCD.Side.right
    @State private var selected: TCCD.Site?

    enum Page: String, CaseIterable, Identifiable {
        case map, vasospasm, pressure, sheath, arrest
        var id: String { rawValue }
        var title: LocalizedStringKey {
            switch self {
            case .map: return "Arteries"
            case .vasospasm: return "Vasospasm"
            case .pressure: return "nICP"
            case .sheath: return "Optic nerve"
            case .arrest: return "Flow arrest"
            }
        }
        var icon: String {
            switch self {
            case .map: return "circle.hexagongrid"
            case .vasospasm: return "arrow.right.and.line.vertical.and.arrow.left"
            case .pressure: return "gauge.with.dots.needle.67percent"
            case .sheath: return "eye.fill"
            case .arrest: return "waveform.path"
            }
        }
        var previous: Page? { step(-1) }
        var next: Page? { step(1) }
        private func step(_ n: Int) -> Page? {
            let all = Page.allCases
            guard let i = all.firstIndex(of: self), all.indices.contains(i + n) else { return nil }
            return all[i + n]
        }
        var nextTitle: LocalizedStringKey {
            switch self {
            case .map: return "Next: vasospasm"
            case .vasospasm: return "Next: nICP"
            case .pressure: return "Next: optic nerve"
            case .sheath: return "Next: flow arrest"
            case .arrest: return "Save and finish"
            }
        }
        var guide: HelpGuide {
            switch self {
            case .map: return TCCD.mapGuide
            case .vasospasm: return TCCD.vasospasmGuide
            case .pressure: return TCCD.pressureGuide
            case .sheath: return TCCD.opticNerveGuide
            case .arrest: return TCCD.arrestGuide
            }
        }
        var guideTitle: String {
            switch self {
            case .map: return String(localized: "Arteries and colours")
            case .vasospasm: return String(localized: "Vasospasm")
            case .pressure: return String(localized: "nICP and midline")
            case .sheath: return String(localized: "Optic nerve sheath")
            case .arrest: return String(localized: "Flow arrest")
            }
        }
    }

    enum Quantity: Hashable { case psv, edv, mean }
    enum Field: Hashable { case site(TCCD.Site, Quantity), vein(TCCD.Side), sheath(TCCD.Side), map, midlineRight, midlineLeft }
    @FocusState private var focus: Field?

    var body: some View {
        VStack(spacing: 0) {
            strip
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    switch page {
                    case .map: mapPage
                    case .vasospasm: vasospasmPage
                    case .pressure: pressurePage
                    case .sheath: sheathPage
                    case .arrest: arrestPage
                    }
                    ReferenceLine(ids: page.guide.referenceIDs)
                }
                .padding()
            }
            .id(page)       // each page starts from the top
            .scrollDismissesKeyboard(.interactively)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { if focus == nil { stepBar } }
        .oledBackground()
        .onAppear(perform: loadSheathBaseline)
        .navigationTitle(Text(verbatim: "TCCD"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                InfoButton(title: page.guideTitle, guide: page.guide, howTitle: "How to measure", howIcon: "dot.radiowaves.left.and.right",
                           criteriaTitle: "How to read it", label: "How to measure")
                    .id(page)
            }
            ToolbarItem(placement: .confirmationAction) { Button("Save", action: save).disabled(payload.isEmpty) }
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { focus = nil }
            }
        }
    }

    /// The first saved value of each eye is the baseline for this patient.
    private func loadSheathBaseline() {
        let earlier = patient.sortedAssessments.reversed().filter { $0.module == .tccd }.compactMap { $0.decode(TCCDPayload.self) }
        payload.sheathBaselineRight = earlier.lazy.compactMap(\.sheathRight).first
        payload.sheathBaselineLeft = earlier.lazy.compactMap(\.sheathLeft).first
    }

    private func save() {
        LocalStore.save(payload, module: .tccd, summary: payload.summary,
                        examiner: examiner, patient: patient, context: context)
        dismiss()
    }

    private func go(_ p: Page) {
        focus = nil
        withAnimation(.snappy) { page = p }
    }

    // MARK: Live strip and steps, as on brain death and ASIA

    /// One chip per page: its main value, in the colour of the finding.
    private var strip: some View {
        HStack(spacing: 6) {
            chip(.map, "\(payload.measurements.count)", nil)
            chip(.vasospasm, payload.worstSpasm.map { w in
                w.ratio.map { $0.formatted(.number.precision(.fractionLength(1))) } ?? "\(Int(w.mean.rounded())) cm/s"
            }, payload.worstSpasm?.finding.tint)
            chip(.pressure, payload.worstPressure.map { "\(Int($0.icp.rounded()))" }, payload.worstPressure?.suspicion.tint)
            chip(.sheath, sheathChip, payload.sheathNotUsable == true ? nil : payload.worstSheath?.tint)
            chip(.arrest, "\(payload.arrest.count)/\(TCCD.ArrestSite.allCases.count)", payload.arrest.isEmpty ? nil : payload.arrestVerdict.tint)
        }
        .padding(.horizontal).padding(.vertical, 8)
        .background(BarSurface())
        .dynamicTypeSize(...DynamicTypeSize.xLarge)      // five chips in one row: larger text would be cut off
        .animation(.snappy, value: payload)
        .sensoryFeedback(.selection, trigger: page)
    }

    /// The wider sheath, mm.
    private var sheathChip: String? {
        guard payload.sheathNotUsable != true else { return nil }
        return TCCD.Side.allCases.compactMap { payload.sheathValue($0) }.max().map { $0.formatted(.number.precision(.fractionLength(1))) }
    }

    private func chip(_ p: Page, _ value: String?, _ tint: Color?) -> some View {
        Button { go(p) } label: {
            VStack(spacing: 1) {
                Text(p.title).font(.caption2.weight(.semibold))
                // The pictogram gives way to a long value.
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 4) {
                        Image(systemName: p.icon).font(.caption.weight(.semibold))
                        chipValue(value).fixedSize()
                    }
                    chipValue(value)
                }
            }
            .lineLimit(1).minimumScaleFactor(0.6)
            .padding(.horizontal, 3)
            .frame(maxWidth: .infinity, minHeight: 50)
            .foregroundStyle(OnFill(tint, otherwise: page == p ? .primary : .secondary))
            .background(tint ?? Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.accentColor, lineWidth: page == p ? 3 : 0))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(page == p ? .isSelected : [])
    }

    private func chipValue(_ value: String?) -> some View {
        Text(verbatim: value ?? "–").font(.headline).monospacedDigit().contentTransition(.numericText())
    }

    private var stepBar: some View {
        let last = page == .arrest
        return HStack(spacing: 8) {
            if let previous = page.previous {
                Button { go(previous) } label: {
                    Label("Go back", systemImage: "chevron.left").font(.headline)
                        .frame(minWidth: 110, minHeight: 48)
                        .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: Bedside.corner))
                }
                .buttonStyle(.plain)
            }
            Button { if let next = page.next { go(next) } else { save() } } label: {
                Label(page.nextTitle, systemImage: last ? "checkmark.circle.fill" : "arrow.right.circle.fill")
                    .font(.headline).lineLimit(1).minimumScaleFactor(0.8)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .foregroundStyle(OnFill(last ? .green : .accentColor))
                    .background(last ? Color.green : Color.accentColor, in: RoundedRectangle(cornerRadius: Bedside.corner))
            }
            .buttonStyle(.plain)
            .disabled(last && payload.isEmpty).opacity(last && payload.isEmpty ? 0.4 : 1)
        }
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .padding(.horizontal).padding(.vertical, 4)
        .background(BarSurface())
    }

    /// Pictogram and title at the top of a card.
    private func header(_ title: Text, _ icon: String, _ tint: Color? = nil, subtitle: String? = nil) -> some View {
        HStack(spacing: 12) {
            IconBadge(systemImage: icon, tint: tint ?? .accentColor)
            VStack(alignment: .leading, spacing: 2) {
                title.font(.callout.weight(.semibold))
                if let subtitle { Text(verbatim: subtitle).font(.caption).foregroundStyle(.secondary) }
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: Map

    private var mapPage: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 6) { ForEach(TCCD.Window.allCases) { windowTile($0) } }
                .dynamicTypeSize(...DynamicTypeSize.xLarge)
                .sensoryFeedback(.selection, trigger: window)
            if window.hasSide {
                Picker("Side of the probe", selection: $probeSide) {
                    ForEach(TCCD.Side.allCases) { Text(verbatim: $0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                .onChange(of: probeSide) { _, _ in selected = nil }
            }
            WillisMap(window: window, probeSide: probeSide, selected: $selected)
                .frame(maxWidth: 440)
                .frame(maxWidth: .infinity)
            Label {
                if window == .temporal { Text("As on the screen: probe at the top, front of the head on the left.") } else { Text("As on the screen: probe at the top.") }
            } icon: { Image(systemName: "rectangle.inset.filled.and.person.filled") }
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)       // keeps the legend on the first screen
            legend
            if let selected, let flow = flow(of: selected) {
                siteCard(selected, flow)
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    header(Text("Tap an artery to see its normal values."), "hand.tap.fill")
                    Text(window.probePosition).font(.caption).foregroundStyle(.secondary)
                }
                .bedsideCard()
            }
            MachineSetupPanel(setup: TCCD.setup(window))
        }
        .sensoryFeedback(.selection, trigger: selected)
    }

    private func windowTile(_ w: TCCD.Window) -> some View {
        let on = window == w
        return Button { window = w; selected = nil } label: {
            VStack(spacing: 4) {
                Image(systemName: w.systemImage).font(.title3).frame(height: 24)
                Text(w.title).font(.caption.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.6)
            }
            .padding(.horizontal, 4)
            .frame(maxWidth: .infinity, minHeight: Bedside.tapHeight)
            .foregroundStyle(OnFill(on ? Color.accentColor : nil))
            .background(on ? Color.accentColor : Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: Bedside.corner))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private func flow(of site: TCCD.Site) -> TCCD.Flow? {
        TCCD.expectedFlow(site.vessel, side: site.side, window: window, probeSide: probeSide)
    }

    private var legend: some View {
        HStack(spacing: 14) {
            swatch(.red, "Toward the probe")
            swatch(.blue, "Away from the probe")
        }
        .font(.caption.weight(.semibold))
        .frame(maxWidth: .infinity)
    }
    private func swatch(_ c: Color, _ t: LocalizedStringKey) -> some View {
        HStack(spacing: 6) {
            Capsule().fill(c).frame(width: 22, height: 8)
            Text(t)
        }
    }

    private func siteCard(_ site: TCCD.Site, _ flow: TCCD.Flow) -> some View {
        let v = site.vessel
        let opposite = window.hasSide && site.side != nil && site.side != probeSide
        return VStack(alignment: .leading, spacing: 10) {
            header(Text(verbatim: v.title), window.systemImage, flow.color, subtitle: site.side?.title)
            Label(flow.title, systemImage: "arrow.left.arrow.right").font(.callout.weight(.semibold)).foregroundStyle(flow.color)
            if opposite {
                Label("Seen through the opposite window: deeper than the midline.", systemImage: "ruler").font(.callout)
            } else if let d = v.depth {
                Label("Depth \(d.lowerBound)–\(d.upperBound) mm", systemImage: "ruler").font(.callout)
            }
            if let n = v.normalMean {
                Label("Normal mean velocity < \(n.upperBound) cm/s", systemImage: "speedometer").font(.callout)
            }
            Text(v.hint).font(.caption).foregroundStyle(.secondary)
            Divider()
            fullEntry(site)
            if let mean = payload[site].mean {
                HStack(spacing: 16) {
                    result("Mean", "\(Int(mean.rounded()))", unit: "cm/s")
                    if let pi = payload[site].pulsatilityIndex { result("PI", pi.formatted(.number.precision(.fractionLength(2)))) }
                }
                switch TCCD.level(mean, in: v) {
                case .low?: verdict("Below the usual range", "arrow.down.circle.fill", .orange)
                case .normal?: verdict("Within the normal limits", "checkmark.circle.fill", .green)
                case .high?: verdict("Above the normal limit", "arrow.up.circle.fill", .orange)
                case nil: EmptyView()
                }
            }
            if let pi = payload[site].pulsatilityIndex, let edv = payload[site].edv { pulsatility(pi, edv: edv, in: v) }
        }
        .bedsideCard(tint: flow.color)
        .id(site)
    }

    @ViewBuilder private func pulsatility(_ pi: Double, edv: Double, in vessel: TCCD.Vessel) -> some View {
        if let finding = TCCD.piFinding(pi, edv: edv, in: vessel) {
            Divider()
            Label(finding.title, systemImage: "waveform.path.ecg").font(.callout.weight(.semibold)).foregroundStyle(finding.tint)
            PulsatilityScale(value: pi, tint: finding.tint, lowFlow: finding == .lowFlow)
            Text(finding.meaning(in: vessel)).font(.callout).fixedSize(horizontal: false, vertical: true)
            Text(vessel == .mca ? TCCD.piCutoffs : TCCD.piNormalRange).font(.caption).foregroundStyle(.secondary)
        }
    }

    // MARK: Entry

    @ViewBuilder private func fullEntry(_ site: TCCD.Site) -> some View {
        NumberBoxRow(label: "Systolic peak (PSV)", unit: "cm/s", value: $payload[site].psv,
                     field: Field.site(site, .psv), focus: $focus, wholeNumber: true)
        NumberBoxRow(label: "End diastole (EDV)", unit: "cm/s", value: $payload[site].edv,
                     field: Field.site(site, .edv), focus: $focus, wholeNumber: true)
        meanEntry(site, label: "Mean")
        inconsistency(site)
    }

    /// The mean read on the machine. While it is empty the calculated one is shown in grey and used.
    private func meanEntry(_ site: TCCD.Site, label: LocalizedStringKey) -> some View {
        NumberBoxRow(label: label, unit: "cm/s", value: $payload[site].machineMean,
                     field: Field.site(site, .mean), focus: $focus, wholeNumber: true,
                     suggestion: payload[site].calculatedMean?.rounded())
    }

    @ViewBuilder private func inconsistency(_ site: TCCD.Site) -> some View {
        if payload[site].isImplausible {
            Label("Check the values: they are outside the plausible range.", systemImage: "exclamationmark.triangle.fill")
                .font(.callout).foregroundStyle(.orange)
        } else if payload[site].isInconsistent {
            Label("Check the values: the mean must be between diastole and systolic peak.", systemImage: "exclamationmark.triangle.fill")
                .font(.callout).foregroundStyle(.orange)
        }
    }

    // MARK: Vasospasm

    private var vasospasmPage: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: "MCA vasospasm", systemImage: "divide.circle")
            ForEach(TCCD.Side.allCases) { side in
                VStack(alignment: .leading, spacing: 10) {
                    header(Text(side.mcaTitle), "waveform.path.ecg", payload.mcaSpasm(side)?.tint)
                    meanEntry(.init(.mca, side), label: "MCA mean")
                    meanEntry(.init(.icaNeck, side), label: "Neck ICA mean")
                    inconsistency(.init(.mca, side))
                    if let r = payload.lindegaard(side) {
                        ratio("Lindegaard ratio", r)
                        if let s = payload.mcaSpasm(side) { spasm(s) }
                    } else if payload.veinSpasm(side) == nil, let s = payload.mcaSpasm(side) {
                        spasm(s)
                    }
                    Divider()
                    NumberBoxRow(label: "Basal vein of Rosenthal mean", unit: "cm/s", value: side == .right ? $payload.rosenthalRight : $payload.rosenthalLeft,
                                 field: Field.vein(side), focus: $focus, wholeNumber: true)
                    if (payload.rosenthal(side) ?? 0) > TCCD.implausibleVein {
                        Label("Check the values: they are outside the plausible range.", systemImage: "exclamationmark.triangle.fill")
                            .font(.callout).foregroundStyle(.orange)
                    }
                    if let index = payload.arteriovenousIndex(side) { ratio("Arteriovenous index", index) }
                    if let s = payload.veinSpasm(side) { spasm(s) }
                    if payload.ratiosDisagree(side) {
                        Label("The two indices disagree: the grade follows Lindegaard. Repeat the measurements.", systemImage: "arrow.triangle.2.circlepath")
                            .font(.callout).fixedSize(horizontal: false, vertical: true)
                    }
                }
                .bedsideCard(tint: payload.mcaSpasm(side)?.tint)
            }
            SectionHeader(title: "Sviri ratio (posterior circulation)", systemImage: "divide.circle")
            VStack(alignment: .leading, spacing: 10) {
                header(Text(TCCD.Vessel.basilar.title), "waveform.path.ecg", payload.basilarSpasm?.tint)
                meanEntry(.init(.basilar), label: "Basilar mean")
                meanEntry(.init(.vaV3, .right), label: "Right extracranial vertebral mean")
                meanEntry(.init(.vaV3, .left), label: "Left extracranial vertebral mean")
                if let r = payload.sviri { ratio("Sviri ratio", r) }
                if let s = payload.basilarSpasm { spasm(s) }
            }
            .bedsideCard(tint: payload.basilarSpasm?.tint)
        }
    }

    private func ratio(_ title: LocalizedStringKey, _ r: Double) -> some View {
        result(title, r.formatted(.number.precision(.fractionLength(1))))
    }

    private func spasm(_ s: TCCD.Spasm) -> some View {
        verdictText(s.title, s.systemImage, s.tint)
    }

    // MARK: Pressure

    private var pressurePage: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: "Non-invasive ICP", systemImage: "gauge.with.dots.needle.67percent")
            VStack(alignment: .leading, spacing: 10) {
                NumberBoxRow(label: "Mean arterial pressure", unit: "mmHg", value: $payload.map,
                             field: Field.map, focus: $focus, wholeNumber: true)
            }
            .bedsideCard()
            ForEach(TCCD.Side.allCases) { side in pressureCard(side) }
            SectionHeader(title: "Midline shift", systemImage: "arrow.left.and.right")
            VStack(alignment: .leading, spacing: 10) {
                Text("Distance from the skull to the centre of the third ventricle").font(.callout).foregroundStyle(.secondary)
                NumberBoxRow(label: "From the right", unit: "mm", value: $payload.midlineRight, field: Field.midlineRight, focus: $focus)
                NumberBoxRow(label: "From the left", unit: "mm", value: $payload.midlineLeft, field: Field.midlineLeft, focus: $focus)
                if let s = payload.midlineShift {
                    result("Midline shift", s.formatted(.number.precision(.fractionLength(1))), unit: "mm")
                    if let side = payload.midlineShiftToward { Label(side.towardTitle, systemImage: "arrow.left.and.right").font(.callout.weight(.semibold)) }
                    if s >= TCCD.significantShift { verdict("Significant: confirm with CT", "exclamationmark.triangle.fill", .red) }
                }
            }
            .bedsideCard(tint: payload.midlineShift.flatMap { $0 >= TCCD.significantShift ? .red : nil })
        }
    }

    // MARK: Optic nerve

    private var sheathPage: some View {
        VStack(alignment: .leading, spacing: 14) {
            opticNerveSection
            screenSection
        }
    }

    @ViewBuilder private var opticNerveSection: some View {
        SectionHeader(title: "Optic nerve sheath", systemImage: "eye.fill")
        QuestionCard(title: "Skull-base fracture or eye injury?", systemImage: "bandage.fill", value: $payload.sheathNotUsable, yesIsGood: false)
        if payload.sheathNotUsable == true {
            Label("Do not measure the optic nerve in this patient.", systemImage: "nosign").font(.callout.weight(.semibold))
        } else {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) { ForEach(TCCD.Side.allCases) { eye($0) } }
                Label("Measure the bright band and the nerve, up to the inner edge of the two dark lines.", systemImage: "arrow.left.and.right")
                    .font(.callout).fixedSize(horizontal: false, vertical: true)
                NumberBoxRow(label: "Right eye", unit: "mm", value: $payload.sheathRight, field: Field.sheath(.right), focus: $focus)
                NumberBoxRow(label: "Left eye", unit: "mm", value: $payload.sheathLeft, field: Field.sheath(.left), focus: $focus)
                ForEach(TCCD.Side.allCases) { side in
                    if payload.sheathValue(side) != nil && payload.sheath(side) == nil {
                        Label("Check the values: they are outside the plausible range.", systemImage: "exclamationmark.triangle.fill")
                            .font(.callout).foregroundStyle(.orange)
                    }
                }
                if let worst = payload.worstSheath { verdictText(worst.title, worst.systemImage, worst.tint) }
            }
            .bedsideCard(tint: payload.worstSheath?.tint)
            MachineSetupPanel(setup: TCCD.opticNerveSetup)
        }
    }

    private func eye(_ side: TCCD.Side) -> some View {
        Button { focus = .sheath(side) } label: {
            VStack(spacing: 4) {
                OpticNerveDrawing(diameter: payload.sheath(side) == nil ? nil : payload.sheathValue(side),
                                  tint: payload.sheath(side)?.tint ?? .accentColor)
                    .aspectRatio(0.95, contentMode: .fit)
                // Both eyes keep the line when only one has a first value, so that the drawings stay aligned.
                if payload.sheathBaselineRight != nil || payload.sheathBaselineLeft != nil {
                    Group {
                        if let first = payload.sheathBaseline(side) {
                            Text("First: \(first.formatted(.number.precision(.fractionLength(1)))) mm")
                        } else {
                            Text(verbatim: " ")
                        }
                    }
                    .font(.caption).foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHidden(true)      // the number boxes below carry the same information
    }

    // MARK: High ICP, all signs together

    @ViewBuilder private var screenSection: some View {
        let screen = payload.icpScreen
        SectionHeader(title: "High ICP: signs together", systemImage: "flag.checkered")
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) { ForEach(TCCD.ICPSign.allCases) { signTile($0) } }
            Label(screen.title, systemImage: screen.systemImage).font(.title3.bold())
                .foregroundStyle(OnFill(screen.tint))
                .padding(.horizontal, 12).padding(.vertical, 8)
                .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
                .background(screen.tint, in: RoundedRectangle(cornerRadius: Bedside.corner))
            Label(screen.nextStep, systemImage: "arrow.turn.down.right").font(.callout)
                .fixedSize(horizontal: false, vertical: true)
        }
        .bedsideCard(tint: screen == .incomplete ? nil : screen.tint)
    }

    private func signTile(_ sign: TCCD.ICPSign) -> some View {
        let state = payload.state(sign)
        return VStack(spacing: 4) {
            Image(systemName: state.systemImage).font(.title3).frame(height: 24)
            Text(sign.title).font(.caption.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.6)
        }
        .padding(.horizontal, 4)
        .frame(maxWidth: .infinity, minHeight: 56)
        .foregroundStyle(OnFill(state?.tint))
        .background(state?.tint ?? Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 10))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: sign.title))
        .accessibilityValue(state.spoken)
    }

    private func pressureCard(_ side: TCCD.Side) -> some View {
        let site = TCCD.Site(.mca, side)
        let m = payload[site]
        return VStack(alignment: .leading, spacing: 10) {
            header(Text(side.mcaTitle), "waveform.path.ecg", payload.pressure(side)?.suspicion.tint)
            fullEntry(site)
            if let pi = m.pulsatilityIndex, let edv = m.edv {
                HStack(alignment: .top, spacing: 16) {
                    if let p = payload.pressure(side) {
                        result("nICP", "\(Int(p.icp.rounded()))", unit: "mmHg")
                        result("nCPP", "\(Int(p.cpp.rounded()))", unit: "mmHg")
                    }
                    result("PI", pi.formatted(.number.precision(.fractionLength(2))))
                }
                if let p = payload.pressure(side) {
                    verdictText(p.suspicion.title, p.suspicion.systemImage, p.suspicion.tint)
                } else if payload.map == nil {
                    Label("Enter the mean arterial pressure to estimate nICP.", systemImage: "hand.point.up.left")
                        .font(.callout).foregroundStyle(.secondary)
                }
                pulsatility(pi, edv: edv, in: .mca)
            }
        }
        .bedsideCard(tint: payload.pressure(side)?.suspicion.tint)
    }

    // MARK: Circulatory arrest

    private var arrestPage: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: "Flow arrest", systemImage: "waveform.path")
            ForEach(TCCD.ArrestSite.allCases) { site in
                VStack(alignment: .leading, spacing: 8) {
                    header(Text(site.title), payload.arrest[site.rawValue]?.systemImage ?? "waveform.path", payload.arrest[site.rawValue]?.tint)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 2), spacing: 8) {
                        ForEach(TCCD.FlowPattern.allCases) { p in patternTile(site, p) }
                    }
                    if let p = payload.arrest[site.rawValue] { Text(p.detail).font(.caption).foregroundStyle(.secondary) }
                }
                .bedsideCard(tint: payload.arrest[site.rawValue]?.tint)
            }
            if payload.arrest.values.contains(.noSignal) {
                QuestionCard(title: "Was flow seen earlier through the same window?", systemImage: "eye.fill", value: $payload.windowProven)
            }
            QuestionCard(title: "Same pattern on a second study after at least 30 minutes?", systemImage: "clock.fill", value: $payload.repeatedAfter30Min)
            let v = payload.arrestVerdict
            SectionHeader(title: "Result", systemImage: "flag.checkered")
            Label(v.title, systemImage: v.systemImage).font(.title3.bold())
                .foregroundStyle(OnFill(v.tint))
                .padding(.horizontal, 12).padding(.vertical, 8)
                .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
                .background(v.tint, in: RoundedRectangle(cornerRadius: Bedside.corner))
            Text("Ancillary test: it does not replace the clinical examination and the apnea test.").font(.caption).foregroundStyle(.secondary)
            TextField("Notes", text: $payload.notes, axis: .vertical).textFieldStyle(.roundedBorder)
            ExaminerInline()
        }
        .sensoryFeedback(.selection, trigger: payload.arrest)
    }

    private func patternTile(_ site: TCCD.ArrestSite, _ p: TCCD.FlowPattern) -> some View {
        let on = payload.arrest[site.rawValue] == p
        return Button { payload.arrest[site.rawValue] = on ? nil : p } label: {
            VStack(spacing: 6) {
                WaveformIcon(pattern: p)
                    .stroke(on ? AnyShapeStyle(OnFill(Color.accentColor)) : AnyShapeStyle(Color.accentColor),
                            style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                    .frame(height: 44)
                Text(p.title).font(.callout.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.7)
            }
            .padding(8)
            .frame(maxWidth: .infinity)
            .foregroundStyle(OnFill(on ? Color.accentColor : nil))
            .background(on ? Color.accentColor : Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        .accessibilityHint(Text(p.detail))
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    // MARK: Small pieces

    private func result(_ title: LocalizedStringKey, _ value: String, unit: String? = nil) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(verbatim: value).font(.system(.title, design: .rounded).bold()).monospacedDigit()
                if let unit { Text(verbatim: unit).font(.caption).foregroundStyle(.secondary) }
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func verdict(_ title: LocalizedStringKey, _ icon: String, _ tint: Color) -> some View {
        verdictLabel(Text(title), icon, tint)
    }
    /// For text already localised in NeuroCore.
    private func verdictText(_ title: String, _ icon: String, _ tint: Color) -> some View {
        verdictLabel(Text(verbatim: title), icon, tint)
    }
    private func verdictLabel(_ title: Text, _ icon: String, _ tint: Color) -> some View {
        Label { title } icon: { Image(systemName: icon) }
            .font(.callout.weight(.semibold)).fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 10).padding(.vertical, 6)
            .frame(maxWidth: .infinity, minHeight: 44)
            .foregroundStyle(OnFill(tint)).background(tint, in: RoundedRectangle(cornerRadius: 10))
    }
}

extension TCCD.PIFinding {
    var tint: Color {
        switch self {
        case .low: return .teal
        case .normal: return .green
        case .raised: return .orange
        case .lowFlow: return .red
        }
    }
}

/// Bands of the pulsatility index with a marker on the measured value. Each band has a fixed width, so the scale is not linear.
private struct PulsatilityScale: View {
    let value: Double
    let tint: Color
    /// The last band is red only for low flow, which also needs a low diastolic velocity.
    let lowFlow: Bool
    private struct Band { let from, to: Double; let width: CGFloat; let color: Color }
    private static let bands = [
        Band(from: 0.2, to: TCCD.lowPI, width: 0.22, color: .teal),
        Band(from: TCCD.lowPI, to: TCCD.highPI, width: 0.38, color: .green),
        Band(from: TCCD.highPI, to: TCCD.alarmPI, width: 0.14, color: .orange),
        Band(from: TCCD.alarmPI, to: 2.5, width: 0.26, color: .red)
    ]
    /// 0…1 along the bar.
    private static func position(_ v: Double) -> CGFloat {
        var x: CGFloat = 0
        for b in bands {
            if v <= b.to { return x + b.width * CGFloat(max(0, (v - b.from) / (b.to - b.from))) }
            x += b.width
        }
        return 1
    }
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            HStack(spacing: 0) {
                ForEach(Self.bands.indices, id: \.self) { i in
                    Rectangle().fill((i == Self.bands.count - 1 && !lowFlow ? Color.orange : Self.bands[i].color).opacity(0.55)).frame(width: w * Self.bands[i].width)
                }
            }
            .frame(height: 12).clipShape(Capsule()).offset(y: 14)
            Image(systemName: "arrowtriangle.down.fill").font(.system(size: 14)).foregroundStyle(tint)
                .position(x: min(max(w * Self.position(value), 7), w - 7), y: 6)
            ForEach([TCCD.lowPI, TCCD.highPI, TCCD.alarmPI], id: \.self) { limit in
                Text(verbatim: limit.formatted(.number.precision(.fractionLength(1))))
                    .font(.system(size: 12, weight: .semibold)).monospacedDigit().foregroundStyle(.secondary)
                    .position(x: w * Self.position(limit), y: 36)
            }
        }
        .frame(height: 44)
        .accessibilityHidden(true)      // the texts next to it say the same
    }
}

extension TCCD.Flow {
    var color: Color {
        switch self {
        case .toward: return .red
        case .away: return .blue
        case .both: return .purple
        }
    }
}

extension TCCD.Window {
    var systemImage: String {
        switch self {
        case .temporal: return "ear.fill"
        case .orbital: return "eye.fill"
        case .suboccipital: return "brain.head.profile"
        case .submandibular: return "mouth.fill"
        }
    }
}

extension TCCD.Spasm {
    var tint: Color {
        switch self {
        case .unlikely: return .green
        case .hyperaemia: return .teal
        case .ratioOnly, .needsNeckVessel, .mild: return .orange
        case .suspected, .moderate, .severe: return .red
        }
    }
    var systemImage: String {
        switch self {
        case .unlikely: return "checkmark.circle.fill"
        case .hyperaemia: return "arrow.up.circle.fill"
        case .needsNeckVessel: return "hand.point.up.left.fill"
        case .ratioOnly, .suspected, .mild, .moderate, .severe: return "exclamationmark.triangle.fill"
        }
    }
}

extension TCCD.ICPSuspicion {
    var tint: Color {
        switch self {
        case .unlikely: return .green
        case .borderline: return .orange
        case .suspected: return .red
        }
    }
    var systemImage: String {
        switch self {
        case .unlikely: return "checkmark.circle.fill"
        case .borderline: return "exclamationmark.circle.fill"
        case .suspected: return "exclamationmark.triangle.fill"
        }
    }
}

extension TCCD.FlowPattern {
    var tint: Color {
        switch self {
        case .forward: return .teal
        case .oscillating, .spikes: return .red
        case .noSignal: return .orange
        }
    }
    var systemImage: String {
        switch self {
        case .forward: return "arrow.right"
        case .oscillating: return "arrow.left.arrow.right"
        case .spikes: return "waveform.path.ecg"
        case .noSignal: return "nosign"
        }
    }
}

extension TCCD.ArrestVerdict {
    var tint: Color {
        switch self {
        case .incomplete: return .gray
        case .flowPresent: return .teal
        case .windowNotProven, .repeatNeeded: return .orange
        case .compatible: return .red
        }
    }
    var systemImage: String {
        switch self {
        case .incomplete: return "hourglass"
        case .flowPresent: return "arrow.right.circle.fill"
        case .windowNotProven: return "questionmark.circle.fill"
        case .repeatNeeded: return "clock.fill"
        case .compatible: return "exclamationmark.triangle.fill"
        }
    }
}

// MARK: - Circle of Willis

/// Simplified drawing in a 100 × 128 space, front at the top, patient's right on the left. `DopplerScreen` turns it into the view of each window.
/// `dx` is the distance from the midline; paths run from the heart outward, so arrows show the normal flow.
private struct WillisSegment: Identifiable {
    let label: String
    /// nil = drawn for orientation only.
    let vessel: TCCD.Vessel?
    let side: TCCD.Side?
    var points: [CGPoint]        // start, control, end, control, end…
    var labelAt: CGPoint

    var id: String { label + (side?.rawValue ?? "") }
    var site: TCCD.Site? { vessel.map { TCCD.Site($0, side) } }

    private static func paired(_ label: String, _ vessel: TCCD.Vessel?, _ pts: [(CGFloat, CGFloat)], _ at: (CGFloat, CGFloat)) -> [WillisSegment] {
        TCCD.Side.allCases.map { side in
            func p(_ q: (CGFloat, CGFloat)) -> CGPoint { CGPoint(x: side == .right ? 50 - q.0 : 50 + q.0, y: q.1) }
            return WillisSegment(label: label, vessel: vessel, side: side, points: pts.map(p), labelAt: p(at))
        }
    }

    static let all: [WillisSegment] = {
        var out: [WillisSegment] = []
        out += paired("ICA neck", .icaNeck, [(30, 104), (31, 93), (28, 86)], (19, 99))
        // Before the siphon, so that the whole bend of the siphon stays visible.
        out += paired("OA", .ophthalmic, [(20, 63), (26, 46), (20.5, 21)], (29, 33))
        out += paired("ICA siphon", .icaSiphon, [(28, 86), (22, 76), (23, 70), (24, 64), (17, 62)], (38, 74))
        out += paired("ICA", .icaTerminal, [(17, 62), (13, 60), (13, 54)], (8, 58))
        out += paired("M1", .mca, [(13, 54), (20, 49), (28, 52)], (21.5, 45.5))
        out += paired("M2", .mcaM2, [(28, 52), (35, 54), (37, 46)], (33, 58))
        out += paired("M3", nil, [(37, 46), (38.5, 39), (35, 33)], (31, 39))
        out += paired("A1", .aca, [(13, 54), (9, 46), (3.5, 44)], (11.5, 42))
        out += paired("A2", .acaA2, [(3.5, 44), (3, 38), (3, 31)], (9, 36))
        out += paired("A3", nil, [(3, 31), (3, 24), (6, 19)], (10.5, 24))
        out += paired("PCom", nil, [(13, 58), (9, 66), (11, 73)], (3, 68))
        out += paired("P1", .pcaP1, [(0, 79), (6, 79), (11, 73)], (7, 84))
        out += paired("P2", .pcaP2, [(11, 73), (18, 76), (18, 86)], (23, 80))
        out += paired("P3", nil, [(18, 86), (18, 94), (13, 100)], (20.5, 97))
        out += paired("V4", .vaV4, [(9, 109), (5, 105), (0, 98)], (9.5, 104))
        out += paired("V3", .vaV3, [(16, 116), (17, 109), (9, 109)], (20.5, 111))
        out.append(WillisSegment(label: "BA", vessel: .basilar, side: nil,
                                 points: [CGPoint(x: 50, y: 98), CGPoint(x: 50, y: 88), CGPoint(x: 50, y: 79)], labelAt: CGPoint(x: 45.5, y: 90)))
        out.append(WillisSegment(label: "ACom", vessel: nil, side: nil,
                                 points: [CGPoint(x: 46.5, y: 44), CGPoint(x: 50, y: 44), CGPoint(x: 53.5, y: 44)], labelAt: CGPoint(x: 50, y: 51)))
        return out
    }()
}

private extension TCCD.Window {
    /// The screen shows only the side of the probe.
    var isOneSided: Bool { self == .orbital || self == .submandibular }
}

/// The map as the ultrasound screen shows it: probe at the top. In the temporal window the front of the head is on the left
/// for both sides, because the marker of the probe points to the front (Bartels, EFSUMB Course Book ch. 42, 2024).
struct DopplerScreen {
    let window: TCCD.Window
    let probeSide: TCCD.Side

    var size: CGSize {
        switch window {
        case .temporal: return CGSize(width: 120, height: 100)
        case .orbital: return CGSize(width: 100, height: 74)
        case .suboccipital: return CGSize(width: 100, height: 64)
        case .submandibular: return CGSize(width: 100, height: 60)
        }
    }
    /// From the drawing space to the screen.
    func map(_ p: CGPoint) -> CGPoint {
        switch window {
        case .temporal: return CGPoint(x: p.y, y: probeSide == .right ? p.x : 100 - p.x)
        case .orbital: return CGPoint(x: centred(p.x, 21), y: p.y * 0.8)
        case .suboccipital: return CGPoint(x: p.x, y: 128 - p.y)
        case .submandibular: return CGPoint(x: centred(p.x, 30), y: 16 + (104 - p.y) * 2)
        }
    }
    /// Brings a vertical line of the probe side, `dx` from the midline, to the middle of the screen.
    private func centred(_ x: CGFloat, _ dx: CGFloat) -> CGFloat { x + (probeSide == .right ? dx : -dx) }

    fileprivate func map(_ s: WillisSegment) -> WillisSegment {
        var out = s
        out.points = s.points.map { map($0) }
        out.labelAt = map(s.labelAt)
        return out
    }
    /// Arteries of other windows are drawn in grey for orientation only where they help.
    fileprivate func shows(_ s: WillisSegment) -> Bool {
        switch window {
        case .temporal: return s.vessel.map { $0.window == .temporal } ?? true
        case .suboccipital: return s.vessel.map { [.temporal, .suboccipital].contains($0.window) } ?? true
        case .orbital, .submandibular: return s.vessel?.window == window && s.side == probeSide      // one side only
        }
    }
}

private struct SegmentShape: Shape {
    let points: [CGPoint]
    /// Width of the screen in drawing units.
    let units: CGFloat
    func path(in rect: CGRect) -> Path {
        let k = rect.width / units
        func s(_ p: CGPoint) -> CGPoint { CGPoint(x: rect.minX + p.x * k, y: rect.minY + p.y * k) }
        var path = Path()
        guard let first = points.first else { return path }
        path.move(to: s(first))
        for i in stride(from: 1, to: points.count - 1, by: 2) { path.addQuadCurve(to: s(points[i + 1]), control: s(points[i])) }
        return path
    }
}

/// Small arrowhead at the middle of a segment, along the flow.
private struct FlowArrow: Shape {
    let points: [CGPoint]
    let units: CGFloat
    func path(in rect: CGRect) -> Path {
        let whole = SegmentShape(points: points, units: units).path(in: rect)
        guard let a = whole.trimmedPath(from: 0, to: 0.45).currentPoint,
              let b = whole.trimmedPath(from: 0, to: 0.6).currentPoint else { return Path() }
        let angle = atan2(b.y - a.y, b.x - a.x), r = rect.width * 1.3 / units
        func p(_ d: CGFloat, _ turn: CGFloat) -> CGPoint { CGPoint(x: b.x + d * cos(angle + turn), y: b.y + d * sin(angle + turn)) }
        var path = Path()
        path.move(to: p(r, 2.4)); path.addLine(to: p(r * 0.6, 0)); path.addLine(to: p(r, -2.4))
        return path
    }
}

struct WillisMap: View {
    let window: TCCD.Window
    let probeSide: TCCD.Side
    @Binding var selected: TCCD.Site?

    private func flow(_ s: WillisSegment) -> TCCD.Flow? {
        s.vessel.flatMap { TCCD.expectedFlow($0, side: s.side, window: window, probeSide: probeSide) }
    }

    private var screen: DopplerScreen { DopplerScreen(window: window, probeSide: probeSide) }

    var body: some View {
        let screen = self.screen
        let shown = WillisSegment.all.filter { screen.shows($0) }
        return GeometryReader { geo in
            let k = geo.size.width / screen.size.width
            ZStack {
                Color(white: 0.05)
                beam(k)
                head(k)
                ForEach(shown.filter { flow($0) == nil }) { segment(screen.map($0), nil, k) }
                ForEach(shown.filter { flow($0) != nil }) { segment(screen.map($0), flow($0), k) }
                sideNames(k)
            }
        }
        .aspectRatio(screen.size.width / screen.size.height, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: Bedside.corner))
        .overlay(RoundedRectangle(cornerRadius: Bedside.corner).stroke(Color.secondary.opacity(0.4), lineWidth: 1))
        .environment(\.colorScheme, .dark)               // like the ultrasound screen, also in the light appearance
        .id("\(window.rawValue)-\(probeSide.rawValue)")   // the arteries jump to the new view instead of crossing the drawing
        .transition(.opacity)
        .animation(.snappy, value: selected)
        .dynamicTypeSize(...DynamicTypeSize.large)       // the drawing does not grow with the text; the card below does
    }

    /// Skull, eyes and, in the temporal window, the midbrain.
    private func head(_ k: CGFloat) -> some View {
        let screen = self.screen
        func scaled(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            let p = screen.map(CGPoint(x: x, y: y))
            return CGPoint(x: p.x * k, y: p.y * k)
        }
        func ellipse(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> Path {
            let c = scaled(x, y), turned = window == .temporal
            let w = (turned ? ry : rx) * k, h = (turned ? rx : ry) * k
            return Path(ellipseIn: CGRect(x: c.x - w, y: c.y - h, width: 2 * w, height: 2 * h))
        }
        return ZStack {
            if !window.isOneSided { ellipse(50, 64, 46, 58).stroke(Color(white: 0.5), lineWidth: 2) }
            if window != .submandibular {
                ForEach(window == .orbital ? [probeSide == .right ? 30.0 : 70.0] : [30.0, 70.0], id: \.self) { x in
                    ellipse(x, 14, 7.5, 7.5).stroke(Color(white: 0.5), lineWidth: 1.5)
                }
            }
            if window == .temporal {
                ForEach([44.0, 56.0], id: \.self) { x in ellipse(x, 88, 7, 8).fill(Color(white: 0.06)) }
            }
        }
        .accessibilityHidden(true)
    }

    private func sideNames(_ k: CGFloat) -> some View {
        ZStack {
            if window == .temporal {
                name(probeSide == .right ? "Right" : "Left", 90, 20, k)
                name(probeSide == .right ? "Left" : "Right", 90, 82, k)
                name("Front", 12, 5, k)
                name("Back", 107, 5, k)
            } else if window.isOneSided {
                name(probeSide == .right ? "Right" : "Left", 12, 6, k)
            } else {
                name("Right", 10, 5, k)
                name("Left", 90, 5, k)
            }
        }
        .font(.caption.bold()).foregroundStyle(Color(white: 0.75))
        .accessibilityHidden(true)
    }
    private func name(_ t: LocalizedStringKey, _ x: CGFloat, _ y: CGFloat, _ k: CGFloat) -> some View {
        Text(t).fixedSize().position(x: x * k, y: y * k)
    }

    /// Probe position and the point it looks at, on the screen.
    private var probe: (at: CGPoint, target: CGPoint) {
        func side(_ dx: CGFloat, _ y: CGFloat) -> CGPoint { screen.map(CGPoint(x: probeSide == .right ? 50 - dx : 50 + dx, y: y)) }
        func middle(_ y: CGFloat) -> CGPoint { screen.map(CGPoint(x: 50, y: y)) }
        switch window {
        case .temporal: return (side(47, 60), side(-46, 60))
        case .orbital: return (side(21, 3), side(21, 92))
        case .suboccipital: return (middle(124), middle(66))
        case .submandibular: return (side(30, 110.5), side(30, 82))
        }
    }

    /// The sector scanned by the probe.
    private func beam(_ k: CGFloat) -> some View {
        let (a, t) = probe
        let angle = atan2(t.y - a.y, t.x - a.x), d = hypot(t.x - a.x, t.y - a.y)
        let half: CGFloat
        switch window {
        case .temporal, .suboccipital: half = 0.72
        case .orbital, .submandibular: half = 0.5
        }
        return ZStack {
            Path { p in
                p.move(to: CGPoint(x: a.x * k, y: a.y * k))
                p.addArc(center: CGPoint(x: a.x * k, y: a.y * k), radius: d * k,
                         startAngle: .radians(angle - half), endAngle: .radians(angle + half), clockwise: false)
                p.closeSubpath()
            }
            .fill(Color(white: 0.18))
            RoundedRectangle(cornerRadius: 1.5 * k).fill(Color.white)
                .frame(width: 4 * k, height: 11 * k)
                .rotationEffect(.radians(angle))
                .position(x: a.x * k, y: a.y * k)
        }
        .accessibilityHidden(true)
    }

    @ViewBuilder private func segment(_ s: WillisSegment, _ flow: TCCD.Flow?, _ k: CGFloat) -> some View {
        let units = screen.size.width
        let shape = SegmentShape(points: s.points, units: units)
        let isSelected = selected != nil && selected == s.site
        if let flow, let site = s.site {
            ZStack {
                if isSelected {
                    shape.stroke(Color.yellow, style: StrokeStyle(lineWidth: 7.5 * k, lineCap: .round))
                }
                shape.stroke(style(flow, s), style: StrokeStyle(lineWidth: 4.4 * k, lineCap: .round))
                FlowArrow(points: s.points, units: units).stroke(Color.white, style: StrokeStyle(lineWidth: 0.9 * k, lineCap: .round, lineJoin: .round))
                label(s, k).foregroundStyle(Color.primary)
            }
            .contentShape(SegmentHitShape(points: s.points, units: units, width: 9))
            .onTapGesture { selected = isSelected ? nil : site }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: [site.vessel.title, site.side?.title].compactMap { $0 }.joined(separator: ", ")))
            .accessibilityValue(Text(verbatim: flow.title))
            .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
            .accessibilityAction { selected = isSelected ? nil : site }
        } else {
            ZStack {
                shape.stroke(Color(white: 0.42), style: StrokeStyle(lineWidth: 1.8 * k, lineCap: .round))
                if window == .temporal && (s.vessel == nil || s.vessel?.window == .temporal) { label(s, k).foregroundStyle(Color.secondary) }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }

    private func label(_ s: WillisSegment, _ k: CGFloat) -> some View {
        Text(LocalizedStringKey(s.label)).font(.system(size: (window == .temporal ? 3.9 : 3.5) * k, weight: .bold))
            .fixedSize()
            .position(x: s.labelAt.x * k, y: s.labelAt.y * k)
    }

    /// Bidirectional segments fade from the colour of their first part to that of the last.
    private func style(_ flow: TCCD.Flow, _ s: WillisSegment) -> AnyShapeStyle {
        guard flow == .both, let a = s.points.first, let b = s.points.last else { return AnyShapeStyle(flow.color) }
        let h = screen.size.width, v = screen.size.height
        let inverted = window == .temporal && s.side != probeSide
        let colors: [Color] = inverted ? [.blue, .red] : [.red, .blue]
        return AnyShapeStyle(LinearGradient(colors: colors, startPoint: UnitPoint(x: a.x / h, y: a.y / v),
                                            endPoint: UnitPoint(x: b.x / h, y: b.y / v)))
    }
}

/// Wider than the drawn line, so a finger can hit it.
private struct SegmentHitShape: Shape {
    let points: [CGPoint]
    let units: CGFloat
    let width: CGFloat
    func path(in rect: CGRect) -> Path {
        SegmentShape(points: points, units: units).path(in: rect)
            .strokedPath(StrokeStyle(lineWidth: width * rect.width / units, lineCap: .round))
    }
}

/// Schematic Doppler traces, two beats, with the baseline.
private struct WaveformIcon: Shape {
    let pattern: TCCD.FlowPattern
    func path(in rect: CGRect) -> Path {
        let base = rect.minY + rect.height * 0.62
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: base)); p.addLine(to: CGPoint(x: rect.maxX, y: base))
        let beat: [(CGFloat, CGFloat)]        // x 0…1, height above the baseline as a fraction of the box
        switch pattern {
        case .forward: beat = [(0, 0.2), (0.12, 0.55), (0.3, 0.42), (0.45, 0.36), (1, 0.2)]
        case .oscillating: beat = [(0, 0), (0.12, 0.5), (0.35, 0), (0.55, -0.3), (0.9, 0), (1, 0)]
        case .spikes: beat = [(0, 0), (0.3, 0), (0.36, 0.35), (0.42, 0), (1, 0)]
        case .noSignal: return p
        }
        let w = rect.width / 2
        for b in 0..<2 {
            for (i, q) in beat.enumerated() {
                let pt = CGPoint(x: rect.minX + (CGFloat(b) + q.0) * w, y: base - q.1 * rect.height)
                if b == 0 && i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
            }
        }
        return p
    }
}
