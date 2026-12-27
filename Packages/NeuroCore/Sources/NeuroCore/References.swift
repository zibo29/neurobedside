import Foundation

/// Verification status of a bibliographic reference, as checked when the app content was written.
/// The goal is to be explicit about what was checked against a primary/indexed source
/// and what was not, so a clinical reviewer knows exactly what to double-check.
public enum VerificationStatus: String, Codable, Sendable {
    /// Title, journal, year, volume, pages and DOI checked against PubMed/PMC/publisher.
    case verified
    /// Title, authors, journal and year checked; volume/pages taken from the authors' knowledge, not re-checked.
    case partiallyVerified
    /// Not checked against a primary source.
    case notVerified
}

public struct Reference: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let citation: String
    public let doi: String?
    public let status: VerificationStatus
    public let note: String?

    public init(id: String, citation: String, doi: String? = nil, status: VerificationStatus, note: String? = nil) {
        self.id = id
        self.citation = citation
        self.doi = doi
        self.status = status
        self.note = note
    }
}

/// Central bibliography. Every scale item, help guide and classification rule points here by `id`.
/// Status reflects the verification pass done on 2026-12-09 (see docs/REFERENCES.md).
public enum Bibliography {
    public static let teasdale1974 = Reference(
        id: "teasdale1974",
        citation: "Teasdale G, Jennett B. Assessment of coma and impaired consciousness. A practical scale. Lancet. 1974;2(7872):81-84.",
        doi: "10.1016/S0140-6736(74)91639-0",
        status: .partiallyVerified)

    public static let teasdale2014 = Reference(
        id: "teasdale2014",
        citation: "Teasdale G, Maas A, Lecky F, Manley G, Stocchetti N, Murray G. The Glasgow Coma Scale at 40 years: standing the test of time. Lancet Neurol. 2014;13(8):844-854.",
        doi: "10.1016/S1474-4422(14)70120-6",
        status: .partiallyVerified)

    public static let glasgowStructured = Reference(
        id: "gcsOrg",
        citation: "Institute of Neurological Sciences NHS Greater Glasgow and Clyde. Glasgow Coma Scale: structured approach to assessment. glasgowcomascale.org (accessed 2026-12-09).",
        status: .partiallyVerified,
        note: "Official site of the GCS authors; terminology (sound/pressure, NT) follows the 2014 structured approach.")

    public static let brennan2018 = Reference(
        id: "brennan2018",
        citation: "Brennan PM, Murray GD, Teasdale GM. Simplifying the use of prognostic information in traumatic brain injury. Part 1: The GCS-Pupils score: an extended index of clinical severity. J Neurosurg. 2018;128(6):1612-1620.",
        doi: "10.3171/2017.12.JNS172780",
        status: .partiallyVerified)

    public static let wijdicks2005 = Reference(
        id: "wijdicks2005",
        citation: "Wijdicks EFM, Bamlet WR, Maramattom BV, Manno EM, McClelland RL. Validation of a new coma scale: the FOUR score. Ann Neurol. 2005;58(4):585-593.",
        doi: "10.1002/ana.20611",
        status: .verified,
        note: "Checked on PubMed (PMID 16178024) and against the full text; item definitions and Figure legend used verbatim-equivalent.")

    public static let giacino2004 = Reference(
        id: "giacino2004",
        citation: "Giacino JT, Kalmar K, Whyte J. The JFK Coma Recovery Scale-Revised: measurement characteristics and diagnostic utility. Arch Phys Med Rehabil. 2004;85(12):2020-2029.",
        doi: "10.1016/j.apmr.2004.02.033",
        status: .verified,
        note: "Checked against the full text in resources/articles (2026-12-09).")

    public static let crsrManual2020 = Reference(
        id: "crsrManual2020",
        citation: "Giacino JT, Kalmar K. Coma Recovery Scale-Revised: Administration and Scoring Guidelines (CRS-R ©2004, updated 2020). Shirley Ryan AbilityLab Rehabilitation Measures Database.",
        status: .verified,
        note: "Item procedures/criteria in this app were checked against this manual. CRS-R is copyrighted: see docs/REGULATORY.md.")

