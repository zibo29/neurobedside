# Clinical logic

Every rule below is implemented in `Packages/NeuroCore` and covered by unit tests.
Labels: **[FACT]** stated in the cited source and checked; **[INFERENCE]** our derivation from cited sources;
**[UNCERTAIN]** not verified against the primary source yet.

## 1. CRSR-FAST (Bodien et al., Ann Neurol 2023;94:919-924; Administration and Scoring Manual, Supinfo 1)

All criteria below are **[FACT]**, taken from the CRSR-FAST manual (read in full 2026-12-09,
`resources/articles/ana26740-sup-0001-supinfo.pdf`).

| # | Item (form order) | Marker | Procedure | Scoreable response |
|---|---|---|---|---|
| 1 | Reproducible movement to command | MCS+ | ≥2 commands of different types (eye / limb / oral), 4 trials each at 10-s intervals; **always administered** | ≥3 accurate responses over 4 trials of either command |
| 2 | Fixation / visual pursuit | MCS− | Mirror 4–6 in from face, moved 45° R, L, up, down, hold ≥2 s; sequence ×2 | Pursuit 45° without loss on 2 occasions, or ≥2 fixations ≥2 s |
| 3 | Automatic motor response | MCS− | No test procedure; observation during the exam | ≥2 episodes, each clearly non-reflexive |
| 4 | Localisation to noxious stimulation | MCS− | Finger/toe squeeze ~5 s, 2 trials per side (chest/thigh if limbs restricted) | Non-stimulated limb contacts stimulated site ≥2/4; may be scored during AFP |
| 5 | Intelligible expression | MCS+ | "I would like to hear your voice"; "Opposite of up is…?", "Colour of grass is…?" ×2 | ≥2 different fully intelligible CVC words; mouthing/writing/board OK; spontaneous counts |
| S1 | Functional object use | eMCS | 2 objects × 2 trials | Function-compatible movement on all 4 trials |
| S2 | Functional: accurate communication | eMCS | 6 situational orientation questions (visual/auditory set), only if command following or yes/no seen | Accurate within 10 s on all 6 |
| S3 | Non-functional: intentional communication | MCS+ | Same 6 questions | Communicative response on ≥2/6, more frequent than after hand clapping |

General rules: review confounders and lift sedation when possible; 1-min observation of spontaneous
behaviour; AFP whenever eyes close ≥3 s or no response; 10-s response window; score only clearly
discernible responses; stop at the first sign of consciousness except that command following is always
given; written commands if auditory impairment suspected; completion code after the exam.

Output: "conscious" if ≥1 item present, "not conscious" otherwise. Validity in acute TBI (n=45):
κ 0.68 vs full CRS-R; sensitivity 81%, specificity 89%; inter-rater ρ 0.91; test-retest ρ 0.76; mean 6.5 min.

## 2. Suggested category (DoCClassifier)

1. Any eMCS item present → **eMCS** (note: consistent command following proposed as an extra emergence criterion, Golden 2022 – shown as information only). Else any MCS+ item → **MCS+**. Else any MCS− item → **MCS−**. [INFERENCE from form markers + Bodien 2022 Table 3 + Giacino 2002]
2. No item present and not all core items administered → **Incomplete**.
3. All core items absent/untestable and a behaviour-masking confounder (psychoactive agents not lifted, sedoanalgesia <24 h (record form: general anaesthesia), ictal event <24 h, neuromuscular blockade, underarousal) → **Not conscious – confounded** (never labelled VS/UWS or coma). [INFERENCE from Bodien 2025 ISICEM]
4. Otherwise: no eye opening even with stimulation → **Coma**; eye opening spontaneous or with stimulation → **VS/UWS**. [FACT, definitions: Giacino 2018; Laureys 2010; Kondziella 2020]
5. CMD is never inferred. A result from task-based fMRI/EEG can be recorded and is shown as a warning. [FACT: Schiff 2015; Claassen 2019; Bodien 2025]
6. Advisories: serial standardised assessments (AAN 2018, Level B; ≥5 CRS-R within ~2 weeks in chronic DoC, Wannez 2017); multimodal fMRI/EEG if ambiguity or confounders persist (AAN 2018, Level C; CMD 15% on EEG, Claassen 2019); exclude locked-in syndrome (vertical eye movements/blinking, Wijdicks 2005); untestable items lower reliability; invalid completion code.

## 3. GCS
Teasdale & Jennett 1974; structured approach from Teasdale 2014 and glasgowcomascale.org: "to sound", "to pressure", NT for untestable components, total only if all three testable. GCS-P = GCS − pupil reactivity score (Brennan 2018).

## 4. FOUR score
Wijdicks 2005 (full text checked): E, M, B, R each 0–4, total 0–16. Instructions follow the Figure legend:
best response after ≥3 trials; E4 = ≥3 voluntary tracking excursions or 2 blinks to command (locked-in);
pain via TMJ or supraorbital compression; M2 combines withdrawal and decorticate flexion; brainstem graded
on the BEST response, corneal reflex with 2–3 saline drops from 4–6 in, cough only if pupil and corneal
reflexes both absent; ventilator not adjusted during grading, PaCO2 preferably normal.

## 5. Pathology scores

### NIHSS (Brott 1989; Italian form, resources/articles/29_NIHSS.pdf)
15 items (1a, 1b, 1c, 2, 3, 4, 5a, 5b, 6a, 6b, 7, 8, 9, 10, 11), total 0–42. UN (amputation, joint fusion,
intubation for dysarthria) is recorded and excluded from the total. Item definitions checked against the
Italian form. Severity bands (0, 1–4, 5–15, 16–20, 21–42) are printed on the form citing a nursing source
(Hage 2011) **[NOT VERIFIED as a validated classification]**; the app labels them as such.

