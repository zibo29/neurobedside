# Localization (English / Italian)

The app ships in **English** (development language) and **Italian**. Users switch language in
*About › Language / Lingua* (applied at next launch) or in *iOS Settings › NeuroBedside › Language*.

| Layer | File | Notes |
|---|---|---|
| Clinical content (items, guides, advisories) | `Packages/NeuroCore/Sources/NeuroCore/Resources/it.lproj/Localizable.strings` | Accessed with `tr()` / `trf()` (English text is the key). |
| App interface | `NeuroBedside/Resources/it.lproj/Localizable.strings` | SwiftUI `LocalizedStringKey` / `String(localized:)`. |
| Face ID prompt | `NeuroBedside/Resources/it.lproj/InfoPlist.strings` | |

Units: one unit only, chosen from the device region (`Units.swift`): °F and inches where the region uses US units,
°C and cm everywhere else. Drug volumes (mL) and the ABC/2 haematoma diameters (cm) are always metric.

## Validation status of the Italian wording

The Italian text in this app is a **working translation by the developer and is NOT validated**, unless a
validated Italian version is listed below as the source. Before publication, each scale should be aligned
word-for-word with its validated Italian version (and permission obtained where required).

| Scale | Validated Italian version to align with | Status in app |
|---|---|---|
| CRSR-FAST | none known (English only, Bodien 2023) | Unvalidated translation |
| CRS-R (source of item wording) | Lombardi F, et al. Italian CRS-R validation, Clin Rehabil 2007 — **citation NOT VERIFIED** | Not yet aligned |
| FOUR score | Italian validation (Marcati et al., 2012) — **citation NOT VERIFIED** | Not yet aligned |
| GCS | Official Italian translation on glasgowcomascale.org — **NOT VERIFIED** | Terms follow GCS 2014 structured approach |
| NIHSS | Italian form, Dip. Scienze Neurologiche, Sapienza (resources/articles/29_NIHSS.pdf) | Item labels checked against this form |
| CAM-ICU | Italian form, Servizio Sanitario Regionale Emilia-Romagna (resources/articles/8_CAM-ICU.pdf) | Letters, interval, headings and questions aligned with this form |
| RASS | Italian version — **NOT VERIFIED** | Not yet aligned |
| ICH score, ERC-ESICM 2025 | none needed (numeric criteria) | Working translation |

## Deliberate wording deviations (Dave, 2026-12-12)
- Confounder "General anaesthesia within 24 h" (CRSR-FAST record form, Bodien 2023 Fig. 1) is shown as "Analgosedation within 24 h" / "Sedoanalgesia nelle 24 h precedenti". This is broader than the official item (it includes ICU sedation and analgesia). App wording, NOT the validated form wording.
- "Ictal event within 24 h" keeps the official English wording; Italian shows "Crisi epilettica nelle 24 h precedenti".
- "Underarousal" is kept in English in the Italian UI as well (no validated Italian term).

## Added in 0.1.2
- ISNCSCI/ASIA: Italian terms (muscoli chiave, TL/PS, CAV/PAP, LNL, ZPP, PMAS/PMAI, NV) follow the Italian ISNCSCI
  worksheet (resources/articles/ISNCSCI-Versione-Italiana-Final.pdf). Dermatome landmarks: working translation.
- Brain death, Italy: reflex names and thresholds follow the wording of DM 11 aprile 2008. Other text: working translation
  (including the ECMO steps and the flow-study guide added in build 9: clinician review needed).
- ASIA tips, body map and step buttons and "*" mark (0.1.2 builds 5–8): working translation, to be reviewed by a native clinician.
- 0.1.2 build 10: Italian revised after tester feedback ("Cosa conta" → "Criteri di valutazione", "Errori da evitare" →
  "Attenzione", "Come evocare" → "Esecuzione"; brain death, ECMO, flow study, post-anoxic and ASIA tips rewritten in clinical
  register). Still a working translation: clinician review needed.
- Modified Fisher: working translation (ESA = emorragia subaracnoidea, EIV = emorragia intraventricolare).
- 0.1.2 build 31: epilepsy (seizure, 2HELPS2B, continuous EEG): working translation, clinician review needed. EEG acronyms (LPD, BIPD, LRDA, GRDA, BIRDs) kept in English.
- 0.1.2 build 37: surgery (antithrombotics), ESUS/RoPE, low pressure in stroke: working translation, clinician review needed. PCC = CCP, LMWH = EBPM, PFO = FOP.
- 0.1.2 build 41: TCCD map selectors and 3D view: working translation, clinician review needed.
- 0.1.2 build 46: High ICP page, NPi, dual antiplatelet therapy, fibrinogen after thrombolysis: working translation, clinician review needed.
