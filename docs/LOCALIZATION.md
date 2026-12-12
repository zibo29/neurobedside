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
| RASS / CAM-ICU | Official Italian CAM-ICU worksheet (icudelirium.org) — **NOT VERIFIED** | Not yet aligned |
| ICH score, ERC-ESICM 2025 | none needed (numeric criteria) | Working translation |
