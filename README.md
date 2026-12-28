# NeuroBedside

Offline iOS bedside guide for neurological evaluation in the ICU, for staff without neuro-ICU training.
Scales: **CRS-R FAST** (main focus), **GCS** (2014 structured approach, GCS-P) and **FOUR score**,
with step-by-step "how to elicit / scoring criteria / pitfalls" guides and a suggested disorder-of-consciousness
category (coma, VS/UWS, MCS−, MCS+, eMCS; CMD recorded only from fMRI/EEG).

> Educational guide, not a CE-marked medical device: investigational use only, not for clinical decision-making. See [docs/REGULATORY.md](docs/REGULATORY.md).

## Design constraints
- iOS 17+, SwiftUI, SwiftData. iPhone and iPad.
- **No network, no cloud, no camera, no AI, no analytics.** No networking code; empty privacy manifest.
- Data stay on the device: SwiftData store with `NSFileProtectionComplete`, excluded from iCloud backup,
  CloudKit off. Patients identified by a pseudonymous label only. Optional Face ID / passcode lock.
- Modular: each evaluation is an `AssessmentModuleID` with a versioned JSON payload, so new
  modules need no data migration.

## Structure
```
Packages/NeuroCore/          Pure-Swift clinical logic + unit tests (no UI)
  References.swift           Bibliography with verification status
  GCS.swift, FOUR.swift      Items, options, help guides
  CRSRFast.swift             CRSR-FAST items, stop rule, confounders, completion codes
  DoCClassifier.swift        Category suggestion + advisories
  AssessmentModules.swift    Module registry, stored payloads
  TCCD.swift                 Transcranial colour-coded Doppler: colours, normal values, calculators
  HighICP.swift              Signs of high ICP together: optic nerve, nICP, pulsatility, NPi
  TCCDMapData.swift          Lines of the arteries on the 2D map (generated, see docs/TCCD_MODEL.md)
NeuroBedside/                SwiftUI app
docs/                        Clinical logic, references, regulatory notes
tools/tccd/                  Scripts that make the TCCD drawings and the 3D model
project.yml                  XcodeGen spec
```

## Build
```sh
brew install xcodegen
xcodegen generate
open NeuroBedside.xcodeproj      # set your signing team, run on a device or simulator
# logic tests only:
cd Packages/NeuroCore && swift test
```