### ICH score (Hemphill 2001)
GCS 3–4 = 2, 5–12 = 1, 13–15 = 0; volume ≥30 mL = 1; IVH = 1; infratentorial = 1; age ≥80 = 1 (0–6).
**[FACT]** components and points (PubMed abstract). 30-day mortality 0% (score 0) and 100% (score 5) **[FACT]**;
13/26/72/97% for 1–4 **[partially verified]**. ABC/2 volume helper (Kothari 1996) **[partially verified]**: C = (slices with bleed ≥ 75% of the largest slice + 0.5 × slices at 25–75%; < 25% not counted) × slice thickness. The thickness advice (use the reconstructed axial thickness; count a thinner posterior fossa separately) is **[INFERENCE]**.
The app shows the AHA/ASA 2022 caution against using scores alone to limit care (Greenberg 2022).

## 6. Sedation and delirium (confounder check)
- **RASS** (Sessler 2002): +4 to −5, standard 3-step procedure. Also selectable in the CRS-R FAST pre-check:
  RASS ≤ −3 adds an advisory (stronger if psychoactive drugs are not lifted); RASS ≥ +2 suggests CAM-ICU. **[INFERENCE]**
- **CAM-ICU** (Ely 2001; current worksheet): not assessable if RASS −4/−5. Delirium = F1 (acute change/fluctuation)
  AND F2 (inattention, >2 errors on the 10-letter test) AND (F3: RASS ≠ 0 OR F4: >1 error on 4 questions + command).
  Letters (SAVEAHAART), 3-second interval, questions and thresholds checked against the Italian form used in Emilia-Romagna
  (resources/articles/8_CAM-ICU.pdf) **[FACT]**; the English worksheet itself was not re-checked. Error counts are recorded when the test is
  finished, or as soon as the errors exceed the limit.

## 7. Post-anoxic coma (ERC-ESICM Guidelines 2025, Resuscitation 2025;215:110809, Fig. 5) **[FACT]**
- Entry: unconscious, **GCS motor ≤ 5** at ≥ 72 h after ROSC, major confounders excluded (analgo-sedation,
  neuromuscular blockade, hypothermia, severe hypotension, hypoglycaemia, sepsis, metabolic/respiratory derangements).
  Note: the 2025 algorithm uses M ≤ 5 (the 2021 version used M ≤ 3 – from memory, NOT VERIFIED here).
- ≥ 2 unfavourable signs → poor outcome very likely: no pupillary AND corneal reflexes ≥72 h; bilaterally absent N20
  SSEP ≥24 h; suppression/burst-suppression EEG ≥24 h; NSE > 60 µg/L at 48 and/or 72 h; status myoclonus ≤72 h
  (continuous, generalised ≥30 min); diffuse extensive HIBI on CT (any time) or MRI (after 2 days).
- Otherwise any favourable sign → good outcome likely: GCS-M 4–5; continuous normal-voltage EEG ≤72 h;
  NSE ≤ 17 µg/L ≤72 h; no diffusion changes on MRI at 2–7 days.
- GCS-M 4–5 is taken from the GCS motor value (M4 or M5) and cannot be ticked separately (Dave, 2026-12-12).
- Time windows in the app: a sign can be ticked only once its earliest time is reached (reflexes 72 h; N20 and EEG 24 h;
  NSE 48 h; favourable MRI 48 h). Signs with only an upper limit (status myoclonus ≤72 h, normal EEG/low NSE ≤72 h) or
  none (CT) stay available. A sign ticked earlier and then out of window (hours lowered) is not counted. **[FACT, Fig. 5 times; app rule = INFERENCE]**
- 0.1.2 (10), tester notes: findings that contradict each other cannot be recorded together. M6 switches "Unconscious" off and
  locks it. Opposite results of the same test lock each other: diffuse HIBI on CT/MRI ↔ no diffusion changes on MRI (asked by
  the testers); suppressed EEG ↔ continuous normal-voltage EEG and NSE > 60 ↔ NSE ≤ 17 (same principle, added by the developer).
  The first one recorded wins until it is removed. **[app rule = INFERENCE, not in Fig. 5]** If a test changes over time, record
  the result that applies now.
- Otherwise indeterminate: observe and re-evaluate (repeat CT if the first showed no HIBI).
- The app keeps the guideline statement that WLST decisions are separate from prognostication.

## Modified Fisher scale (0.1.2)
- Two taps: SAH none / thin (< 1 mm) / thick (≥ 1 mm) and IVH in **any** ventricle yes/no. 0 none; 1 thin, no IVH; 2 thin + IVH; 3 thick, no IVH; 4 thick + IVH. IVH without SAH: not graded.
- Shown risk: crude OR for symptomatic vasospasm vs grades 0–1 (2: 1.6, 3: 1.6, 4: 2.2) from the Frontera 2006 abstract.
  No percentages shown (not verified).
- 0.1.2 (10): 1 mm limit added on tester request. Frontera 2006 gives no measurement for thin vs thick; 1 mm is the limit of the
  original Fisher scale (1980), and "cistern or fissure completely filled" is Claassen 2001 (source: Melinosky 2021, Table 1).
- 0.1.2 (10), correction: up to build 9 the app asked for blood in **both lateral** ventricles. That is Claassen 2001;
  in the modified Fisher scale IVH in **any** ventricle counts (Melinosky 2021). Grades 2 and 4 can differ from earlier builds.