    public static let bodien2023 = Reference(
        id: "bodien2023",
        citation: "Bodien YG, Vora I, Barra A, Chiang K, Chatelle C, Goostrey K, et al. Feasibility and validity of the Coma Recovery Scale-Revised for Accelerated Standardized Testing: a practical assessment tool for detecting consciousness in the intensive care unit. Ann Neurol. 2023;94(5):919-924.",
        doi: "10.1002/ana.26740",
        status: .verified,
        note: "PMID 37488068, PMCID PMC10701693. Acute TBI, n=45 analysed; kappa vs CRS-R 0.68; sens 81%, spec 89%; mean 6.5 min. Figure 1 = CRSR-FAST record form (item order, MCS-/MCS+/eMCS markers, confounders, completion codes).")

    public static let crsrFastManual = Reference(
        id: "crsrFastManual",
        citation: "Bodien YG, Giacino JT. CRSR-FAST (Coma Recovery Scale-Revised For Accelerated Standardized Testing): Administration and Scoring Manual and Record Form. Supplementary Information to Bodien et al., Ann Neurol 2023;94(5):919-924 (ana26740-sup-0001).",
        doi: "10.1002/ana.26740",
        status: .verified,
        note: "Read in full 2026-12-09. Source of item procedures, scoring criteria, stop rule, AFP, confounders and completion codes in this app.")

    public static let franco2026 = Reference(
        id: "intheicu",
        citation: "Franco J. CRS-R FAST. In the ICU with Jessie (web resource), intheicuwithjessie.com/coma-recovery-scale-crsr-fast (accessed 2026-12-09).",
        status: .verified,
        note: "Secondary educational source; used for item list/order and binary output, cross-checked with Bodien 2023.")

    public static let giacino2002 = Reference(
        id: "giacino2002",
        citation: "Giacino JT, Ashwal S, Childs N, et al. The minimally conscious state: definition and diagnostic criteria. Neurology. 2002;58(3):349-353.",
        doi: "10.1212/WNL.58.3.349",
        status: .partiallyVerified)

    public static let giacino2018 = Reference(
        id: "giacino2018",
        citation: "Giacino JT, Katz DI, Schiff ND, et al. Practice guideline update recommendations summary: disorders of consciousness. Report of the AAN, ACRM and NIDILRR. Neurology. 2018;91(10):450-460.",
        doi: "10.1212/WNL.0000000000005926",
        status: .verified,
        note: "Checked against the full text in resources/articles (2026-12-09).")

    public static let kondziella2020 = Reference(
        id: "kondziella2020",
        citation: "Kondziella D, Bender A, Diserens K, et al. European Academy of Neurology guideline on the diagnosis of coma and other disorders of consciousness. Eur J Neurol. 2020;27(5):741-756.",
        doi: "10.1111/ene.14151",
        status: .verified,
        note: "Checked against the full text in resources/articles (2026-12-09).")

    public static let laureys2010 = Reference(
        id: "laureys2010",
        citation: "Laureys S, Celesia GG, Cohadon F, et al. Unresponsive wakefulness syndrome: a new name for the vegetative state or apallic syndrome. BMC Med. 2010;8:68.",
        doi: "10.1186/1741-7015-8-68",
        status: .verified,
        note: "Checked against the full text in resources/articles (2026-12-09).")

    public static let bruno2011 = Reference(
        id: "bruno2011",
        citation: "Bruno MA, Vanhaudenhuyse A, Thibaut A, Moonen G, Laureys S. From unresponsive wakefulness to minimally conscious PLUS and functional locked-in syndromes: recent advances in our understanding of disorders of consciousness. J Neurol. 2011;258(7):1373-1384.",
        doi: "10.1007/s00415-011-6114-x",
        status: .partiallyVerified)

