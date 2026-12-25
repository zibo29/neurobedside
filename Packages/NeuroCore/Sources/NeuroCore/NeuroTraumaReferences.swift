import Foundation

/// References for the modified Fisher scale, ISNCSCI/ASIA and brain death modules (added in 0.1.2).
public enum NeuroTraumaReferences {
    public static let frontera2006 = Reference(
        id: "frontera2006",
        citation: "Frontera JA, Claassen J, Schmidt JM, et al. Prediction of symptomatic vasospasm after subarachnoid hemorrhage: the modified Fisher scale. Neurosurgery. 2006;59(1):21-27.",
        doi: "10.1227/01.neu.0000243277.86222.6c",
        status: .partiallyVerified,
        note: "PubMed 16823296 abstract: scale based on cisternal blood and IVH; crude OR for symptomatic vasospasm vs grade 0–1: 1.6 (grade 2), 1.6 (grade 3), 2.2 (grade 4). No measurement of thin or thick SAH, and IVH in any ventricle, according to Melinosky 2021; full text not read.")
    public static let melinosky2021 = Reference(
        id: "melinosky2021",
        citation: "Melinosky C, Kincaid H, Claassen J, Parikh G, Badjatia N, Morris NA. The modified Fisher scale lacks interrater reliability. Neurocrit Care. 2021;35(1):72-78.",
        doi: "10.1007/s12028-020-01142-8",
        status: .verified,
        note: "Table 1 compares the scales: Fisher 1980 uses 1 mm; Claassen 2001 uses a completely filled cistern and IVH in both lateral ventricles; Frontera 2006 gives no measurement and counts IVH in any ventricle. Agreement between raters was only moderate (W = 0.586).")
    public static let claassen2001 = Reference(
        id: "claassen2001",
        citation: "Claassen J, Bernardini GL, Kreiter K, et al. Effect of cisternal and ventricular blood on risk of delayed cerebral ischemia after subarachnoid hemorrhage: the Fisher scale revisited. Stroke. 2001;32(9):2012-2020.",
        doi: "10.1161/hs0901.095677",
        status: .partiallyVerified,
        note: "Abstract read. A related but different scale: thick = clot completely filling any cistern or fissure; IVH in both lateral ventricles.")
    public static let fisher1980 = Reference(
        id: "fisher1980",
        citation: "Fisher CM, Kistler JP, Davis JM. Relation of cerebral vasospasm to subarachnoid hemorrhage visualized by computerized tomographic scanning. Neurosurgery. 1980;6(1):1-9.",
        doi: "10.1227/00006123-198001000-00001",
        status: .partiallyVerified,
        note: "Original scale; source of the 1 mm limit, checked through Melinosky 2021. Full text not read.")
    public static let greer2023 = Reference(
        id: "greer2023",
        citation: "Greer DM, Kirschen MP, Lewis A, et al. Pediatric and adult brain death/death by neurologic criteria determination: consensus guideline (AAN/AAP/CNS/SCCM). Neurology. 2023;101(24):1112-1132.",
        doi: "10.1212/WNL.0000000000207740",
        status: .verified,
        note: "PubMed 37821233, PMC10791061. Recommendations 25–33 (apnea test, apnea test on ECMO, ancillary tests) read in the full text on 18 Dec 2026. The app's general thresholds still follow the IBCC summary: the full text asks for pH < 7.30 and a PaCO2 rise ≥ 20 mmHg in every patient. Prerequisites and exam used through IBCC.")
    public static let ihle2020 = Reference(
        id: "ihle2020",
        citation: "Ihle JF, Burrell AJC, Philpot SJ, et al. A protocol that mandates postoxygenator and arterial blood gases to confirm brain death on venoarterial extracorporeal membrane oxygenation. ASAIO J. 2020;66:e23-e28.",
        doi: "10.1097/MAT.0000000000001086",
        status: .verified,
        note: "PDF supplied by Dave, read in full. Single centre, 3 adults on V-A ECMO: both arterial and post-oxygenator samples must reach the target.")
    public static let sady2020 = Reference(
        id: "sady2020",
        citation: "Sady ERR, Junqueira L, Veiga VC, Rojas SSO. Apnea test for brain death diagnosis in adults on extracorporeal membrane oxygenation: a review. Rev Bras Ter Intensiva. 2020;32(2):312-318.",
        doi: "10.5935/0103-507X.20200048",
        status: .verified,
        note: "PDF supplied by Dave, read in full. Review of 17 publications, 67 adults. Its figure uses PaCO2 > 55 mmHg (Brazilian rule): the app keeps 60.")
    public static let saritasNakip2022 = Reference(
        id: "saritasNakip2022",
        citation: "Saritas Nakip O, Kesici S, Terzi K, Bayrakci B. Apnea test on extracorporeal membrane oxygenation: step forward with carbon dioxide. J Extra Corpor Technol. 2022;54:83-87.",
        status: .verified,
        note: "PDF supplied by Dave, read in full; DOI not printed in it, so not shown. 3 children on V-A ECMO, CO2 added to the sweep gas.")
    public static let marzana2022 = Reference(
        id: "marzana2022",
        citation: "Marzana S. Sinergia medico infermieristica nel mantenimento dell'omeostasi del paziente in morte encefalica candidato al prelievo d'organi. Tesi di laurea, Università degli Studi di Padova, a.a. 2021-2022.",
        status: .partiallyVerified,
        note: "Chapter 4.7 read on 18 Dec 2026. Secondary source for the flow studies accepted in Italy: it refers to the CNT guidelines, whose text was not found.")
    public static let pro2012 = Reference(
        id: "pro2012",
        citation: "Pro S. Accertamento di morte con standard neurologico ed utilizzo di test neurofisiologici. Tesi di dottorato, Sapienza Università di Roma, a.a. 2011/2012.",
        status: .partiallyVerified,
        note: "Doppler method and discussion read on 18 Dec 2026. Secondary source: Doppler patterns, two exams ≥ 30 min apart, effect of craniectomy, drains and open fontanelle.")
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

    public static let all = [frontera2006, melinosky2021, claassen2001, fisher1980, greer2023, greer2020, ibccBrainDeath, ihle2020, sady2020, saritasNakip2022, marzana2022, pro2012, dm2008, law578, rupp2021, isncsciItalian, ibccSCI, asiaVideos]
}