## ASIA / ISNCSCI (0.1.2)
- Data: 10 key muscles (0–5) and 28 key sensory points (LT, PP 0–2) per side, VAC, DAP; empty = NT. Quick fill
  "normal down to…" and "empty boxes below… = 0".
- Steps as on the ISNCSCI 2019 worksheet (Italian version): 1 sensory level = most caudal dermatome intact for LT and PP
  with all above intact; 2 motor level = most caudal key muscle ≥ 3 with those above 5, sensory level used in C1–C4,
  T2–L1, S2–S5 when motor function above is normal; 3 NLI = most rostral of the four; 4 complete = VAC no, DAP no,
  S4-5 LT and PP 0 both sides; 5 AIS A–E (B vs C: motor function > 3 levels below the motor level on either side,
  key muscles plus an optional per-side flag for non-key muscles; C vs D: ≥ half of key muscles below the single NLI ≥ 3);
  6 ZPP only with absent VAC (motor) or absent DAP and S4-5 sensation (sensory). Any NT that could change a result → ND.
- E is shown only when everything is normal and VAC present; the worksheet notes E applies only at follow-up of a documented SCI.
- "*" (0.1.2 build 8): a motor, LT or PP score that is abnormal or NT for a reason other than the SCI can be tagged
  (0*–4*, 0*, 1*, NT*; a normal score cannot; VAC, DAP and non-key muscles have no tag in the standard). The examiner must
  choose how it is classified (Rupp 2021; Kirshblum 2021): "count as normal" = replaced by 5 or 2, e.g. above the level of
  injury; "count as not normal" = any grade from the examined one to just below normal, e.g. 3* = 3 or 4, 0* sensory = 0
  or 1; the app then states a result only if it is the same for all of them, otherwise ND.
  Sum scores always use the examined score. A level, NLI, AIS or ZPP gets a "*" when the tagged scores changed it; the NLI
  also when any level has one. The result page lists the tagged scores and asks for the reason in the notes.
  **[INFERENCE: NT* "not normal" is taken as any grade below normal; the standard does not say how to handle it. No "*" on
  sum scores: the standard does not mention it.]** Quick fills leave tagged scores as they are.

- 0.1.2 (5): data entry starts from a body pictogram (own simplified drawing, positions approximate; the written
  landmark is the reference). Fill = worse of LT and PP, ring = strength; paler fill = only one of the two entered.
  The table and the result are separate pages. "Normal down to" / "Empty below = 0" apply to the side(s) selected.
- 0.1.2 (7): step bar at the bottom: body → sacral exam (S4-5, VAC, DAP) → result → "Save and finish". The result page
  says how many values are missing; saving an incomplete exam stays possible.
- Scoring unchanged in (5). Extra test: the worked example of the Catalyst University video (C6, AIS A, ZPP R C7/T1, L C6/C8);
  it is an educational example, not one of the published ISNCSCI test cases.

## Blood pressure in ischaemic stroke (0.1.2 build 13)
- Inputs: thrombolysis (not done / about to start / done), thrombectomy (not done / planned or in progress / done), final TICI.
- Limits, strictly below: no reperfusion 220/120 (first 48–72 h, permissive); before the bolus 185/110; after thrombolysis, during and
  for 24 h after thrombectomy 180/105. After thrombolysis or TICI 2b–3: do not actively lower systolic below 140.
  Sources: ESO 2025 update (Sandset 2026, abstract verified) and AHA/ASA 2026 section 4.3 (full text read on 2026-12-28, pp. e350–e352: all limits confirmed; the correction does not change them).
- The table supplied with the request (Qaryouti 2023) has the before/after thrombolysis rows swapped, against its own text; the
  guideline values are used. Its 120–160 (TICI 2b–3) and 120–180 (TICI ≤ 2a) ranges are only mentioned in the info sheet.
- **Low pressure** (build 37): no stroke guideline gives a number. AHA/ASA 2019 (section 3.2): correct hypotension and hypovolaemia. The app warns below
  90 systolic or 65 mean (usual bedside definition of hypotension, **[app choice]**), below 120 "look for the cause" (**[app choice]**; IST: early death
  +17.9% per 10 mmHg below 150), below 140 before and during thrombectomy (SNACC range 140–180, quoted in ESO). Order of the steps: ESO 2021 expert consensus;
  the list of causes and lying flat are **[INFERENCE]**. After TICI 2b–3 no induced hypertension (ESO 2021, 10/10, for complete reperfusion).
- After TICI 0–2a there is no trial-based target: 180/105 with a note to avoid drops. **[INFERENCE for the note]**

## Brain death checklist (0.1.2)
- Region selector: International (Greer 2023 via IBCC 2025) or Italy (DM 11/04/2008). Adults; the app never declares death.
- International: prerequisites (cause, T ≥ 36 °C, SBP ≥ 100/MAP ≥ 75, labs, drugs ≥ 5 half-lives, no NMB, ≥ 24 h after
  arrest/rewarming), coma + 7 brainstem tests, apnea test PaCO2 ≥ 60, ≥ 20 above baseline and pH < 7.30
  (Greer 2023, 25f), ancillary test when the exam or apnea test cannot be completed. **[partially verified via IBCC]**
- Italy (decree text checked): reflexes listed in art. 3b (fotomotore, corneale, trigemino, facciale, oculo-vestibolare,
  faringeo, carenale); apnea PaCO2 ≥ 60 mmHg and pH ≤ 7.40; EEG silence at start and end; observation ≥ 6 h; anoxic
  injury: start ≥ 24 h after the insult unless absent flow; flow study required for age < 1 year, CNS-depressant drugs,
  uncertain aetiology, EEG/reflexes not usable. Collegio composition from L. 578/1993 (partially verified).
