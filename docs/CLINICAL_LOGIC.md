# Clinical logic

Every rule below is implemented in `Packages/NeuroCore` and covered by unit tests.
Labels: **[FACT]** stated in the cited source and checked; **[INFERENCE]** our derivation from cited sources;
**[UNCERTAIN]** not verified against the primary source yet.

## 1. CRSR-FAST (Bodien et al., Ann Neurol 2023;94:919-924)

| # | Item (record form order) | Form marker | Criterion used in the app (from CRS-R 2020 manual) |
|---|---|---|---|
| 1 | Reproducible command following | MCS+ | ≥3/4 trials of one command, within 10 s (CRS-R Auditory 3) |
| 2 | Fixation / visual pursuit | MCS− | Fixation >2 s on ≥2/4 trials, or mirror pursuit 45° on 2 occasions (Visual 2/3) |
| 3 | Automatic motor response | MCS− | ≥2 clearly non-reflexive episodes, spontaneous or wave/spoon trials (Motor 5) |
| 4 | Localisation to noxious stimulation | MCS− | Non-stimulated limb contacts stimulated site on ≥2/4 trials (Motor 3) |
| 5 | Intelligible expression | MCS+ | ≥2 different CVC words, spoken or written (Oromotor/Verbal 3) |
| S1 | Functional object use | eMCS | 4/4 trials (Motor 6) |
| S2 | Functional accurate communication | eMCS | 6/6 accurate (Communication 2) |
| S3 | Non-functional intentional communication | MCS+ | ≥2/6 clear responses (Communication 1) |

- **[FACT]** Item set, order, markers (MCS−/MCS+/eMCS), resting posture, spontaneous behaviours, confounder checklist, completion codes and arousal-facilitation counter: CRSR-FAST record form, Figure 1 of Bodien 2023 (image in `resources/articles`).
- **[FACT]** Core items "administered in order until a scoreable response is elicited", some creditable when observed spontaneously; rating "conscious" if ≥1 core item present, otherwise "not conscious"; 1-min baseline; mean 6.5 min (Bodien 2023).
- **[FACT]** Validity in acute TBI (n=45 analysed): κ 0.68 vs full CRS-R; sensitivity 81%, specificity 89%; inter-rater ρ 0.91; test-retest ρ 0.76 (Bodien 2023).
- **[UNCERTAIN]** Per-item stimuli, trial numbers and thresholds are those of the full CRS-R manual (2020) for the same behaviour. The form's response grid (8/8/2/4/2 + 4/6/1 cells) is consistent with that, but the CRSR-FAST v1 manual (PMC10701693 Supinfo1/2) was not read. **Must be checked before clinical use.**
- **[UNCERTAIN]** Which items are "creditable if spontaneous": app allows visual, automatic motor, intelligible expression, object use, intentional communication.
- **[INFERENCE]** Supplementary items are optional in the app and can be administered after the stop rule to refine the category.

## 2. Suggested category (DoCClassifier)

1. Any eMCS item present → **eMCS**. Else any MCS+ item → **MCS+**. Else any MCS− item → **MCS−**. [INFERENCE from form markers + Bodien 2022 Table 3 + Giacino 2002]
2. No item present and not all core items administered → **Incomplete**.
3. All core items absent/untestable and a behaviour-masking confounder (psychoactive agents not lifted, GA <24 h, ictal event <24 h, neuromuscular blockade, underarousal) → **Not conscious – confounded** (never labelled VS/UWS or coma). [INFERENCE from Bodien 2025 ISICEM]
4. Otherwise: no eye opening even with stimulation → **Coma**; eye opening spontaneous or with stimulation → **VS/UWS**. [FACT, definitions: Giacino 2018; Laureys 2010; Kondziella 2020]
5. CMD is never inferred. A result from task-based fMRI/EEG can be recorded and is shown as a warning. [FACT: Schiff 2015; Claassen 2019; Bodien 2025]
6. Advisories: repeat assessments (≥5 CRS-R in a short interval reduce misdiagnosis in prolonged DoC, Wannez 2017); exclude locked-in syndrome (vertical eye movements/blinking, Wijdicks 2005); untestable items lower reliability; invalid completion code.

## 3. GCS
Teasdale & Jennett 1974; structured approach from Teasdale 2014 and glasgowcomascale.org: "to sound", "to pressure", NT for untestable components, total only if all three testable. GCS-P = GCS − pupil reactivity score (Brennan 2018).

## 4. FOUR score
Wijdicks 2005: E, M, B, R each 0–4, total 0–16; definitions as in the original Table.
