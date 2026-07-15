# All Pro Medical Transformer Data Import Runbook

## ***Runbook Type***: Transformer Flow

---

## ✅ Runbook Checklist

### 👥 Patients
- [x]  Patient deduplication logic verified (`patient_id_from_site_ehr` unique — 8,397/8,397)
- [x]  Workers comp data scope clarified (WC lives on cases; 3 WC cases only — see Cases)
- [x]  Data quality extraction requirements communicated (gender/state casing, junk `preferred_name`)

### 📅 Appointments
- [x]  Appointment Types Mapping Set (27 distinct types — mapping table below)
- [x]  Appointment status mappings validated (9 values + 359 blank rows)
- [x]  Cases linked to appointment (⚠️ no case column on appointments — Default Case rule)
- [ ]  Insurances linked to appointment (no insurance file provided — out of scope)
- [ ]  Prior auth linked to appointment (no prior auth data provided — out of scope)
- [x]  Referring provider linked to appointment (only 204/6,424 rows — 3.2%)

### 📁 Cases
- [ ]  Insurances linked to case (no insurance file; `Insurance Carrier` column 0% filled)
- [ ]  Prior auth linked to case (`Prior Authorization ID` column 0% filled)
- [x]  Referring provider linked to case (not present on case file — via appointment only)
- [ ]  Logic to select the appropriate insurance for cases with multiple options (N/A — no insurance data)
- [x]  Logic to determine whether a case is archived or not (⚠️ no status column — needs site input)
- [x]  EHR Source Identifier for Cases (`ehr_case_identifier`)

### Insurances
- [ ]  Logic to import correct guarantor for non-self insurances (N/A — no insurance file in export)

### 📋 Prior Authorizations
- [ ]  Prior auth linked to case (no prior auth data)
- [ ]  Prior auth linked to insurance (no prior auth data)
- [ ]  Prior auth linked to appointment (no prior auth data)
- [ ]  Confirm whether we are importing total visits = remaining visits or not (N/A)
- [ ]  De-dupe logic for prior auths with the same number (N/A)
- [ ]  Logic to handle prior auths with empty numbers or non-alphanumeric (N/A)
- [ ]  Logic to select the appropriate prior auth for insurances/cases with multiple (N/A)
- [ ]  Logic to separate visit limits / referrals from prior auths (N/A)
- [ ]  EHR Source Identifier for Auths (N/A)

### 👨‍⚕️ Referring Providers
- [x]  Provider NPI availability confirmed (⚠️ only 3.7% of patients carry `referring_provider_npi`)
- [x]  Referring provider linked to appointment (name string only, 3.2% fill)
- [x]  Referring provider linked to case (not on case file)

### 📎 Attachments
- [ ]  Attachment naming conventions established (no attachments delivered in this export)
- [ ]  EHR BACKFILL tagging confirmed (N/A)
- [ ]  File format requirements specified (N/A)

### 📊 Chart Note Job
- [ ]  All requirements for chart note job to work (no chart-note files in export)
- [ ]  Case-level tracking for each attachment (N/A)
- [ ]  Attachment linking verified (N/A)

### 📚 Volume Checks
- [x]  Specify necessary reports and joins to conduct volume checks
- [x]  Specify any data filters (e.g. statuses) to consider for volume checks

### ☁️ Data Access
- [x]  Outline how to access data based on existing build for EHR (flat CSV/TSV export — see below)

### 🏥 Specialty Scopes (include only if applicable)
- [ ]  Medications scope defined (no medications file in export — awaiting data)
- [x]  Vitals scope defined (1,000 encounter rows; weight/BP/glucose gaps flagged)
- [x]  Allergies scope defined (925 rows; severity/reaction fields empty)
- [ ]  Immunizations scope defined (no immunizations file in export — awaiting data)
- [ ]  Problem list scope defined (ICD-10 codes) (no problem list file in export — awaiting data)

---

## Raw Files

[AllergiesExtraction.csv](AllergiesExtraction.csv)
[AppointmentExtraction.csv](AppointmentExtraction.csv)
[MasterCaseExtraction.csv](MasterCaseExtraction.csv)
[PatientExtraction.csv](PatientExtraction.csv)
[VitalsExtraction.csv](VitalsExtraction.csv)

---

## Accessing Source Data

Source files are provided by the site via a flat CSV/TSV export from the All Pro Medical EHR (all files are **tab-delimited** despite the `.csv` extension — configure the importer parser accordingly).

Files included in the export:

| Original File Name | Alias | Source of Data for |
| --- | --- | --- |
| PatientExtraction.csv | patient_extraction.csv | Patients (root); referring provider NPI supplement |
| AppointmentExtraction.csv | appointment_extraction.csv | Appointments; Referring Providers (name string) |
| MasterCaseExtraction.csv | master_case_extraction.csv | Cases |
| AllergiesExtraction.csv | allergies_extraction.csv | Allergies |
| VitalsExtraction.csv | vitals_extraction.csv | Vitals |