- Status: incomplete → prerequisites not met → criteria NOT met (any reflex, breathing, EEG activity or flow present)
  → instrumental test required → all entered criteria met.
- 0.1.2 (3), Dave's choice: a brainstem reflex can be marked "Not testable" (e.g. eye or ear injury); it is then not
  counted as missing but requires a flow study / ancillary test (DM 2008 art. 2 c. 2 and Allegato 1; AAN 2023 via IBCC).
  Italy: temperature ≥ 36 °C, SBP/MAP and metabolic limits are shown as international reference values (DM 2008 sets no numbers:
  verified on the full decree text including Allegato 1, which covers only the EEG technique).
- 0.1.2 (4): coma / unconsciousness cannot be marked "Not testable"; it must always be assessed (DM 2008 art. 3, 1a).
  Reflex titles are neutral ("Corneal reflex": Absent / Present) and coma is answered Yes / No, to avoid double negatives.

- 0.1.2 (9): apnea test on ECMO (Greer 2023 recommendation 26, read in full; Ihle 2020; Sady 2020; Saritas Nakip 2022).
  V-V: arterial sample only. V-A: distal arterial AND post-oxygenator PaCO2 and pH must both be within the region's limits;
  one sample outside = test not valid, one missing = incomplete. International: both must also be ≥ 20 above baseline.
  Applied to Italy too, although DM 2008 does not mention ECMO (needs clinician review).
- 0.1.2 (9): "i" on "Absent cerebral blood flow documented?". International from Greer 2023 recommendations 27–33
  (scan, 4-vessel angiography, TCD in adults; not CTA, MRA, EEG, evoked potentials). Italy: DM 2008 names no test and refers to
  the CNT guidelines, whose text was not found; the methods come from two theses (secondary, **to be confirmed**).
- 0.1.2 (10), tester notes: no prerequisite is worded as a negation. "Severe metabolic disturbance", "CNS-depressant drug" and
  "Residual neuromuscular blockade" are answered Absent / Present (stored value unchanged: true = criterion satisfied).
  The apnea test is "valid" or "not valid yet" instead of "target reached / not reached". A valid test is not a positive one:
  breathing effort is a separate question.
- 0.1.2 (12), Dave's choice (2026-12-26): International apnea limits follow Greer 2023, recommendation 25f, in every patient: PaCO2 ≥ 60
  **and** ≥ 20 mmHg above baseline, pH **<** 7.30 (before: pH ≤ 7.30, and +20 only in chronic hypercapnia, from IBCC). The
  baseline PaCO2 is therefore required. Chronic hypercapnia: the baseline is the usual PaCO2 (24b, 25f.2); if it is not known an
  ancillary test is also required (24c, 25f.3). Italy is unchanged (DM 2008: PaCO2 ≥ 60, pH ≤ 7.40).

### ISNCSCI validation against reference cases (0.1.2 build 6)
- Reference: Rick Hansen Institute ISNCSCI algorithm validation set (82 cases: InStep module, ASIA special article,
  NT cases, original cases), file spec/domain/isncsci-validation-tests.ts of github.com/thbland/core (RHI TypeScript
  algorithm, 2018). Not redistributed: kept in resources/isncsci-test-cases/ (git-ignored); the unit test skips without it.
- Build 6 checked 74 of 82 cases (8 use the "*"/"!" non-SCI notation, added in build 8). Compared: sensory and motor levels,
  NLI, AIS, subscores, and ZPP for AIS A (the set predates 2019, when the ZPP rule changed for incomplete injuries).
- First run (Python port of the app logic): 10 differences in 7 cases. Fixed in build 6: (1) NT values that cannot
  change a result no longer make it ND (both extreme fillings of NT are computed; levels and NLI are monotonic);
  (2) AIS C vs D is decided when every possible NLI gives the same grade; (3) the lowest non-key muscle with motor
  function is recorded as a level (was yes/no) and extends the motor ZPP. After the fixes: 74/74 agree (Python port);
  Swift run on the Mac pending.
- 0.1.2 (7, 8), Swift run on the Mac: all 82 cases agree, with
  two intended differences. Case 47 (VAC and DAP not tested): reference E, app ND until VAC is tested. Cases 77–79: the
  2011 software extends the motor ZPP to a non-key muscle in complete injuries; the 2019 rule does not.
- The five official example cases for 2019 (Kirshblum 2021, key `kirshblum2021`) also agree; they are in
  ISNCSCI2019CasesTests. Cases 1 and 5 use "*": D* / ND* and T6*, as published (build 8).
- "*" notation of the RHI file: "0!" is the 2019 "*" counted as normal (275 tagged values in 6 cases, sums compared too);
  "5*" (2 cases, and one value of case 80) means assumed normal; no longer recommended in 2019, entered as 5.
- Non-key muscle as motor ZPP: only when it determines AIS C (corrected in build 7).
- Untested and "*" (not normal) values: 1500 random forms, every possible value tried; what the app states is true for all of them. This found
  and fixed two cases where build 6 was too certain (AIS B, motor ZPP "NA") when the motor level could be intact.
- Where NT makes a value truly undeterminable the reference gives a list of possible values; the app shows ND.

