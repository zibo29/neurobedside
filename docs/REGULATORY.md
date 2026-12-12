# Regulatory and licensing notes (brief, not legal advice)

## Intended purpose (current)
Educational bedside guide that helps trained clinicians administer published scales and record behaviours.
It does not diagnose, and every suggested category is presented as requiring clinician confirmation.

## EU – MDR (Regulation (EU) 2017/745)
- Software intended to provide information used to take decisions with diagnostic purposes is a medical
  device; under **Annex VIII Rule 11** it is at least **class IIa** (higher if decisions may cause serious
  deterioration). Qualification guidance: **MDCG 2019-11**.
- The DoC category suggestion is the feature most likely to make the app a medical device. Options:
  (a) keep it strictly as education/documentation (scores + reference definitions, no patient-specific
  suggestion), or (b) go through MDR conformity assessment (QMS ISO 13485, IEC 62304 software lifecycle,
  ISO 14971 risk management, clinical evaluation, Notified Body).
- Decide the intended purpose before App Store release; App Store Review (guideline 1.4.1) may ask for
  regulatory clearance documentation for medical apps.
- [NOT VERIFIED here: exact wording of Rule 11 / MDCG 2019-11 – check the current texts.]

## Investigational use (beta testing)
A scoring tool used for clinical decisions can count as medical device software under the EU MDR. Testers
should treat the app as **investigational only** and not rely on it to manage patients.
- The first screen (patient list) shows the banner "Investigational – not for clinical decision-making" (tap it for the full notice). The full notice is also accepted at first launch and shown in About.
- The same notice opens the disclaimer, which must be accepted again (`disclaimerVersion` 4), and is in About.
- The disclaimer says the app is "NOT a CE-marked medical device: investigational use only, not for clinical decision-making".
- The banner is a minimum safeguard; it does not by itself settle whether the app is a medical device.

## GDPR
No data leave the device; pseudonymous labels only; file protection and no backup reduce risk.
If used in a hospital, the institution's DPO should still approve use on staff/personal devices.

## Licensing of the instruments
- **CRS-R** (©2004, JFK Johnson Rehabilitation Institute; manual updated 2020) and **CRSR-FAST**
  (Spaulding Rehabilitation / MGH) are copyrighted. The app reproduces item names, procedures and the
  form layout. **Written permission from the authors (J.T. Giacino, Y.G. Bodien) is needed before
  public distribution.** [Licensing terms NOT VERIFIED.]
- **GCS**: the Glasgow structured-approach materials are freely available for clinical use; check the
  terms on glasgowcomascale.org before reproducing graphics.
- **FOUR score**: published in Ann Neurol 2005 (©Wiley / Mayo Clinic); check reuse terms.