---

## Data Linking & Relationship Map

Universal join key: `patient_id_from_site_ehr` (Patients, Appointments, Cases) / `ehr_patient_id` (Allergies, Vitals) → `patient_id_from_site_ehr`

> ⚠️ The Allergies and Vitals files name the join key `ehr_patient_id` while Patients, Appointments, and Cases use `patient_id_from_site_ehr`. They carry the same identifier space — alias them on load.

| Target Object | Left File | Key | Right File | Key |
| --- | --- | --- | --- | --- |
| Patients | PatientExtraction.csv | `patient_id_from_site_ehr` | *(root — no join needed)* | — |
| Appointments | AppointmentExtraction.csv | `patient_id_from_site_ehr` | PatientExtraction.csv | `patient_id_from_site_ehr` |
| Cases | MasterCaseExtraction.csv | `patient_id_from_site_ehr` | PatientExtraction.csv | `patient_id_from_site_ehr` |
| Allergies | AllergiesExtraction.csv | `ehr_patient_id` | PatientExtraction.csv | `patient_id_from_site_ehr` |
| Vitals | VitalsExtraction.csv | `ehr_patient_id` | PatientExtraction.csv | `patient_id_from_site_ehr` |
| Appointment → Case | AppointmentExtraction.csv | *(no case column — Default Case)* | MasterCaseExtraction.csv | `ehr_case_identifier` |
| Referring Providers | AppointmentExtraction.csv | `Referring Provider` (name) `[DMOps]` | *(internal roster — not in export)* | NPI |

---

## Volume Checks

### **Patients**

**Report:** `PatientExtraction.csv`

**Count:** distinct on `patient_id_from_site_ehr` → **8,397**

**Joins:** none

**Filters:** none. Confirm with site whether all 8,397 (full history) are in scope or only active patients (7,246 patients have zero appointments — see Patients warning block).

### **Appointments**

**Report:** `AppointmentExtraction.csv`

**Count:** distinct on `ehr_source_identifier` → **6,424** (across 1,151 distinct patients)

**Joins:** `patient_id_from_site_ehr` → PatientExtraction.csv

**Filters:** none for total count. 359 rows have a blank `Appointment Status` and 664 rows are dated after 2026-07-15 (future/scheduled) — segment these when reconciling attended-only volumes.

### **Cases**

**Report:** `MasterCaseExtraction.csv`

**Count:** distinct on `ehr_case_identifier` → **40** (across 40 distinct patients; max 1 case per patient)

**Joins:** `patient_id_from_site_ehr` → PatientExtraction.csv

**Filters:** none. Note 2 of the 40 case patients (`15278`, `17712`) are not present in the Patient file (orphans).

### **Allergies**

**Report:** `AllergiesExtraction.csv`

**Count:** total rows → **925**; distinct on (`ehr_patient_id` + `allergen_name`) → **917** (8 exact duplicate patient-allergen rows). Distinct patients with an allergy → **661**.

**Joins:** `ehr_patient_id` → PatientExtraction.csv

**Filters:** dedupe on (patient + allergen_name) before counting; keep first occurrence. All rows are `allergy_status = Active`.

### **Vitals**

**Report:** `VitalsExtraction.csv`

**Count:** distinct on `encounter_id` → **1,000** (all unique). Distinct patients with vitals → **604**.

**Joins:** `ehr_patient_id` → PatientExtraction.csv

**Filters:** none for row count. When validating populated vitals, exclude placeholder values: `weight_lb_raw = 0.0` (100% of rows), `bmi = 0.0` (387 rows), `blood_pressure = 0/0` (4 rows).

---

## ❌ Out of Scope - Unavailable

