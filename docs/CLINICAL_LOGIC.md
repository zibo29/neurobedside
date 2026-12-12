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
- Otherwise indeterminate: observe and re-evaluate (repeat CT if the first showed no HIBI).
- The app keeps the guideline statement that WLST decisions are separate from prognostication.