### Transcranial colour-coded Doppler (0.1.2 build 14)
- **Colours** (red = toward the probe). Temporal window, own side: M1, terminal ICA, P1 red; A1, A2, P2 blue; M2 red then blue. Opposite
  side: inverted (M1, P1 blue; A1 red: Gritti chapter; M2 and P2 inverted by geometry, NICU 2025 "all conventions invert", **to be confirmed**).
  Contralateral A2 and terminal ICA are not coloured: no source gives a direction. Orbital: ophthalmic red; siphon red then blue (it curves; NICU
  2025 p. 40 only says "away" at 5–6 cm, the change along the bend is standard teaching, **to be confirmed**). Suboccipital: V3 red, V4 and basilar blue.
  Submandibular: ICA blue. M3, A3, P3 and the communicating arteries are drawn for orientation only (Dave asked for simple M/A/P segments with labels).
- **Normal mean velocities and depths** (build 15): table "Criteria for Normal TCD", NICU 2025 vol. 1 p. 36, supplied by Dave: MCA < 80, ACA < 80,
  siphon < 70, PCA < 60, basilar < 60, V4 < 50 cm/s (strictly below). The table has no lower limit, so "below the usual range" uses the lower values of
  Schiro 2022 and Siró 2026 (siphon). It gives no velocity for the ophthalmic artery: Schiro 2022 (16–26). Children: upper limits quoted in the guide, not judged.
  Not in the table: terminal ICA depth (Siró 2026), V3 (Soustiel 2002), neck ICA (Show Me The POCUS). Terminal ICA has no verdict because sources differ.
- **Mean and PI**: mean = (PSV + 2 × EDV) / 3 unless the machine mean is typed; PI = (PSV − EDV) / mean.
- **MCA vasospasm**: < 120 below range; ≥ 120 needs the Lindegaard ratio; ratio < 3 hyperaemia; ≥ 3 graded by velocity (120 / 150 / 200, Schiro and IBCC);
  ratio > 6 severe at any velocity ≥ 120 (NICU 2025 vol. 2 p. 74). The grading table in vol. 1 p. 37 gives the same bands for MCA and basilar. Ratio ≥ 3 with velocity < 120 shows "repeat soon" (app rule, not from a source).
- **Basilar (Sviri 2006)**: ratio = basilar / extracranial vertebral, average of the two sides (Soustiel 2002). > 70 cm/s and > 2; > 85 and > 2.5; > 85 and > 3.
- **nICP**: MAP − (MAP × EDV / mean + 14) (Czosnyka 1998). < 20 unlikely, 20–22 borderline, > 22 suspected (B-ICONIC 2025, TBI only). PI > 1.2 raised; > 1.3 with
  EDV < 20 cm/s low flow. Each side is shown separately; the PI formula for ICP (10.93 × PI − 1.28) is not used because of its wide error.
- **Midline shift**: half the difference of the two distances; ≥ 5 mm significant.
- **Circulatory arrest**: page removed in build 46 (Dave), replaced by "High ICP". The Doppler criteria stay in the "i" of the flow study on the brain death page.
- Build 16: a typed mean is used for the ratios even if older PSV/EDV do not match it (PI and nICP then need matching values). Values outside a plausible
  range are flagged and not judged (velocity > 500 cm/s, systolic 40–300, diastolic 20–200, MAP 20–250 mmHg: app limits for typing errors, not clinical).
  Midline shift also shows the direction: away from the side with the longer distance. The section "Pathologies" is named by disease; Stroke opens a submenu.
- Build 18, SoNIC 2025 slides (Del Sette, Sassos, Non-invasive ICP) compared with the app: MCA and basilar grades, nICP formula and band, PI limits and the
  bidirectional siphon agree. Differences: MCA depth 30–60 mm (Del Sette) vs 40–65 (NICU 2025, kept); healthy adults of 20–40 years reach 81 cm/s in the MCA
  (stated in the guide, limit kept at 80). ACA and PCA criteria and the 24 h rise are given in the guide only, not calculated. nICP bias: about +6 mmHg in
  IMPRESSIT 2017 (as quoted on the slides), −3.3 mmHg in IMPRESSIT-2 2022. No source yet for contralateral M2 and P2.

### Optic nerve sheath, combined ICP screen and machine settings (0.1.2 build 19)
- **Purpose (Dave)**: nICP and the optic nerve sheath are proxies for high ICP. They raise or lower the suspicion and point to the next step, CT or invasive monitoring.
- **Sheath**: > 6 mm enlarged (B-ICONIC statement 28); rise ≥ 0.5 mm from the first saved exam of the same eye (statement 32). < 5 mm not enlarged and
  5–6 mm borderline are an **app choice, confirmed by Dave on 2026-12-26**: B-ICONIC gives no separate rule-out value; published cut-offs are 4.8–6 mm and the SoNIC 2025 slides use < 5 mm as
  the lowest band. The worse eye counts. Values outside 2–10 mm are treated as typing errors. Not used with skull-base fracture or eye injury (statement 11).
  Measured 3 mm behind the retina, internal diameter, 90° to the nerve (Hirzallah 2024, as reproduced on the slides).
- **Combined result**: signs = optic nerve, nICP, pulsatility (PI > 1.3 with EDV < 20 cm/s) and, from build 46, NPi. Two abnormal = suspected (statements 4 and 22). One abnormal, any
  borderline value or a midline shift ≥ 5 mm = uncertain. At least two signs, all negative = unlikely. One negative sign alone = incomplete. "Uncertain",
  "unlikely" and the wording of the next steps are app choices built on B-ICONIC, which covers TBI only. Repeat intervals: statements 25–26.