```
Fields missing by entity (structured)

***Patients***
Missing entirely: guarantor fields, emergency contact fields, insurance fields
Sparse: ssn (17.9%), email (32.8%), patient_cell_phone (40.7%), referral_id (37.4%)
Columns exist, almost empty (<13%): marital_status (12.5%), primary_care_provider_first_name (5.4%),
    primary_care_provider_last_name (5.4%), primary_care_provider_npi (4.1%), referring_provider_npi (3.7%),
    middle_name (3.2%), patient_notes (4.9%), gender_identity (1.2%), preferred_name (0.1% — junk values),
    pronouns (0.0%), primary_care_provider_middle_name (0.4%)
Always constant / non-informative: current_patient_balance (all 0), current_guarantor_balance (all 0)

***Appointments***
Missing entirely: case link column, insurance link, prior auth link
Columns exist, almost empty (<4%): Cancellation Reason (0.0%), Additional Notes (0.0%),
    Referring Provider (3.2%)
Sparse: Appointment Notes (48.5%), Appointment Status (94.4% — 359 blank)

***Cases***
Missing entirely (columns exist but 0% filled): Claim Number / Subscriber No, Prior Authorization ID,
    Case Referral, Court Name, Court Location, Court Case Number, Injury Address, Injury City, Injury Zip,
    Insurance Carrier, Employer Name, Case Description Notes
Sparse: Case Type ID/Code/Name (57.5% — 17 of 40 cases untyped), Accident State (57.5%)
Constant placeholders (1900-01-01 / 00:00): Missed Work From/To, Hospitalization From/To, Court Date, Accident Time
    → BLOCKER if case active/archived status is required (no status column exists at all)

***Insurances***
Missing entirely: no insurance file in export. No payer, policy number, subscriber, guarantor, or coverage
    rank columns anywhere. Entire entity unavailable.

***Prior Authorizations***
Missing entirely: no prior auth file. `Prior Authorization ID` on cases is 0% filled. Entire entity unavailable.

***Referring Providers***
Sparse: referring provider name on appointments (3.2%), referring_provider_npi on patients (3.7%)
    → NPI roster must be supplied by site/DMOps (internal roster — not in export)

***Attachments***
Missing entirely: no attachment/document files delivered. Chart note job cannot run.

***Allergies***
Missing entirely (columns exist but 0% filled): severity_level, reaction_description, last_occurrence_date
Sparse: specific_allergy_type (39.7%), criticality_level (28.8%), allergy_verification_date (20.0%)
Non-informative: allergen_category (all "Other")

***Vitals***
Missing entirely (columns exist but 0% filled): pulse_regularity, blood_glucose, vitals_comments
BLOCKER-adjacent: weight_lb_raw (all 0.0 — no usable weight), bmi (387 of 1,000 are 0.0)
Sparse anomalies: blood_pressure has 4 rows of 0/0

***Medications / Immunizations / Problem List***
Missing entirely: no files delivered in this export.
```

---

<aside>
🧑🏻‍⚕️

# Patients

**Primary Source**: `PatientExtraction.csv` — 8,397 rows, 1 row per patient (root entity)

**Join Logic**:

- → **Root**: `patient_id_from_site_ehr` → `patient_id_from_site_ehr` *(root — no join needed)*
- → **Referring Provider NPI**: `referring_provider_npi` / `primary_care_provider_npi` → provider roster *(sparse; 3.7% / 4.1%)*

🚨

```
⚠️ Large inactive tail — scope decision needed
   Only 1,151 of 8,397 patients (13.7%) appear in the appointment file.
   7,246 patients have zero appointments. Confirm whether we import all patients
   (full history) or active patients only.

⚠️ Gender casing not normalized
   5 distinct values: female (4,905), male (3,461), Female (19), Male (9), unknown (3).
   Lower-case to enum {female, male, unknown} on import.

⚠️ State / country casing not normalized
   state_province has 22 variants incl. fl (168), Fl (13), fL (5), "Florida", "33166", "Miami".
   country_code appears as US/us/uS and is only 25.2% filled. Normalize to 2-letter uppercase.

⚠️ preferred_name is junk
   Only 0.1% filled and the populated values are addresses / account numbers
   (e.g. "14931 W Saxen Circle", "101008661"). Do NOT map — drop this column.

⚠️ BLOCKER — Guarantor & emergency contact absent
   No guarantor or emergency-contact columns exist in any file. If the target marks these
   REQUIRED, the site must supply them separately.

⚠️ Balances are non-informative
   current_patient_balance and current_guarantor_balance are 0 for all 8,397 rows.
```

### Field Mapping

