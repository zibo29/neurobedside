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
