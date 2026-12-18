import Foundation

/// References for the modified Fisher scale, ISNCSCI/ASIA and brain death modules (added in 0.1.2).
public enum NeuroTraumaReferences {
    public static let frontera2006 = Reference(
        id: "frontera2006",
        citation: "Frontera JA, Claassen J, Schmidt JM, et al. Prediction of symptomatic vasospasm after subarachnoid hemorrhage: the modified Fisher scale. Neurosurgery. 2006;59(1):21-27.",
        status: .partiallyVerified,
        note: "PubMed 16823296 abstract: scale based on thick cisternal SAH and bilateral IVH; crude OR for symptomatic vasospasm vs grade 0–1: 1.6 (grade 2), 1.6 (grade 3), 2.2 (grade 4). Exact grade wording from secondary sources (Radiopaedia); full text not re-checked. DOI not verified, so not shown.")
    public static let greer2023 = Reference(
        id: "greer2023",
        citation: "Greer DM, Kirschen MP, Lewis A, et al. Pediatric and adult brain death/death by neurologic criteria determination: consensus guideline (AAN/AAP/CNS/SCCM). Neurology. 2023;101(24):1112-1132.",
        status: .partiallyVerified,
        note: "PubMed 37821233. Content used through the IBCC summary (prerequisites, exam, apnea test PaCO2 ≥ 60 mmHg and pH ≤ 7.30, +20 mmHg in chronic hypercapnia, ancillary tests). Volume/pages and thresholds not re-checked against the full text.")
    public static let greer2020 = Reference(
        id: "greer2020",
        citation: "Greer DM, Shemie SD, Lewis A, et al. Determination of brain death/death by neurologic criteria: the World Brain Death Project. JAMA. 2020;324(11):1078-1097.",
        status: .partiallyVerified,
        note: "PubMed 32761206 (cited by IBCC). Pages not re-checked.")
    public static let ibccBrainDeath = Reference(
        id: "ibccBrainDeath",
        citation: "Farkas J. Brain death. Internet Book of Critical Care (EMCrit), updated 5 Jan 2025. https://emcrit.org/ibcc/brain-death/",
        status: .verified,
        note: "Web page read on 18 Dec 2026 (link given by Dave). Secondary source: summarises Greer 2023 and Greer 2020.")
    public static let dm2008 = Reference(
        id: "dm2008",
        citation: "Decreto del Ministero della Salute 11 aprile 2008. Aggiornamento del decreto 22 agosto 1994, n. 582: Regolamento recante le modalità per l'accertamento e la certificazione di morte. Gazzetta Ufficiale n. 136, 12 giugno 2008.",
        status: .verified,
        note: "Text checked (FNOMCeO copy): art. 2 c. 2 flow studies (child < 1 year, CNS-depressant drugs, uncertain aetiology); art. 3 criteria (reflexes, apnea PaCO2 ≥ 60 mmHg and pH ≤ 7.40, EEG silence); art. 3 c. 3 neonates > 38 weeks and > 1 week of life; art. 4 observation ≥ 6 h, ≥ 24 h after an anoxic insult unless absent flow, checks at start and end.")
    public static let law578 = Reference(
        id: "law578",
        citation: "Legge 29 dicembre 1993, n. 578. Norme per l'accertamento e la certificazione di morte.",
        status: .partiallyVerified,
        note: "Collegio medico (medico legale or direzione sanitaria/anatomopatologo, anestesista-rianimatore, neurofisiopatologo or neurologo/neurochirurgo esperto in EEG): from memory, art. 2 c. 5 not re-checked.")
    public static let rupp2021 = Reference(
        id: "rupp2021",
        citation: "Rupp R, Biering-Sørensen F, Burns SP, et al. International Standards for Neurological Classification of Spinal Cord Injury: Revised 2019. Top Spinal Cord Inj Rehabil. 2021;27(2):1-22.",
        doi: "10.46292/sci2702-1",
        status: .partiallyVerified,
        note: "DOI as printed on the ISNCSCI worksheet. Author list, pages not re-checked.")
    public static let isncsciItalian = Reference(
        id: "isncsciItalian",
        citation: "ISNCSCI worksheet – versione italiana (ASIA / ISCoS, revisione 2019). Licence CC BY-NC-ND 4.0.",
        status: .verified,
        note: "Form in resources/articles/ISNCSCI-Versione-Italiana-Final.pdf: key muscles, grades, NV, CAV/PAP, steps 1–6 and AIS definitions checked against it. Layout and drawings not reproduced (licence).")
    public static let ibccSCI = Reference(
        id: "ibccSCI",
        citation: "Farkas J. Spinal cord injury. Internet Book of Critical Care (EMCrit), updated 22 Mar 2026. https://emcrit.org/ibcc/sci/",
        status: .verified,
        note: "Web page read on 18 Dec 2026 (link given by Dave): key muscles, neurogenic vs spinal shock, MAP targets. Secondary source.")

    public static let asiaVideos = Reference(
        id: "asiaVideos",
        citation: "Educational videos (transcripts supplied by the project owner): Catalyst University, \"Classifying Spinal Cord Injuries using ASIA Scoring\"; \"Common Errors Made During the ISNCSCI Examination\"; OT Minute, \"What is the ASIA Scale\".",
        status: .notVerified,
        note: "Secondary sources, used only for practical tips, never for scoring. Where they differ from ISNCSCI 2019 (ZPP, AIS C vs D), the app follows ISNCSCI 2019.")

    public static let all = [frontera2006, greer2023, greer2020, ibccBrainDeath, dm2008, law578, rupp2021, isncsciItalian, ibccSCI, asiaVideos]
}