| Source Column | Colossus Importer | Status / Notes |
| --- | --- | --- |
| `patient_id_from_site_ehr` | `patient_id_from_site_ehr` | ✅ 100% (PK / join key) |
| `first_name` | `first_name` | ✅ 100% |
| `middle_name` | `middle_name` | ⚠️ 3.2% |
| `last_name` | `last_name` | ✅ 100% |
| `gender` | `gender` | ✅ [transform] — lowercase to {female, male, unknown} |
| `date_of_birth` | `date_of_birth` | ✅ [transform] — `YYYY-MM-DD HH:MM:SS → YYYY-MM-DD` |
| `ssn` | `ssn` | ⚠️ 17.9% |
| `preferred_name` | `preferred_name` | ❌ 0.1% — junk values (addresses/IDs), do not import |
| `patient_home_phone` | `home_phone` | ✅ 99.7% |
| `patient_cell_phone` | `mobile_phone` | ⚠️ 40.7% |
| `email` | `email` | ⚠️ 32.8% |
| `address_line_1` | `address_line_1` | ✅ 98.7% |
| `address_line_2` | `address_line_2` | ⚠️ 18.1% |
| `city` | `city` | ✅ 98.5% |
| `state_province` | `state` | ✅ [transform] — normalize casing (fl/Fl/Florida → FL) |
| `postal_code` | `postal_code` | ✅ 98.5% |
| `country_code` | `country` | ⚠️ 25.2% — normalize US/us/uS → US; default remaining to US |
| `language` | `preferred_language` | ⚠️ 85.2% |
| `ethnicity` | `ethnicity` | ⚠️ 84.0% |
| `marital_status` | `marital_status` | ⚠️ 12.5% |
| `race` | `race` | ⚠️ 84.2% — many free-text variants, needs mapping to standard enum |
| `pronouns` | `pronouns` | ❌ not in export (0%) |
| `gender_identity` | `gender_identity` | ⚠️ 1.2% |
| `primary_care_provider_first_name` | `pcp_first_name` | ⚠️ 5.4% |
| `primary_care_provider_middle_name` | `pcp_middle_name` | ⚠️ 0.4% |
| `primary_care_provider_last_name` | `pcp_last_name` | ⚠️ 5.4% |
| `primary_care_provider_npi` | `pcp_npi` | ⚠️ 4.1% |
| `referral_id` | `referral_id` | ⚠️ 37.4% |
| `referring_provider_npi` | `referring_provider_npi` | ⚠️ 3.7% — needs roster completion (DMOps) |
| `current_patient_balance` | `patient_balance` | ⚠️ all 0 — non-informative |
| `current_guarantor_balance` | `guarantor_balance` | ⚠️ all 0 — non-informative |
| `patient_notes` | `patient_notes` | ⚠️ 4.9% |
| — | `guarantor_*` | ❌ BLOCKER — not in export |
| — | `emergency_contact_*` | ❌ not in export |

</aside>

---

<aside>
🧑🏻‍⚕️

# Cases

**Primary Source**: `MasterCaseExtraction.csv` — 40 rows, 1 row per case (40 distinct patients, max 1 case each)

**Join Logic**:

- → **Patient**: `patient_id_from_site_ehr` → `patient_id_from_site_ehr`
- → **Appointment**: `ehr_case_identifier` → *(no case column on appointments — Default Case rule)*
- `ehr_source_identifier` = `ehr_case_identifier`

🚨

```
⚠️ BLOCKER — No case active/archived status column
   The file has no status/active/archived column of any kind. Case archival cannot be
   derived from the data. Site must specify the rule (e.g. all cases active, or archive
   cases with DOA older than X).

⚠️ 17 of 40 cases have no Case Type
   Case Type ID/Code/Name are only 57.5% filled. Typed cases: MVA (14), LOP (6), WC (3).
   The remaining 17 rows have blank type. Confirm default handling (import as untyped vs
   require classification).

⚠️ 2 case patients are orphans
   patient_id 15278 (Faulkner, Desiree, case 5) and 17712 (Vermeille, Paulson, case 13)
   do not exist in PatientExtraction.csv. These cases cannot attach to a patient as-is.

⚠️ Placeholder dates
   DOA / Date of Injury has 8 rows set to 1900-01-01 (placeholder = no real DOA).
   Missed Work, Hospitalization, and Court Date columns are 100% the 1900-01-01 placeholder.

⚠️ Insurance & prior auth columns are empty
   Insurance Carrier, Claim Number, Prior Authorization ID, Employer Name, and all Court /
   Injury address columns are 0% filled — cannot import case insurance or auth linkage.
```

### Field Mapping