- **Machine settings**: probe 2–3 MHz (Del Sette; Bartels 1.6–3.5), image depth 14–16 cm temporal and 10–12 cm suboccipital, colour scale 30 up to 60 cm/s (Bartels).
  Image depth 7–8 cm for the orbital and submandibular windows is **derived** from the vessel depths, not from a source. Wall filter about 100 Hz comes from one example
  screen in the Gritti slides. Gate 5–10 mm (Show Me The POCUS); Bartels asks for 10–15 mm, the Gritti example shows 2 mm. Angle correction off because the normal
  values are uncorrected. Eye: linear probe ≥ 7.5 MHz, MI ≤ 0.23, TI ≤ 1 (FDA 2023, Hirzallah 2024); depth 3–4 cm from a POCUS Journal checklist (doi 10.24908/pocusj.v11i02.20719).

### Patient page (0.1.2 build 20)
Four large tiles (Consciousness, Pathologies, Transcranial Doppler, Brain death) so that nothing is hidden by scrolling; sections with several scales open a
submenu of tiles. History is at the bottom, folded each time the page is opened from the patient list (Dave, 2026-12-26).

### TCCD colours, update (0.1.2 build 21)
- P2 from the probe side is red in its near part and blue in its far part (Bartels, EFSUMB Course Book ch. 42, 2024, p. 10). Earlier builds drew it all blue, as
  short summaries do (for example Anaesthesiol Intensive Ther 2024, doi 10.5114/ait.2024.146640). M2 stays red then blue.
- Siphon through the orbit red then blue, and contralateral M2 and P2 inverted: kept, **confirmed by Dave on 2026-12-26**. Contralateral M1 blue and A1 red are stated by
  Bartels (p. 9); no source states contralateral M2 and P2, which follow from the geometry. Dave asked for no note about this in the app.