    public static let bodien2022 = Reference(
        id: "bodien2022",
        citation: "Bodien YG, Katz DI, Schiff ND, Giacino JT. Behavioral assessment of patients with disorders of consciousness. Semin Neurol. 2022;42(3):249-258.",
        doi: "10.1055/s-0042-1756298",
        status: .verified,
        note: "Table 3: CRS-R items defining MCS-, MCS+ and eMCS (used for subcategory mapping).")

    public static let wannez2017 = Reference(
        id: "wannez2017",
        citation: "Wannez S, Heine L, Thonnard M, Gosseries O, Laureys S. The repetition of behavioral assessments in diagnosis of disorders of consciousness. Ann Neurol. 2017;81(6):883-889.",
        doi: "10.1002/ana.24962",
        status: .verified,
        note: "Volume/pages confirmed in the reference list of Bodien 2023.")

    public static let schiff2015 = Reference(
        id: "schiff2015",
        citation: "Schiff ND. Cognitive motor dissociation following severe brain injuries. JAMA Neurol. 2015;72(12):1413-1415.",
        doi: "10.1001/jamaneurol.2015.2899",
        status: .verified,
        note: "Checked against the full text in resources/articles (2026-12-09).")

    public static let claassen2019 = Reference(
        id: "claassen2019",
        citation: "Claassen J, Doyle K, Matory A, et al. Detection of brain activation in unresponsive patients with acute brain injury. N Engl J Med. 2019;380(26):2497-2505.",
        doi: "10.1056/NEJMoa1812757",
        status: .verified,
        note: "Checked against the full text in resources/articles (2026-12-09).")

    public static let bodien2025 = Reference(
        id: "bodien2025",
        citation: "Bodien YG, Busl KM, Chang CWJ, et al. Disorders of consciousness diagnosis, interventions, and prognostication for the intensivist: report of the 2025 ISICEM roundtable. Intensive Care Med. 2026;52:42-62 (published online 2025).",
        doi: "10.1007/s00134-025-08224-1",
        status: .verified,
        note: "PMID 41396553 (PMC12852174); full text in resources/articles. Confounders, serial assessment, CMD 15-25%.")

    public static let golden2022 = Reference(
        id: "golden2022",
        citation: "Golden K, Erler KS, Wong J, Giacino JT, Bodien YG. Should consistent command-following be added to the criteria for emergence from the minimally conscious state? Arch Phys Med Rehabil. 2022;103(9):1870-1873.",
        doi: "10.1016/j.apmr.2022.03.010",
        status: .verified,
        note: "Citation checked on PMC9452458; preprint (medRxiv 10.1101/2021.11.30.21265893) in resources/articles. Proposal, not yet an accepted criterion.")

    public static let aguilarFuentes2024 = Reference(
        id: "aguilarFuentes2024",
        citation: "Aguilar-Fuentes V, Orozco-Puga P, Jiménez-Ruiz A. The Glasgow Coma Scale: 50-year anniversary. Neurol Sci. 2024;45:2899-2901.",
        doi: "10.1007/s10072-024-07432-9",
        status: .verified,
        note: "Historical review; full text in resources/articles.")

    public static let all: [Reference] = [
        teasdale1974, teasdale2014, glasgowStructured, brennan2018, wijdicks2005,
        giacino2004, crsrManual2020, bodien2023, crsrFastManual, franco2026,
        giacino2002, giacino2018, kondziella2020, laureys2010, bruno2011, bodien2022,
        wannez2017, schiff2015, claassen2019, bodien2025, golden2022, aguilarFuentes2024
    ]

    public static func reference(_ id: String) -> Reference? { (all + PathologyReferences.all + SedationReferences.all + PostAnoxicReferences.all + NeuroTraumaReferences.all + StrokeReferences.all + TCCDReferences.all + EpilepsyReferences.all + ESUSReferences.all + AntithromboticReferences.all).first { $0.id == id } }
}