| Source Column | Colossus Importer | Status / Notes |
| --- | --- | --- |
| `patient_id_from_site_ehr` | `patient_id_from_site_ehr` | ✅ 100% (join key) |
| `ehr_case_identifier` | `ehr_source_identifier` | ✅ 100% (EHR source id for cases) |
| `Patient Name` | — | ✅ 100% — reference only (patient joined by id) |
| `Case Type ID` | `case_type_id` | ⚠️ 57.5% |
| `Case Type Code` | `case_type` | ⚠️ 57.5% — MVA / LOP / WC |
| `Case Type Name` | `case_type_name` | ⚠️ 57.5% — MVA / LOP / WORKERS COMP |
| `DOA / Date of Injury` | `date_of_injury` | ✅ [transform] — 8 rows are 1900-01-01 placeholder → null |
| `Accident Flag` | `is_accident` | ✅ [transform] — Yes/No → bool |
| `Work Related Flag` | `is_work_related` | ✅ [transform] — Yes(1)/No(39) → bool |
| `Accident State` | `accident_state` | ⚠️ 57.5% (all FL) |
| `Accident Cause` | `accident_cause` | ⚠️ 2.5% (1 row: "At Fault") |
| `Claim Number / Subscriber No` | `claim_number` | ❌ not in export (0%) |
| `Prior Authorization ID` | `prior_auth_id` | ❌ not in export (0%) |
| `Case Referral` | `case_referral` | ❌ not in export (0%) |
| `Accident Time` | `accident_time` | ❌ 00:00 placeholder only |
| `Missed Work From` / `To` | `missed_work_from` / `_to` | ❌ 1900-01-01 placeholder only |
| `Hospitalization From` / `To` | `hospitalization_from` / `_to` | ❌ 1900-01-01 placeholder only |
| `Court Name` / `Location` / `Case Number` / `Date` | `court_*` | ❌ not in export (0% / placeholder) |
| `Injury Address` / `City` / `Zip` | `injury_*` | ❌ not in export (0%) |
| `Insurance Carrier` | `insurance_carrier` | ❌ not in export (0%) |
| `Employer Name` | `employer_name` | ❌ not in export (0%) |
| `Case Description Notes` | `case_notes` | ❌ not in export (0%) |
| — | `case_status` (active/archived) | ❌ BLOCKER — no status column exists |

</aside>

---

<aside>
🧑🏻‍⚕️

# Appointments

**Primary Source**: `AppointmentExtraction.csv` — 6,424 rows, 1 row per appointment (1,151 distinct patients)

**Join Logic**:

- → **Patient**: `patient_id_from_site_ehr` → `patient_id_from_site_ehr`
- → **Case**: *(no case column — Default Case rule; see warning)*
- → **Referring Provider**: `Referring Provider` (name string) → provider roster `[DMOps]`
- `ehr_source_identifier` = `ehr_source_identifier` (100% unique)

🚨

```
⚠️ Default Case rule required — no case linkage on appointments
   Appointments carry no case identifier. Only 40 cases exist (38 valid patients) vs 1,151
   patients with appointments. The vast majority of appointments have no matching case.
   Proposed rule: auto-create a Default Case per patient for appointments with no case,
   pending site sign-off. Affected: ~1,113 of 1,151 appointment patients.

⚠️ 359 appointments have a blank Appointment Status (94.4% fill)
   Need a default status mapping for blank rows (e.g. → CHK/attended, or exclude).

⚠️ Referring provider almost entirely absent
   Only 204 of 6,424 rows (3.2%) have a Referring Provider name, and NPIs are not present
   on this file. Names must be resolved to NPIs by DMOps.

⚠️ Rendering provider stray value
   Rendering Provider Name is effectively 2 providers — Martinez LU, Kianfa (3,944) and
   Ramirez, Felix (2,479) — plus 1 stray "Palomino, Mario". No rendering-provider NPIs in file.

⚠️ 664 appointments are dated after 2026-07-15 (future/scheduled)
   Confirm whether future scheduled appointments are in scope for the import.

⚠️ Cancellation data empty
   Cancellation Reason and Additional Notes are 0% filled, even though 439 CANC and 402 N/S
   rows exist. No cancel-reason detail available.
```

### Field Mapping

| Source Column | Colossus Importer | Status / Notes |
| --- | --- | --- |
| `patient_id_from_site_ehr` | `patient_id_from_site_ehr` | ✅ 100% (join key) |
| `ehr_source_identifier` | `ehr_source_identifier` | ✅ 100% (unique EHR source id) |
| `Appointment Start Date` | `appointment_date` | ✅ [transform] — datetime → date |
| `Appointment Start Time` | `start_time` | ✅ [transform] — strip 1900-01-01 date prefix |
| `Appointment End Time` | `end_time` | ✅ [transform] — strip 1900-01-01 date prefix |
| `Appointment Status` | `appointment_status` | ⚠️ 94.4% — map via Status Mapping table; 359 blank need default |
| `Appointment Type` | `appointment_type` | ✅ 100% — map via Type Mapping table (27 values) |
| `Rendering Provider Name` | `rendering_provider` | ✅ [transform] — name join to roster; NPI not in file |
| `Referring Provider` | `referring_provider` | ⚠️ 3.2% — name only, DMOps NPI lookup |
| `Facility` | `facility` | ✅ 100% (4 values) |
| `Appointment Notes` | `appointment_notes` | ⚠️ 48.5% |
| `Cancellation Reason` | `cancellation_reason` | ❌ not in export (0%) |
| `Additional Notes` | `additional_notes` | ❌ not in export (0%) |
| — | `case_id` | ⚠️ Default Case — no source column |

### Status Mapping — Appointment Status → Colossus enum

