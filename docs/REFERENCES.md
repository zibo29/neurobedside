# References

Status from the 2026-12-09 verification pass: **verified** = checked against PubMed/PMC/publisher or the
document itself; **partially verified** = title/authors/journal/year checked, volume/pages not re-checked;
**NOT VERIFIED** = not checked. The same list, with status, is in the app (About → Bibliography) and in
`Packages/NeuroCore/Sources/NeuroCore/References.swift`.

| Key | Citation | Status | Note |
|---|---|---|---|
| teasdale1974 | Teasdale G, Jennett B. Assessment of coma and impaired consciousness. A practical scale. Lancet. 1974;2(7872):81-84. doi:10.1016/S0140-6736(74)91639-0 | partially verified |  |
| teasdale2014 | Teasdale G, Maas A, Lecky F, Manley G, Stocchetti N, Murray G. The Glasgow Coma Scale at 40 years: standing the test of time. Lancet Neurol. 2014;13(8):844-854. doi:10.1016/S1474-4422(14)70120-6 | partially verified |  |
| gcsOrg | Institute of Neurological Sciences NHS Greater Glasgow and Clyde. Glasgow Coma Scale: structured approach to assessment. glasgowcomascale.org (accessed 2026-12-09). | partially verified | Official site of the GCS authors; terminology (sound/pressure, NT) follows the 2014 structured approach. |
| brennan2018 | Brennan PM, Murray GD, Teasdale GM. Simplifying the use of prognostic information in traumatic brain injury. Part 1: The GCS-Pupils score: an extended index of clinical severity. J Neurosurg. 2018;128(6):1612-1620. doi:10.3171/2017.12.JNS172780 | partially verified |  |
| wijdicks2005 | Wijdicks EFM, Bamlet WR, Maramattom BV, Manno EM, McClelland RL. Validation of a new coma scale: the FOUR score. Ann Neurol. 2005;58(4):585-593. doi:10.1002/ana.20611 | verified | Checked on PubMed (PMID 16178024) and against the full text; item definitions and Figure legend used verbatim-equivalent. |
| giacino2004 | Giacino JT, Kalmar K, Whyte J. The JFK Coma Recovery Scale-Revised: measurement characteristics and diagnostic utility. Arch Phys Med Rehabil. 2004;85(12):2020-2029. doi:10.1016/j.apmr.2004.02.033 | verified | Checked against the full text in resources/articles (2026-12-09). |
| crsrManual2020 | Giacino JT, Kalmar K. Coma Recovery Scale-Revised: Administration and Scoring Guidelines (CRS-R ©2004, updated 2020). Shirley Ryan AbilityLab Rehabilitation Measures Database. | verified | Item procedures/criteria in this app were checked against this manual. CRS-R is copyrighted: see docs/REGULATORY.md. |
| bodien2023 | Bodien YG, Vora I, Barra A, Chiang K, Chatelle C, Goostrey K, et al. Feasibility and validity of the Coma Recovery Scale-Revised for Accelerated Standardized Testing: a practical assessment tool for detecting consciousness in the intensive care unit. Ann Neurol. 2023;94(5):919-924. doi:10.1002/ana.26740 | verified | PMID 37488068, PMCID PMC10701693. Acute TBI, n=45 analysed; kappa vs CRS-R 0.68; sens 81%, spec 89%; mean 6.5 min. Figure 1 = CRSR-FAST record form (item order, MCS-/MCS+/eMCS markers, confounders, completion codes). |
| crsrFastManual | Bodien YG, Giacino JT. CRSR-FAST (Coma Recovery Scale-Revised For Accelerated Standardized Testing): Administration and Scoring Manual and Record Form. Supplementary Information to Bodien et al., Ann Neurol 2023;94(5):919-924 (ana26740-sup-0001). doi:10.1002/ana.26740 | verified | Read in full 2026-12-09. Source of item procedures, scoring criteria, stop rule, AFP, confounders and completion codes in this app. |
| intheicu | Franco J. CRS-R FAST. In the ICU with Jessie (web resource), intheicuwithjessie.com/coma-recovery-scale-crsr-fast (accessed 2026-12-09). | verified | Secondary educational source; used for item list/order and binary output, cross-checked with Bodien 2023. |
| giacino2002 | Giacino JT, Ashwal S, Childs N, et al. The minimally conscious state: definition and diagnostic criteria. Neurology. 2002;58(3):349-353. doi:10.1212/WNL.58.3.349 | partially verified |  |
| giacino2018 | Giacino JT, Katz DI, Schiff ND, et al. Practice guideline update recommendations summary: disorders of consciousness. Report of the AAN, ACRM and NIDILRR. Neurology. 2018;91(10):450-460. doi:10.1212/WNL.0000000000005926 | verified | Checked against the full text in resources/articles (2026-12-09). |
| kondziella2020 | Kondziella D, Bender A, Diserens K, et al. European Academy of Neurology guideline on the diagnosis of coma and other disorders of consciousness. Eur J Neurol. 2020;27(5):741-756. doi:10.1111/ene.14151 | verified | Checked against the full text in resources/articles (2026-12-09). |
| laureys2010 | Laureys S, Celesia GG, Cohadon F, et al. Unresponsive wakefulness syndrome: a new name for the vegetative state or apallic syndrome. BMC Med. 2010;8:68. doi:10.1186/1741-7015-8-68 | verified | Checked against the full text in resources/articles (2026-12-09). |
| bruno2011 | Bruno MA, Vanhaudenhuyse A, Thibaut A, Moonen G, Laureys S. From unresponsive wakefulness to minimally conscious PLUS and functional locked-in syndromes: recent advances in our understanding of disorders of consciousness. J Neurol. 2011;258(7):1373-1384. doi:10.1007/s00415-011-6114-x | partially verified |  |
| bodien2022 | Bodien YG, Katz DI, Schiff ND, Giacino JT. Behavioral assessment of patients with disorders of consciousness. Semin Neurol. 2022;42(3):249-258. doi:10.1055/s-0042-1756298 | verified | Table 3: CRS-R items defining MCS-, MCS+ and eMCS (used for subcategory mapping). |
| wannez2017 | Wannez S, Heine L, Thonnard M, Gosseries O, Laureys S. The repetition of behavioral assessments in diagnosis of disorders of consciousness. Ann Neurol. 2017;81(6):883-889. doi:10.1002/ana.24962 | verified | Volume/pages confirmed in the reference list of Bodien 2023. |
| schiff2015 | Schiff ND. Cognitive motor dissociation following severe brain injuries. JAMA Neurol. 2015;72(12):1413-1415. doi:10.1001/jamaneurol.2015.2899 | verified | Checked against the full text in resources/articles (2026-12-09). |
| claassen2019 | Claassen J, Doyle K, Matory A, et al. Detection of brain activation in unresponsive patients with acute brain injury. N Engl J Med. 2019;380(26):2497-2505. doi:10.1056/NEJMoa1812757 | verified | Checked against the full text in resources/articles (2026-12-09). |
| bodien2025 | Bodien YG, Busl KM, Chang CWJ, et al. Disorders of consciousness diagnosis, interventions, and prognostication for the intensivist: report of the 2025 ISICEM roundtable. Intensive Care Med. 2026;52:42-62 (published online 2025). doi:10.1007/s00134-025-08224-1 | verified | PMID 41396553 (PMC12852174); full text in resources/articles. Confounders, serial assessment, CMD 15-25%. |
| golden2022 | Golden K, Erler KS, Wong J, Giacino JT, Bodien YG. Should consistent command-following be added to the criteria for emergence from the minimally conscious state? Arch Phys Med Rehabil. 2022;103(9):1870-1873. doi:10.1016/j.apmr.2022.03.010 | verified | Citation checked on PMC9452458; preprint (medRxiv 10.1101/2021.11.30.21265893) in resources/articles. Proposal, not yet an accepted criterion. |
| aguilarFuentes2024 | Aguilar-Fuentes V, Orozco-Puga P, Jiménez-Ruiz A. The Glasgow Coma Scale: 50-year anniversary. Neurol Sci. 2024;45:2899-2901. doi:10.1007/s10072-024-07432-9 | verified | Historical review; full text in resources/articles. |
| brott1989 | Brott T, Adams HP Jr, Olinger CP, et al. Measurements of acute cerebral infarction: a clinical examination scale. Stroke. 1989;20(7):864-870. doi:10.1161/01.str.20.7.864 | partially verified | Title, journal, year and DOI checked (PubMed 2749846); author list and end page not re-checked. |
| nihssItalian | NIH Stroke Scale – versione italiana, Dipartimento di Scienze Neurologiche, Università degli Studi di Roma 'La Sapienza' (form in use, Servizio Sanitario Regionale Emilia-Romagna). | verified | Form in resources/articles/29_NIHSS.pdf; item scoring checked against it. Severity bands on the form cite Hage V, Nurse.Com Nursing Spectrum 2011;24(15):44-49 (secondary nursing source, not verified). |
| hemphill2001 | Hemphill JC 3rd, Bonovich DC, Besmertis L, Manley GT, Johnston SC. The ICH score: a simple, reliable grading scale for intracerebral hemorrhage. Stroke. 2001;32(4):891-897. doi:10.1161/01.str.32.4.891 | verified | PubMed 11283388: components, points, score 0 (0%) and 5 (100%) 30-day mortality checked. Intermediate mortality values and cohort size (n = 152) not re-checked against the full text. |
| kothari1996 | Kothari RU, Brott T, Broderick JP, et al. The ABCs of measuring intracerebral hemorrhage volumes. Stroke. 1996;27(8):1304-1305. doi:10.1161/01.str.27.8.1304 | partially verified | [PubMed 8711791](https://pubmed.ncbi.nlm.nih.gov/8711791/) abstract: C = number of slices with haemorrhage × slice thickness. Slice weighting (≥75% of largest = 1, 25–75% = 0.5, <25% = 0) from a secondary description citing Kothari ([PMC2697964](https://pmc.ncbi.nlm.nih.gov/articles/PMC2697964)); full text not re-checked. |
| huttner2006 | Huttner HB, et al. Comparison of ABC/2 estimation technique to computer-assisted planimetric analysis in warfarin-related intracerebral parenchymal hemorrhage. Stroke. 2006;37(2):404-408. doi:10.1161/01.STR.0000198806.67472.5c | partially verified | [PubMed 16373654](https://pubmed.ncbi.nlm.nih.gov/16373654/): ABC/2 overestimates irregular (+14.9%) and multinodular (+32.1%) bleeds. Authors not re-checked. |
| greenberg2022 | Greenberg SM, Ziai WC, Cordonnier C, et al. 2022 Guideline for the management of patients with spontaneous intracerebral hemorrhage: a guideline from the AHA/ASA. Stroke. 2022;53(7):e282-e361. doi:10.1161/STR.0000000000000407 | partially verified | PubMed 35579034. Cautions against using prognostic scores alone to limit care (self-fulfilling prophecy). |
| sessler2002 | Sessler CN, Gosnell MS, Grap MJ, et al. The Richmond Agitation-Sedation Scale: validity and reliability in adult intensive care unit patients. Am J Respir Crit Care Med. 2002;166(10):1338-1344. doi:10.1164/rccm.2107138 | partially verified | PMID 12421743. Volume/pages/DOI not re-checked against the full text. |
| ely2001 | Ely EW, Inouye SK, Bernard GR, et al. Delirium in mechanically ventilated patients: validity and reliability of the confusion assessment method for the intensive care unit (CAM-ICU). JAMA. 2001;286(21):2703-2710. doi:10.1001/jama.286.21.2703 | partially verified | PMID 11730446. Scoring thresholds follow the current CAM-ICU worksheet (icudelirium.org), not re-checked. |
| camIcuItalian | Scala CAM-ICU – versione italiana (modulo in uso, Servizio Sanitario Regionale Emilia-Romagna). | verified | Form in resources/articles/8_CAM-ICU.pdf: letters, 3-second interval, questions and thresholds checked against it. The form does not name its translators or validation study. |
| nolan2025 | Nolan JP, Sandroni C, Cariou A, et al. European Resuscitation Council and European Society of Intensive Care Medicine Guidelines 2025: Post-Resuscitation Care. Resuscitation. 2025;215:110809. doi:10.1016/j.resuscitation.2025.110809 | verified | Full text in resources/articles (PIIS0300957225003211.pdf). Checklist reproduces Fig. 5 and its notes. Co-published in Intensive Care Med. |

## Still to download (to move the remaining "partially verified" items to verified)
1. Teasdale G, Jennett B. Lancet 1974 (original GCS).
2. Teasdale G, et al. The GCS at 40 years. Lancet Neurol 2014 + the GCS structured-approach aid (glasgowcomascale.org).
3. Brennan PM, et al. GCS-Pupils score. J Neurosurg 2018.
4. Giacino JT, et al. The minimally conscious state: definition and diagnostic criteria. Neurology 2002.
5. Bruno MA, et al. J Neurol 2011 (MCS+/MCS−).
6. CRS-R Administration and Scoring Guidelines, 2020 update (you added the 2005 version; the app's CRS-R wording was checked against the 2020 one online).
7. Brott 1989 (NIHSS original), Kothari 1996 (ABC/2), Hemphill 2001 full text, AHA/ASA 2022 ICH guideline.
8. Sessler 2002 (RASS) and Ely 2001 (CAM-ICU) full texts.
9. Optional for the discussion: Aubinet C, et al. SECONDs (Ann Neurol 2018), Italian CRS-R validation (Lombardi et al. 2007 – citation to be checked), Golden 2022 published version (APMR).

Already in resources/articles (2026-12-09): Bodien 2023 + CRSR-FAST manual/form, Giacino 2004, Giacino 2018 (AAN), Kondziella 2020 (EAN), Laureys 2010, Wannez 2017, Schiff 2015, Claassen 2019, Wijdicks 2005, Bodien 2026 (ISICEM), Golden preprint, Aguilar-Fuentes 2024, CRS-R manual (2005).

## Bibliography plan for publication
- Use Zotero (installed on your Mac) with one collection per scale; export in Vancouver style.
- Every in-app statement keeps its reference key; before submission, convert the table above to a full
  verified bibliography (all pages/DOIs checked) and remove anything still NOT VERIFIED.


## Educational video (usability tips)

- "This Is How We Do It: CRSR FAST" – educational video, automatic transcript supplied by the project owner
  (resources/, not committed). Speakers, date and URL not legible in the transcript: **NOT VERIFIED**.
  Used only for usability aids (command-type picker, 10 s response ring, word log, AFP pictogram,
  communication gate, neuromuscular note for object use, chart check, exam clock, completion code required).
  Scoring criteria remain those of the CRSR-FAST manual. The video's 81% sensitivity / 89% specificity figures
  are not used in the app until checked against Bodien 2023.
- App interpretation (not stated as a rule in the manual): a localisation seen during the AFP counts like one
  correct trial towards the ≥ 2/4 criterion.

## Added in 0.1.2 (modified Fisher, ISNCSCI/ASIA, brain death)

| Key | Citation | Status |
|---|---|---|
| frontera2006 | Frontera JA, Claassen J, Schmidt JM, et al. Neurosurgery. 2006;59(1):21-27. PMID 16823296. doi:10.1227/01.neu.0000243277.86222.6c | partially verified (abstract) |
| melinosky2021 | Melinosky C, Kincaid H, Claassen J, et al. Neurocrit Care. 2021;35(1):72-78. doi:10.1007/s12028-020-01142-8 | verified (Table 1 and discussion) |
| claassen2001 | Claassen J, Bernardini GL, Kreiter K, et al. Stroke. 2001;32(9):2012-2020. PMID 11546890. doi:10.1161/hs0901.095677 | partially verified (abstract) |
| fisher1980 | Fisher CM, Kistler JP, Davis JM. Neurosurgery. 1980;6(1):1-9. doi:10.1227/00006123-198001000-00001 | partially verified (via melinosky2021) |
| rupp2021 | Rupp R, et al. ISNCSCI revised 2019. Top Spinal Cord Inj Rehabil. 2021;27(2):1-22. doi:10.46292/sci2702-1 | partially verified |
| isncsciItalian | ISNCSCI worksheet, versione italiana (ASIA/ISCoS), CC BY-NC-ND 4.0 — resources/articles | verified (form) |
| ibccSCI | Farkas J. Spinal cord injury. IBCC, updated 22 Mar 2026. https://emcrit.org/ibcc/sci/ | verified (read) |
| greer2023 | Greer DM, Kirschen MP, Lewis A, et al. Neurology. 2023;101(24):1112-1132. PMID 37821233. doi:10.1212/WNL.0000000000207740 | verified (recommendations 25–33 read in PMC10791061) |
| greer2020 | Greer DM, Shemie SD, Lewis A, et al. JAMA. 2020;324(11):1078-1097. PMID 32761206 | partially verified |
| ibccBrainDeath | Farkas J. Brain death. IBCC, updated 5 Jan 2025. https://emcrit.org/ibcc/brain-death/ | verified (read) |
| dm2008 | DM Salute 11 aprile 2008, GU n. 136, 12/06/2008 | verified (text) |
| ihle2020 | Ihle JF, Burrell AJC, Philpot SJ, et al. ASAIO J. 2020;66:e23-e28. doi:10.1097/MAT.0000000000001086 | verified (PDF) |
| sady2020 | Sady ERR, Junqueira L, Veiga VC, Rojas SSO. Rev Bras Ter Intensiva. 2020;32(2):312-318. doi:10.5935/0103-507X.20200048 | verified (PDF) |
| saritasNakip2022 | Saritas Nakip O, Kesici S, Terzi K, Bayrakci B. J Extra Corpor Technol. 2022;54:83-87 | verified (PDF); paediatric |
| marzana2022 | Marzana S. Tesi di laurea, Università di Padova, 2021-2022 (chapter 4.7, flow studies) | secondary source |
| pro2012 | Pro S. Tesi di dottorato, Sapienza Università di Roma, 2011/2012 (transcranial Doppler) | secondary source |
| law578 | Legge 29 dicembre 1993, n. 578 | partially verified |

Educational videos about ASIA/ISNCSCI (key `asiaVideos`): three transcripts supplied by the project owner
(resources/asia-videos, not committed) – Catalyst University, "Classifying Spinal Cord Injuries using ASIA Scoring";
"Common Errors Made During the ISNCSCI Examination"; OT Minute, "What is the ASIA Scale". **NOT VERIFIED**, secondary.
Used only for the practical tips, rewritten in our own words, never for scoring. Where they differ from ISNCSCI 2019
(ZPP only in complete injuries; AIS C vs D counted on a total of 10 muscles) the app follows ISNCSCI 2019.

Licensing: the ISNCSCI worksheet is CC BY-NC-ND 4.0. The app uses its terms and rules but not its layout or drawings;
ask ASIA before any commercial or public release. Source PDFs stay in the git-ignored resources/articles.
| rhiCases | Rick Hansen Institute. ISNCSCI algorithm validation test cases (thbland/core, spec/domain/isncsci-validation-tests.ts, 2018) | used for testing only, not redistributed |
| kirshblum2021 | Kirshblum S, Schmidt Read M, Rupp R. Classification challenges of the 2019 revised ISNCSCI. Spinal Cord. 2022;60(1):11-17. doi:10.1038/s41393-021-00648-y (CC BY 4.0) | verified (text and figures; supplement not read) |

## Added in build 13 (stroke blood pressure)

| Key | Citation | Status |
|---|---|---|
| sandset2026 | Sandset EC, Palaiodimou L, Jahr SH, et al. Eur Stroke J. 2026;11(5):aakag004. PMID 42095756. doi:10.1093/esj/aakag004 | verified (abstract) |
| prabhakaran2026 | Prabhakaran S, Gonzalez NR, Zachrison KS, et al. Stroke. 2026;57(8):e316-e436. PMID 41582814. doi:10.1161/STR.0000000000000513 | partially verified (secondary summaries) |
| qaryouti2023 | Qaryouti D, Greene-Chandos D. Crit Care Clin. 2023;39:55-70 | partially verified; table rows swapped |

## Added in build 14 (transcranial colour-coded Doppler)

| Key | Citation | Status |
|---|---|---|
| siro2026 | Siró P, Fülesdi Z, Molnár C, Almási R, Csiba L, Fülesdi B. Point-of-care transcranial Doppler sonography at the intensive care unit: a practical review of the fundamentals. J Clin Med. 2026;15(4):1630. doi:10.3390/jcm15041630 | verified: Full text read. Depths and siphon velocity. |
| schiro2022 | Schiro B, Hasan M, Bryce Y, Peña C. Intracranial and extracranial evaluation. Tech Vasc Interv Radiol. 2022;25(4):100862. doi:10.1016/j.tvir.2022.100862 | verified: Tables read. Normal velocities (no angle correction), MCA and basilar vasospasm grades. |
| nedelmann2009 | Nedelmann M, Stolz E, Gerriets T, et al. Consensus recommendations for transcranial color-coded duplex sonography for the assessment of intracranial arteries in clinical trials on acute stroke. Stroke. 2009;40(10):3238-3244. doi:10.1161/STROKEAHA.109.555169 | verified: citation and abstract checked |
| lindegaard1989 | Lindegaard KF, Nornes H, Bakke SJ, Sorteberg W, Nakstad P. Cerebral vasospasm diagnosis by means of angiography and blood velocity measurements. Acta Neurochir (Wien). 1989;100(1-2):12-24. doi:10.1007/BF01405268 | verified: citation and abstract checked |
| sviri2006 | Sviri GE, Ghodke B, Britz GW, et al. Transcranial Doppler grading criteria for basilar artery vasospasm. Neurosurgery. 2006;59(2):360-366. doi:10.1227/01.NEU.0000223502.93013.6E | verified: Abstract read, with the grades and their sensitivity and specificity. |
| soustiel2002 | Soustiel JF, Shik V, Shreiber R, Tavor Y, Goldsher D. Basilar vasospasm diagnosis: investigation of a modified "Lindegaard Index". Stroke. 2002;33(1):72-77. doi:10.1161/hs0102.100484 | verified: Abstract read. Extracranial vertebral artery at 45–55 mm, mean of the two sides. |
| robba2025 | Robba C, Picetti E, Vásquez-García S, et al. The Brussels consensus for non-invasive ICP monitoring when invasive systems are not available in the care of TBI patients (B-ICONIC). Intensive Care Med. 2025;51(1):4-20. doi:10.1007/s00134-024-07756-2 | verified: Full text supplied by Dave. TBI only. |
| rasulo2022 | Rasulo FA, Calza S, Robba C, et al. Transcranial Doppler as a screening test to exclude intracranial hypertension in brain-injured patients: the IMPRESSIT-2 study. Crit Care. 2022;26(1):110. doi:10.1186/s13054-022-03978-2 | verified: Abstract read. Negative predictive value 91–99%, best cut-off 20.5 mmHg, mean bias −3.3 mmHg. |
| czosnyka1998 | Czosnyka M, Matta BF, Smielewski P, Kirkpatrick PJ, Pickard JD. Cerebral perfusion pressure in head-injured patients: a noninvasive assessment using transcranial Doppler ultrasonography. J Neurosurg. 1998;88(5):802-808. doi:10.3171/jns.1998.88.5.0802 | verified: full text supplied by Dave, formula and accuracy on p. 804 |
| stolz1999 | Stolz E, Gerriets T, Fiss I, Babacan SS, Seidel G, Kaps M. Comparison of transcranial color-coded duplex sonography and cranial CT measurements for determining third ventricle midline shift in space-occupying stroke. AJNR Am J Neuroradiol. 1999;20(8):1567-1571. | verified: citation and abstract checked |
| ducrocq1998 | Ducrocq X, Hassler W, Moritake K, et al. Consensus opinion on diagnosis of cerebral circulatory arrest using Doppler-sonography. J Neurol Sci. 1998;159(2):145-150. doi:10.1016/S0022-510X(98)00158-0 | partially verified: Abstract read; the criteria come from later reviews that cite it. |
| deana2024 | Deana C, Biasucci DG, Aspide R, et al. Transcranial Doppler and color-coded Doppler use for brain death determination in adult patients: a pictorial essay. J Ultrasound Med. 2024;43(5):979-992. doi:10.1002/jum.16421 | verified: citation and abstract checked |
| ibccSono | Farkas J. Neurosonology. Internet Book of Critical Care (IBCC), emcrit.org/ibcc/sono (accessed 2026-12-26). | partially verified: Secondary source, read online. |
| pocusTCD | Show Me The POCUS. Transcranial Doppler. showmethepocus.com/transcranial-doppler (accessed 2026-12-26). | partially verified: Secondary source, read online. |
| nicu2025 | NICU 2025 course notes, sessions 7 and 8 (Sarwal A): transcranial Doppler and brain ultrasound, basics and advanced; pathologies volume (subarachnoid haemorrhage, brain death). | partially verified: Course notes supplied by Dave, read in full for these chapters. Unpublished. |
| grittiTCCD | Gritti P. TCCD, chapter from the Neuro Masterclass lecture. | partially verified: Course material supplied by Dave. Colours of the contralateral arteries, M2 and P1/P2. Unpublished. |
| sonic2025 | SoNIC 2025 course slides: Del Sette, Sassos, Non-invasive ICP (supplied by Dave, unpublished) | partially verified |
| hirzallah2024 | Hirzallah MI et al. ONSD POCUS quality criteria checklist. Crit Care Med 2024;52(10):1543-1556. doi 10.1097/CCM.0000000000006345 | partially verified: abstract read, criteria read in the SoNIC slides |
| robba2018 | Robba C et al. ONSD as non-invasive estimator of ICP: meta-analysis. Intensive Care Med 2018;44(8):1284-1294. doi 10.1007/s00134-018-5305-7 | verified: abstract |
| robba2026 | Robba C et al. Non-invasive ICP monitoring when invasive systems are available. J Anesth Analg Crit Care 2026;6(1):27. doi 10.1186/s44158-026-00356-0 | verified: relevant passages of the full text |
| melo2025 | Melo RH et al. ONSD in nontraumatic neurocritically ill patients: meta-analysis. Neurocrit Care 2025;43(2):659-670. doi 10.1007/s12028-025-02249-6 | verified: abstract |
| aspide2020 | Aspide R et al. The CLOSED protocol. Neurocrit Care 2020;32(1):327-332. doi 10.1007/s12028-019-00853-x | verified: abstract |
| bartels2024 | Bartels E. EFSUMB Course Book, 3rd ed., chapter 42 (2024 update) | partially verified: read online |
| fda2023 | FDA guidance on diagnostic ultrasound systems and transducers, 2023 | partially verified: ophthalmic limits read |
| connolly2018 | Connolly F et al. Arteriovenous index, vasospasm after SAH. J Neurosurg 2018;129(5):1136-1142. doi 10.3171/2017.5.JNS17232 | verified: abstract |
| oertel2005 | Oertel M et al. Posttraumatic vasospasm. J Neurosurg 2005;103(5):812-824. doi 10.3171/jns.2005.103.5.0812 | verified: abstract |
| baska2024 | Baska A et al. Transcranial sonography: practical use in the ICU. Anaesthesiol Intensive Ther 2024;56(5):267-276. doi 10.5114/ait.2024.146640 | verified: relevant passages |
| aes2016 | Glauser T, Shinnar S, Gloss D, et al. Evidence-based guideline: treatment of convulsive status epilepticus in children and adults. American Epilepsy Society. Epilepsy Curr. 2016;16(1):48-61. doi 10.5698/1535-7597-16.1.48 | verified: Text and treatment chart read online: time windows, doses and maximum doses. |
| lice2020 | Minicucci F, Ferlisi M, Brigo F, et al. Management of status epilepticus in adults. Position paper of the Italian League against Epilepsy. Epilepsy Behav. 2020;102:106675. doi 10.1016/j.yebeh.2019.106675 | verified: Read on the LICE website: lacosamide, phenytoin, anaesthetics, weaning, off-label use in Italy. |
| kapur2019 | Kapur J, Elm J, Chamberlain JM, et al. Randomized trial of three anticonvulsant medications for status epilepticus (ESETT). N Engl J Med. 2019;381(22):2103-2113. doi 10.1056/NEJMoa1905795 | verified: Seizures stopped in 47% with levetiracetam, 45% with fosphenytoin, 46% with valproate. Infusion in 10 minutes. |
| mullhi2025 | Mullhi R, Hayton T, Midgley-Hunt A, et al. Guidance for: the acute management of status epilepticus in adult patients. J Intensive Care Soc. 2025;26(2):249-262. doi 10.1177/17511437251321338 | partially verified: Text read; the dose tables are images and were not read. |
| rossetti2024 | Rossetti AO, Claassen J, Gaspard N. Status epilepticus in the ICU. Intensive Care Med. 2024;50(1):1-16. doi 10.1007/s00134-023-07263-w | partially verified: Flowchart read as reproduced in the NICU 2025 notes: brivaracetam, phenytoin, anaesthetics. Its clonazepam dose looks like a misprint and is not used. |
| delorenzo1998 | DeLorenzo RJ, Waterhouse EJ, Towne AR, et al. Persistent nonconvulsive status epilepticus after the control of convulsive status epilepticus. Epilepsia. 1998;39(8):833-840. doi 10.1111/j.1528-1157.1998.tb01177.x | verified: Abstract read: EEG needed after the convulsions stop. |
| trinka2015 | Trinka E, Cock H, Hesdorffer D, et al. A definition and classification of status epilepticus. Report of the ILAE Task Force. Epilepsia. 2015;56(10):1515-1523. doi 10.1111/epi.13121 | verified: Abstract read: 5 and 30 minutes for convulsive status. |
| silbergleit2012 | Silbergleit R, Durkalski V, Lowenstein D, et al. Intramuscular versus intravenous therapy for prehospital status epilepticus (RAMPART). N Engl J Med. 2012;366(7):591-600. doi 10.1056/NEJMoa1107494 | verified: Abstract read: IM midazolam at least as effective as IV lorazepam. |
| struck2017 | Struck AF, Ustun B, Ruiz AR, et al. Association of an electroencephalography-based risk score with seizure probability in hospitalized patients. JAMA Neurol. 2017;74(12):1419-1424. doi 10.1001/jamaneurol.2017.2459 | verified: Abstract read: items, points and risk by score. |
| struck2020 | Struck AF, Tabaeizadeh M, Schmitt SE, et al. Assessment of the validity of the 2HELPS2B score for inpatient seizure risk prediction. JAMA Neurol. 2020;77(4):500-507. doi 10.1001/jamaneurol.2019.4656 | verified: Definitions of the items and EEG duration: 1, 12 and 24 hours. |
| herman2015a | Herman ST, Abend NS, Bleck TP, et al. Consensus statement on continuous EEG in critically ill adults and children, part I: indications. J Clin Neurophysiol. 2015;32(2):87-95. doi 10.1097/WNP.0000000000000166 | verified: Indications and duration read in the full text. |
| herman2015b | Herman ST, Abend NS, Bleck TP, et al. Consensus statement on continuous EEG in critically ill adults and children, part II: personnel, technical specifications, and clinical practice. J Clin Neurophysiol. 2015;32(2):96-108. doi 10.1097/WNP.0000000000000165 | verified: Electrode number, impedance, skull defects and daily checks read in the full text. |
| seeck2017 | Seeck M, Koessler L, Bast T, et al. The standardized EEG electrode array of the IFCN. Clin Neurophysiol. 2017;128(10):2070-2077. doi 10.1016/j.clinph.2017.06.254 | verified: Landmarks and percentages read in the full text. |
| sinha2016 | Sinha SR, Sullivan L, Sabau D, et al. ACNS Guideline 1: minimum technical requirements for performing clinical electroencephalography. J Clin Neurophysiol. 2016;33(4):303-307. doi 10.1097/WNP.0000000000000308 | verified: Reference, ground and impedance limits read in the full text. |
| westover2020 | Westover MB, Gururangan K, Markert MS, et al. Diagnostic value of electroencephalography with ten electrodes in critically ill patients. Neurocrit Care. 2020;33(2):479-490. doi 10.1007/s12028-019-00911-4 | verified: 10 electrodes around the head, compared with the full set. |
| tanner2014 | Tanner AE, Särkelä MO, Virtanen J, et al. Application of subhairline EEG montage in intensive care unit: comparison with full montage. J Clin Neurophysiol. 2014;31(3):181-186. doi 10.1097/WNP.0000000000000049 | verified: Abstract read: sensitivity 0.54 for seizures. |
| hirsch2021 | Hirsch LJ, Fong MWK, Leitinger M, et al. American Clinical Neurophysiology Society's standardized critical care EEG terminology: 2021 version. J Clin Neurophysiol. 2021;38(1):1-29. doi 10.1097/WNP.0000000000000806 | partially verified: Citation checked; terms used as in Struck 2020. |
| pansell2023 | Pansell J et al. ONSD: measurement external or internal of the dura mater? J Neuroimaging 2023;33(1):58-66. doi 10.1111/jon.13062 | verified: full text supplied by Dave |