- Build 22: nICP and optic nerve sheath are two separate pages (Dave). The combined result is at the end of the optic nerve page.
- nICP formula: the 14 stays inside the bracket, MAP − (MAP × EDV / mean + 14). B-ICONIC 2025 appears to print it with +14 outside, which would read 28 mmHg higher; nCPP = MAP × EDV / mean + 14 is given by Siró 2026. **Confirmed by Dave on 2026-12-26.**
- Build 23: Czosnyka 1998 read in full (supplied by Dave). P. 804 prints eCPP = ABPm × FVd / FVm + 14 and eICP = ABPm × (1 − FVd / FVm) − 14, the same calculation as the app.
- Build 25, three chapters supplied by Dave (TCCD, post-traumatic vasospasm, autoregulation) compared with the app: vasospasm grades, colours and the 100 Hz filter agree.
  Added as guide text only: arteriovenous index (Connolly 2018), timing after head injury (Oertel 2005; daily repetition is the chapter's advice), 60° limit for angle
  correction. Not added: posterior spasm index > 2.5 of Oertel (Sviri kept), hypoperfusion pattern quoted from Ziegler 2017 (mean < 35 cm/s, PI > 1.4; paper not checked), autoregulation tests.
- Build 26, arteriovenous index calculator (Dave): MCA mean / basal vein of Rosenthal mean, cut-off > 10 with mean velocities (Connolly 2018, 102 patients with SAH,
  accuracy 87%). It gives no grade. Used for the overall MCA finding only when the Lindegaard ratio is missing; when both are present both results are shown and
  Lindegaard decides. Reading ≤ 10 with MCA ≥ 120 cm/s as hyperaemia, and > 10 below 120 as "repeat soon", mirrors the Lindegaard rule (app choice).
- Build 28, pulsatility index with cut-offs and meaning (Dave): normal 0.7–1.2 (Siró 2026, p. 5); < 0.7 low resistance, not a sign of high ICP; < 0.5 suggests a narrowing upstream
  (Baska 2024, which gives 0.5–1.2 as normal); > 1.3 with EDV < 20 cm/s low flow (B-ICONIC 29). The bar is schematic: its bands have fixed widths. The PI cut-off of
  1.4 in the post-traumatic chapter is not used.
- Build 29: the pulsatility bar, meaning and cut-offs are on the arteries page, in the card of the artery (Dave). The nICP page keeps the number and its one-line finding,
  because it is one of the three signs of the combined result. No judgement for ophthalmic, V3 and neck ICA; "low flow" only for the MCA.
- Build 30: the pulsatility bar, meaning and cut-offs are on both pages, arteries and nICP (Dave).

## Epilepsy (build 31)
- **Clock and steps**: 0–5, 5–20, 20–40, > 40 min (AES 2016). The clock runs from the start typed by the user. An unsaved seizure is kept in a protected local file if the page or the app is closed, and removed on save.
- **Doses** (adults 40–250 kg; outside this range no amount is calculated):
  midazolam IM 10 mg; lorazepam 0.1 mg/kg max 4 mg; diazepam 0.15–0.2 mg/kg max 10 mg; rectal diazepam 0.2–0.5 mg/kg max 20 mg; levetiracetam 60 mg/kg max 4500 mg;
  valproate 40 mg/kg max 3000 mg; fosphenytoin 20 mg PE/kg max 1500 mg PE; phenobarbital 15 mg/kg (AES 2016). Buccal or nasal midazolam 10 mg and lacosamide 200–400 mg (LICE 2020).
  Phenytoin 15–20 mg/kg joins LICE (15–18) and Rossetti 2024 (20). Brivaracetam 2 mg/kg (Rossetti 2024); the 300 mg cap comes from a case series in the Caricato slides.
  Infusion in 10 min for the second-line drugs: ESETT. Fosphenytoin 150 mg PE/min: IBCC.
- **Anaesthetics**: LICE 2020 ranges. Propofol infusion stops at 5 mg/kg/h (LICE caution above 5; Rossetti 2–5), although LICE lists up to 12. Ketamine: sources differ
  (NICU slide 0.6–1.8, LICE 0.3–5, Rossetti 2–15 mg/kg/h); the app shows LICE and says to start low.
- **Not used**: clonazepam 0.15 mg/kg in the Rossetti flowchart (probable misprint).
- **Refractory** = one benzodiazepine and one second-line drug given and seizure not stopped. The app shows it only as "if the seizure continues".
- **2HELPS2B**: points and risk from Struck 2017, EEG duration (1, 12, 24 h) from Struck 2020. "Plus" can be chosen only with LPD, BIPD or LRDA. A score of 0 needs "None of these".
- **cEEG electrodes**: percentages from Seeck 2017 (IFCN). The circumference is measured whole, so its steps are 5, 15, 25, 35 and 45% from Fpz on each side. F3, F4, P3, P4 halfway on the
  Fp–C–O line. Reference between Cz and Pz (ACNS 2016). Reduced set of 10 around the head (Westover 2020; names of the electrodes inferred from the description of the montage).
  The map shows the patient's left on the left, as EEG diagrams do; the Doppler map follows the ultrasound screen (build 38). Plausible tape lengths (25–45 and 45–70 cm) are an app choice.
- Pulsatility bar: the last band is red only for low flow; the basilar text no longer mentions sides. Bibliography in About is folded (Dave).
- Build 32, optic nerve drawing (Dave: it did not match the text): now drawn as on ultrasound, with the dura as two dark lines and the bar between their inner edges.
  Below the globe it is to scale (5 units = 1 mm, 3 mm behind the retina). Outside the dura the value is larger (median 6.7 vs 5.2 mm, Pansell 2023).
- Build 34: Pansell 2023 read in full (Dave). The drawing agrees with its Figure 2. Inner-edge cut-offs 5.3 mm (ICP ≥ 20: sensitivity .60, specificity .68) and 5.4 mm (ICP ≥ 22: .50, .74)
  fall in the 5–6 mm borderline band, which stays unchanged. The ratio to the eye diameter (AUROC .69–.76) is not in the app.

## ESUS, RoPE and PASCAL (build 37)
- **ESUS** = non-lacunar infarct, no stenosis ≥ 50% in the supplying artery, no major cardioembolic source, no other cause. One finding present excludes it; all four answers are needed to confirm it.
- **RoPE** (Kent 2013): age 5/4/3/2/1/0 by decade from 18–29 to ≥ 70; 1 point each for the other five items. Attributable fraction with 95% CI from the published table.
- **PASCAL** (Kent 2021): RoPE ≥ 7 and large shunt (> 20 bubbles) or septal aneurysm (≥ 10 mm). Hazard ratios of closure from the same paper, ages 18–60.
- RoPE stays usable when ESUS is excluded, with a warning.

## Surgery: anticoagulants and antiplatelets (build 37)
Dave (2026-12-27): follow the NICU 2025 vol. 1 chapter (session 15, pp. 80–83) and the references it cites. The chapter has no reference list: they were taken from its slides.
- **From the chapter**: vitamin K with four-factor PCC before craniotomy; idarucizumab 5 g; PCC 50 IU/kg (25–50 in trauma and SAH); protamine; desmopressin 0.3 µg/kg ± tranexamic acid;
  platelets only when emergency neurosurgery cannot be avoided; INR targets (1.3 spontaneous, 1.5 trauma); reversal within 4 h; elective intervals; restart table.
- **Not in the chapter, from other sources**: PCC by INR (AHA 2022 and 2019 toolkit); protamine by time for LMWH, fondaparinux, thrombolytics, tirofiban and eptifibatide (NCS/SCCM 2016, AHA toolkit);
  ticagrelor and prasugrel (NCS/SCCM 2026, Vivas 2026, CHEST 2022); dabigatran 4 days with clearance < 50 and bridging criteria (CHEST 2022); level < 30 ng/mL (Vivas 2026).
- **Andexanet**: listed "where available, not first choice" (Dave, 2026-12-27; cost), with the warning that the European label excludes it before urgent surgery and that it makes heparin ineffective.
- **LMWH**: the chapter gives protamine only within 4 h in trauma and SAH; NCS/SCCM up to 8–12 h. The app shows both.
- **Xa inhibitors, reduced renal function, elective**: 3 days, the upper end of the 48–72 h of the chapter ("longer" without a number). **[INFERENCE]**
- **Fondaparinux, elective**: no interval found in the sources; the app says so.
- PCC doses are capped at 100 kg. Weights outside 40–250 kg and implausible INR or heparin values give no dose.

### TCCD map as on the ultrasound screen (build 38)
- Dave (2026-12-27): the map follows the real TCCD view, turned by 90 degrees. Probe at the top in every window.
- Temporal: front of the head on the left for BOTH sides, because the marker points to the front (Bartels, EFSUMB Course Book ch. 42, 2024). The near side is at the top.
- Suboccipital: the sources do not say which vertebral artery is on which side of the screen; the map keeps the patient's right on the left. **[app choice]**
- Orbital and submandibular (build 39): only the side of the probe, in the middle of the screen.
- Marker to the eye, and to the occiput with a cardiac preset: NICU 2025 vol. 1 p. 31. Screenshots in the sources disagree on front left or right, because it depends on marker and preset.
- This replaces the CT orientation used up to build 37.

### TCCD map: 2D and 3D from an anatomical model (build 41)
- Dave (2026-12-28): 2D/3D selector; in 2D, ultrasound and anatomy views. Vessel colours unchanged.
- Drawings and 3D view come from BodyParts3D: source, changes and limits in docs/TCCD_MODEL.md.
- The orientation is the one of build 38. M2 now runs backward along the insula; the ophthalmic artery crosses above the optic nerve.

## Build 46 (Dave, 2026-12-28)
### High ICP page and NPi
- The page "High ICP" is the last one of TCCD. It holds the combined result, with the value of each sign, and the NPi of each eye.
- **NPi limits** (B-ICONIC statement 27): < 3 abnormal, only together with another tool; ≥ 4 normal. 3–3.9 borderline: between the two limits, **app choice**.
  Fall ≥ 1 from the first saved exam of the same eye = abnormal (statement 31). 0 = pupil fixed to light (Citerio 2026). The worse eye counts. Values outside 0–5 are typing errors.
- NPi counts as one of the signs, so it never decides alone: one abnormal NPi = uncertain, one normal NPi = incomplete.
- **Sources disagree**: in the ORANGE secondary analysis (Petrosino 2025, 318 patients) NPi and ICP were not associated; Pansell 2022 (65 patients) found a negative predictive
  value of 96.7% and a positive one of 13.4%; Citerio and Taccone 2026 say that NPi is not a surrogate of ICP. The app follows B-ICONIC and states this in the "i".
- "CT if it stays abnormal, falls further or concerns one eye only": from Citerio 2026 (confirm first, then escalate).
- Exams saved up to build 45 still open: the data of the removed page are ignored, the text in the History is unchanged.

### 2D map: from anatomy to ultrasound
- A sliding switch replaces the two-way selector: it follows the finger and stops at 0, 25, 50, 75 and 100%. The two pictures come from the same model and have the same size, so they overlie exactly.
- The names of the grey arteries fade with the anatomy; depth scale and colour bar appear with the ultrasound.

### IV midazolam
- First step, next to IM midazolam: 0.2 mg/kg, max 10 mg, repeated once after about 5 min (DGN/ÖGN S2k 2022). NICU 2025 vol. 2 p. 46 lists it as first line with lorazepam, without a dose.
  AES 2016 does not include it. No injection speed is stated by the source, so the app gives none. The History now shows the route of each drug.

### Dual antiplatelet therapy and reversal after thrombolysis
- **Before**: with two antiplatelets the steps were listed twice, as if platelets and desmopressin had to be given for each drug. Now aspirin with clopidogrel, prasugrel or ticagrelor gives one card.
- **Platelet dose**: 2 units for dual therapy (AHA toolkit sheet). PATCH gave two concentrates to patients on ADP inhibitors and one to the others (read in NCS/SCCM 2026); GIHP 2019 proposes for clopidogrel
  and prasugrel at least twice the aspirin dose. NCS/SCCM starts with 1 unit and lists the dose for dual therapy among the open questions. Clopidogrel or prasugrel alone: 1–2 units.
- **Ticagrelor**: no useful effect of platelets within 24 h, partial later (GIHP 2019).
- **Desmopressin** 0.3 µg/kg (NICU 2025) unchanged. NCS/SCCM 2016: 0.4 µg/kg; 2026: no recommendation; GIHP does not propose it.
- **Head injury**: no recommendation for or against platelets (NCS/SCCM 2026).
- **Cryoprecipitate**: 10 units (NCS/SCCM 2016, kept in 2026) was already right. Added: over 10–30 min (AHA/ASA 2026, Table 5), without waiting for the fibrinogen (AHA/ASA 2017 in Charbonnier 2021).
- **Fibrinogen concentrate 2 g** where there is no cryoprecipitate, as in most European countries (Rossaint 2023). 3–4 g = 15–20 units (Rossaint), so 10 units are about 2 g **[INFERENCE]**;
  Barra 2020 gave about 2.2 g as first dose to 24 patients. Not in the stroke guidelines.
- **Limit for another dose**: 150 mg/dL (NCS/SCCM, AHA/ASA 2017 and 2026; the 2018 table said 200).
- **AHA/ASA 2026, Table 5** (p. e355, full text from Dave, build 50; not changed by the correction): tranexamic acid 1000 mg over 10 min in place of 10–15 mg/kg over 20 min (NCS/SCCM 2016), which stays in the text.
  It now comes before fibrinogen concentrate, which the table does not mention: the table names it above all when cryoprecipitate is not available in time or blood products are refused.
  Added: blood count, PT/INR, aPTT, type and cross-match; 10 units raise fibrinogen by nearly 50 mg/dL.
  Left out: head CT "if a clinical concern exists" (the page starts from a known haemorrhage), aminocaproic acid as alternative (4–5 g over 1 h, then 1 g).
- **Tenecteplase**: fibrinogen depletion 38% after alteplase, 0% after tenecteplase (Theodorou 2025). "A normal value does not exclude the effect of the drug" is an **[INFERENCE]** from these data.

### 3D view: two fingers (build 47, Dave 2026-12-28)
- One finger turns the model. Two fingers hold it: they move, zoom and tilt it at the same time, around the point between them; tilting is off in "As on screen".
- The model cannot be moved out of the picture. A button under the layers brings back the initial view after any change.
- Build 48: the second finger is accepted also while the first one is turning the model. A typing error in one eye (optic nerve or NPi) hides the result of the other eye unless that one is abnormal,
  and such values are never used as first measurement.
- Build 49: on the Anatomy–Ultrasound switch a short slide no longer counts as a tap.