| Source Value | Count | Colossus Status |
| --- | --- | --- |
| `CHK` | 4,074 | Checked In / Attended |
| `Pending` | 678 | Scheduled |
| `CANC` | 439 | Cancelled |
| `R/S` | 437 | Rescheduled |
| `N/S` | 402 | No Show |
| `CONFPHONE` | 15 | Confirmed |
| `QR_ARR` | 9 | Arrived |
| `PEN` | 6 | Scheduled |
| `VOICEMSG` | 5 | Confirmed (contact attempted) |
| *(blank)* | 359 | ⚠️ needs site default |

### Type Mapping — Appointment Type (27 values, to be mapped to Colossus appointment types)

| Source Value | Count | Source Value | Count |
| --- | --- | --- | --- |
| `F/U` | 4,679 | `24` | 14 |
| `PROC` | 576 | `ePrescription` | 13 |
| `NP` | 350 | `MVA-NP` | 7 |
| `TEL` | 342 | `WC-NP` | 6 |
| `LEGAL FU` | 121 | `MVA-ESTNA` | 6 |
| `WC-FU` | 115 | `LOP NP` | 4 |
| `LEGAL PROC` | 49 | `EP-NP` | 3 |
| `LEGAL NP` | 34 | `LAB` | 3 |
| `TELEVISIT` | 33 | `LOP FU` | 3 |
| `T- POINT` | 26 | `WC EST-NP` | 2 |
| `WESTON PX` | 18 | `MVA-FU` | 2 |
| `BotoxSurg` | 14 | `LOP EST NP` / `LEGAL TELE` / `T-Legal NP` / `WEB` | 1 each |

</aside>

---

<aside>
🧑🏻‍⚕️

# Allergies

**Primary Source**: `AllergiesExtraction.csv` — 925 rows, ~1 row per patient-allergen (661 distinct patients)

**Join Logic**:

- → **Patient**: `ehr_patient_id` → `patient_id_from_site_ehr`

🚨

```
⚠️ 8 duplicate patient-allergen rows
   Dedupe key: (ehr_patient_id + allergen_name). 925 rows → 917 distinct.
   Examples: (14233, "anaphylaxis"), (9494, "anaphylaxis"), (14998, "diarrhea"),
   (10043, "rash"). Keep first occurrence.

⚠️ Reaction / severity detail entirely missing
   severity_level, reaction_description, and last_occurrence_date are 0% filled.
   allergen_category is the constant "Other" for all 925 rows (non-informative).

⚠️ allergen_name mixes allergens with symptoms
   Values include true allergens (Sulfur, Plavix, Cat Dander) and symptoms
   ("shortness of breath", "anaphylaxis", "rash"). Confirm whether symptom rows should be
   imported as allergies or filtered.

⚠️ specific_allergy_type / criticality sparse
   specific_allergy_type 39.7% (Allergy 340 / Side Effects 25 / Contraindication 2),
   criticality_level 28.8% (High 254 / Low 10 / Unknown 2).
```

### Field Mapping

| Source Column | Colossus Importer | Status / Notes |
| --- | --- | --- |
| `ehr_patient_id` | `patient_id_from_site_ehr` | ✅ 100% (join key) |
| `first_name` | — | ✅ 100% — reference only |
| `last_name` | — | ✅ 100% — reference only |
| `dob` | — | ✅ 100% — reference only |
| `allergen_name` | `allergen_name` | ✅ 100% — review symptom-vs-allergen values |
| `allergen_category` | `allergen_category` | ⚠️ constant "Other" — non-informative |
| `specific_allergy_type` | `allergy_type` | ⚠️ 39.7% |
| `criticality_level` | `criticality` | ⚠️ 28.8% |
| `allergy_status` | `status` | ✅ 100% (all Active) |
| `severity_level` | `severity` | ❌ not in export (0%) |
| `reaction_description` | `reaction` | ❌ not in export (0%) |
| `last_occurrence_date` | `onset_date` | ❌ not in export (0%) |
| `source_verifier` | `verified_by` | ✅ 100% |
| `allergy_verification_date` | `verified_date` | ⚠️ 20.0% |
| `most_recent_appointment` | — | ✅ 100% — reference / recency only |

</aside>

---

<aside>
🧑🏻‍⚕️

# Vitals

**Primary Source**: `VitalsExtraction.csv` — 1,000 rows, 1 row per encounter (604 distinct patients)

**Join Logic**:

- → **Patient**: `ehr_patient_id` → `patient_id_from_site_ehr`
- `ehr_source_identifier` = `encounter_id` (100% unique)

🚨

```
⚠️ BLOCKER-adjacent — weight is unusable
   weight_lb_raw is 0.0 for 100% of rows. No real weight data. bmi is likewise suspect —
   387 of 1,000 rows are 0.0 and the non-zero values (14–20) look truncated/unreliable.
   Confirm whether weight/BMI should be imported at all.

⚠️ blood_pressure is a single string field
   Values like "122/78" must be split into systolic/diastolic. 4 rows are the placeholder
   "0/0" (no reading) and should be nulled.

⚠️ pulse_regularity, blood_glucose, vitals_comments empty
   All three columns are 0% filled.

⚠️ height stored in inches with occasional decimals
   height_in includes values like 69.3, 72.3, 60.25 — confirm rounding/target unit.
```

### Field Mapping

| Source Column | Colossus Importer | Status / Notes |
| --- | --- | --- |
| `ehr_patient_id` | `patient_id_from_site_ehr` | ✅ 100% (join key) |
| `encounter_id` | `ehr_source_identifier` | ✅ 100% (unique EHR source id) |
| `first_name` | — | ✅ 100% — reference only |
| `last_name` | — | ✅ 100% — reference only |
| `dob` | — | ✅ 100% — reference only |
| `recorded_date` | `recorded_at` | ✅ [transform] — datetime → date (99.6%) |
| `height_in` | `height_in` | ✅ 99.6% — confirm rounding of decimals |
| `weight_lb_raw` | `weight_lb` | ❌ all 0.0 — no usable data |
| `bmi` | `bmi` | ⚠️ 99.6% but 387 rows are 0.0 and values look unreliable |
| `temperature` | `temperature_f` | ✅ 99.6% |
| `heart_rate_bpm` | `heart_rate` | ✅ 99.6% |
| `pulse_regularity` | `pulse_regularity` | ❌ not in export (0%) |
| `blood_pressure` | `bp_systolic` / `bp_diastolic` | ✅ [transform] — split on `/`; 4 rows "0/0" → null |
| `blood_glucose` | `blood_glucose` | ❌ not in export (0%) |
| `vitals_comments` | `vitals_comments` | ❌ not in export (0%) |
| `recorded_by_staff` | `recorded_by` | ✅ 100% (6 staff) |

</aside>

---

<aside>
👨‍⚕️

# Referring Providers *(Only for DMOps)*

**Primary Source**: `AppointmentExtraction.csv` `Referring Provider` column (name string, 3.2% fill) + `PatientExtraction.csv` `referring_provider_npi` / `primary_care_provider_npi` (3.7% / 4.1% fill)

**Join Logic**:

- → **Referring Provider roster**: name string → NPI *(internal roster — not in export)* `[DMOps]`

🚨

```
⚠️ NPI roster must be supplied — not in export
   No standalone referring-provider file exists. Referring provider appears only as a free-text
   name on 204 of 6,424 appointments (38 distinct names), with no NPI. The PatientExtraction
   referring_provider_npi column is only 3.7% filled and primary_care_provider_npi only 4.1%.

⚠️ Provider names need manual NPI lookup (DMOps)
   Example referring names requiring lookup: "Hasbun, Rene", "YU, Erika", "ALEN, ZOILA",
   "LUGO, LUIS", "Stearns, Pamela". Total distinct referring names on appointments: 38.
```

### Field Mapping

| Source Column | Colossus Importer | Status / Notes |
| --- | --- | --- |
| `[AppointmentExtraction.csv] → Referring Provider` | `referring_provider_name` | ⚠️ 3.2% — name only |
| `[PatientExtraction.csv] → referring_provider_npi` | `referring_provider_npi` | ⚠️ 3.7% |
| `[PatientExtraction.csv] → primary_care_provider_npi` | `pcp_npi` | ⚠️ 4.1% |
| — | `npi` (complete roster) | ❌ internal roster needed — DMOps lookup |

</aside>

---

<aside>
🚷

# Awaiting Data — Insurances, Prior Authorizations, Attachments, Medications, Immunizations, Problem List

None of these entities can be imported from the current export.

- **Insurances** — no insurance file. No payer, policy, subscriber, guarantor, or coverage columns anywhere. `MasterCaseExtraction.Insurance Carrier` is 0% filled.
- **Prior Authorizations** — no prior auth file. `MasterCaseExtraction.Prior Authorization ID` is 0% filled.
- **Attachments / Chart Notes** — no document/attachment files delivered; chart note job cannot run.
- **Medications** — no medications file delivered.
- **Immunizations** — no immunizations file delivered.
- **Problem List (ICD-10)** — no problem list / diagnosis file delivered.

Required columns absent from all current exports: insurance payer & policy fields, prior auth number/visits, attachment files + naming, medication name/dose/frequency, immunization CVX/date, and ICD-10 problem codes.

</aside>

---

# Clarifying Questions for All Pro Medical

# All Pro Medical — Site Call Prep

## Tier 1 — 🔴 Must Ask — Blockers

---

**1. Case active/archived status**

The `MasterCaseExtraction.csv` file has **no status/active/archived column of any kind** across its 40 rows. We cannot derive case archival from the data, and the target system needs a case status.

**Ask:** How should we determine whether a case is active vs archived — is there a rule (e.g. by DOA age), or should all 40 cases import as active?

---

**2. Missing insurance & prior auth data**

There is no insurance file, and the case file's `Insurance Carrier`, `Claim Number`, and `Prior Authorization ID` columns are 0% filled. Insurances and prior authorizations cannot be built at all.

**Ask:** Will you provide a separate insurance and prior-authorization export, or are those entities out of scope for this migration?

---

**3. Guarantor & emergency contact (patients)**

No guarantor or emergency-contact columns exist in any file. If the target marks these required, the build is blocked for those fields.

**Ask:** Can you supply guarantor and emergency-contact data separately, or confirm these are not required?

---

**4. Referring provider NPI roster**

Referring providers appear only as free-text names on 204 of 6,424 appointments (38 distinct names) with no NPI, and only 3.7% of patients carry a `referring_provider_npi`.

| Example name | Needs NPI |
| --- | --- |
| Hasbun, Rene | ✅ |
| YU, Erika | ✅ |
| ALEN, ZOILA | ✅ |
| LUGO, LUIS | ✅ |

**Ask:** Can you provide a referring-provider roster with NPIs, or should DMOps perform manual NPI lookups for the 38 names?

---

**5. Orphan case patients**

Two cases reference patient IDs that don't exist in the patient file:

```
patient_id 15278 — Faulkner, Desiree — case 5
patient_id 17712 — Vermeille, Paulson — case 13
```

**Ask:** Can you re-export these two patients, or should we drop their cases?

---

## Tier 2 — 🟡 Required Clarifications

---

**6. Patient scope — active vs full history**

Only 1,151 of 8,397 patients (13.7%) have any appointment; 7,246 patients have zero appointments.

| Segment | Patients |
| --- | --- |
| With ≥1 appointment | 1,151 |
| No appointments | 7,246 |
| Total | 8,397 |

**Ask:** Do we import all 8,397 patients, or only active patients with appointment history?

---

**7. Default Case sign-off**

Appointments carry no case link. Only 40 cases exist versus 1,151 patients with appointments, so most appointments have no case.

**Ask:** Should we auto-create a Default Case per patient for appointments without a case, or do you want a flag list for cleanup first?

---

**8. Untyped cases**

17 of 40 cases have a blank `Case Type` (typed: MVA 14, LOP 6, WC 3).

**Ask:** How should the 17 untyped cases be classified — import as untyped, or will you provide the case types?

---

**9. Blank appointment statuses**

359 of 6,424 appointment rows (5.6%) have a blank `Appointment Status`.

**Ask:** What status should blank rows default to (e.g. attended/CHK), or should they be excluded?

---

**10. Future appointment scope**

664 appointments are dated after 2026-07-15 (future/scheduled).

**Ask:** Should future scheduled appointments be included in the import?

---

**11. Weight & BMI in vitals**

`weight_lb_raw` is 0.0 for 100% of rows and `bmi` is 0.0 for 387 of 1,000 rows (remaining values look truncated).

**Ask:** Should we import weight/BMI at all, or skip these fields as unreliable?

---

## Tier 3 — 🟢 Quick Confirms

---

**12. Join-key alias**

Allergies and Vitals name the patient key `ehr_patient_id`; Patients, Appointments, and Cases use `patient_id_from_site_ehr`. We plan to treat them as the same identifier.

**Ask:** Confirm `ehr_patient_id` and `patient_id_from_site_ehr` are the same patient identifier.

---

**13. Allergen vs symptom rows**

`allergen_name` mixes true allergens (Sulfur, Plavix) with symptoms ("shortness of breath", "anaphylaxis", "rash").

**Ask:** Should symptom-style rows be imported as allergies, or filtered out?

---

**14. Gender / state / country normalization**

We will normalize gender to {female, male, unknown}, uppercase state (fl/Fl/Florida → FL), and country (US) on import.

**Ask:** Confirm we can normalize casing/variants as described.

---

**15. Junk `preferred_name`**

`preferred_name` is 0.1% filled and the values are addresses/account numbers, not names.

**Ask:** Confirm we should drop `preferred_name` (do not import).

---

**16. Tab-delimited files**

All five `.csv` files are actually tab-delimited.

**Ask:** Confirm the exports are always tab-delimited so we parse them correctly.

---

## **Open with this**

> *"Your patient, appointment, case, allergy, and vitals exports are mapped. We need decisions on case active/archived status, whether insurance/prior-auth/guarantor data is coming, the referring-provider NPI roster, and two orphan case patients — then a few sign-offs on patient scope, Default Case creation, blank statuses, and weight/BMI usability."*
