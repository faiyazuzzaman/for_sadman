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
- [x]  Insurances linked to appointment (via patient — no direct appt-insurance key)
- [x]  Prior auth linked to appointment (⚠️ Option A/B decision — needs GLD)
- [x]  Referring provider linked to appointment (only 204/6,424 rows — 3.2%)

### 📁 Cases
- [x]  Insurances linked to case (via patient — case file has no insurance key)
- [x]  Prior auth linked to case (via patient — case file has no auth key)
- [x]  Referring provider linked to case (not present on case file — via appointment only)
- [x]  Logic to select the appropriate insurance for cases with multiple options (priority: Primary > Secondary > Tertiary)
- [x]  Logic to determine whether a case is archived or not (⚠️ no status column — needs site input)
- [x]  EHR Source Identifier for Cases (`ehr_case_identifier`)

### Insurances
- [x]  Logic to import correct guarantor for non-self insurances (guarantor fields present; relation code 1=self)

### 📋 Prior Authorizations
- [x]  Prior auth linked to case (via patient — no direct case key)
- [x]  Prior auth linked to insurance (`insurance_company_name` matches 73/81 payer names; or `referral_internal_id`)
- [x]  Prior auth linked to appointment (⚠️ Option A/B decision)
- [x]  Confirm whether we are importing total visits = remaining visits or not (1,904 rows have equal values)
    - [x]  If total visits = remaining visits, confirm documented logic for when to link a prior auth to an appointment
- [x]  De-dupe logic for prior auths with the same number (6,343 rows → 4,769 distinct patient+auth#)
- [x]  Logic to handle prior auths with empty numbers or non-alphanumeric (392 blank; 2,432 non-standard)
- [x]  Logic to select the appropriate prior auth for insurances/cases with multiple
- [x]  Logic to separate visit limits / referrals from prior auths (`REF REQ` / `no auth req` rows = referrals)
- [x]  EHR Source Identifier for Auths (`referral_internal_id`)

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
- [x]  Medications scope defined (4,028 rows; all status Inactive; dose embedded in name/sig)
- [x]  Vitals scope defined (1,000 encounter rows; weight/BP/glucose gaps flagged)
- [x]  Allergies scope defined (925 rows; severity/reaction fields empty)
- [ ]  Immunizations scope defined (no immunizations file in export — awaiting data)
- [x]  Problem list scope defined (ICD-10 codes) (5,877 rows; ⚠️ `diagnosis_name` empty — code-only)

---

## Raw Files

[AllergiesExtraction.csv](AllergiesExtraction.csv)
[AppointmentExtraction.csv](AppointmentExtraction.csv)
[AuthExtraction.csv](AuthExtraction.csv)
[InsuranceExtraction.csv](InsuranceExtraction.csv)
[MasterCaseExtraction.csv](MasterCaseExtraction.csv)
[MedicationsExtraction.csv](MedicationsExtraction.csv)
[PatientExtraction.csv](PatientExtraction.csv)
[ProblemList.csv](ProblemList.csv)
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
| InsuranceExtraction.csv | insurance_extraction.csv | Insurances; Guarantors |
| AuthExtraction.csv | auth_extraction.csv | Prior Authorizations; Referrals; Insurance supplement |
| MedicationsExtraction.csv | medications_extraction.csv | Medications |
| ProblemList.csv | problem_list.csv | Problem List (ICD-10) |
| AllergiesExtraction.csv | allergies_extraction.csv | Allergies |
| VitalsExtraction.csv | vitals_extraction.csv | Vitals |

---

## Data Linking & Relationship Map

Universal join key: patient id, which appears under three different column names across files — `patient_id_from_site_ehr` (Patients, Appointments, Cases, Medications), `ehr_patient_id` (Allergies, Vitals, Auth, Insurance), `patientid` (ProblemList) → `patient_id_from_site_ehr`

> ⚠️ The patient key is named inconsistently: `patient_id_from_site_ehr` (Patients/Appointments/Cases/Medications), `ehr_patient_id` (Allergies/Vitals/Auth/Insurance), and `patientid` (ProblemList). All three share the same identifier space — alias them on load.

> ⚠️ Secondary "referral / request" id backbone: `referral_internal_id` (Auth, 5,815 distinct), `Unique_Record_ID` (Insurance, 2,292), and `ReqID` (Medications, 4,028) overlap heavily (Med∩Auth = 3,364; Ins∩Auth = 1,875; Med∩Ins = 1,871). This is the referral/encounter request key that ties an auth to the insurance and medication it was raised for.

| Target Object | Left File | Key | Right File | Key |
| --- | --- | --- | --- | --- |
| Patients | PatientExtraction.csv | `patient_id_from_site_ehr` | *(root — no join needed)* | — |
| Appointments | AppointmentExtraction.csv | `patient_id_from_site_ehr` | PatientExtraction.csv | `patient_id_from_site_ehr` |
| Cases | MasterCaseExtraction.csv | `patient_id_from_site_ehr` | PatientExtraction.csv | `patient_id_from_site_ehr` |
| Insurances | InsuranceExtraction.csv | `ehr_patient_id` | PatientExtraction.csv | `patient_id_from_site_ehr` |
| Prior Auths | AuthExtraction.csv | `ehr_patient_id` | PatientExtraction.csv | `patient_id_from_site_ehr` |
| Medications | MedicationsExtraction.csv | `patient_id_from_site_ehr` | PatientExtraction.csv | `patient_id_from_site_ehr` |
| Problem List | ProblemList.csv | `patientid` | PatientExtraction.csv | `patient_id_from_site_ehr` |
| Allergies | AllergiesExtraction.csv | `ehr_patient_id` | PatientExtraction.csv | `patient_id_from_site_ehr` |
| Vitals | VitalsExtraction.csv | `ehr_patient_id` | PatientExtraction.csv | `patient_id_from_site_ehr` |
| Prior Auth → Insurance | AuthExtraction.csv | `ehr_patient_id` + `insurance_company_name` | InsuranceExtraction.csv | `ehr_patient_id` + `Insurance Name` |
| Prior Auth → Insurance (alt) | AuthExtraction.csv | `referral_internal_id` | InsuranceExtraction.csv | `Unique_Record_ID` |
| Medication → Referral/Auth | MedicationsExtraction.csv | `ReqID` | AuthExtraction.csv | `referral_internal_id` |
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

### **Insurances**

**Report:** `InsuranceExtraction.csv`

**Count:** distinct on `Unique_Record_ID` → **2,292** policies (across 1,371 distinct patients; up to 12 policies per patient, 565 patients with >1)

**Joins:** `ehr_patient_id` → PatientExtraction.csv

**Filters:** none for total. For active coverage, filter `Insurance priority` ≠ `Terminated` (569 terminated) and ≠ `Undefined` (51). Active breakdown: Primary 1,308 / Secondary 357 / Tertiary 7. Note 14 insurance patients are not in the Patient file (orphans).

### **Prior Authorizations**

**Report:** `AuthExtraction.csv`

**Count:** total rows → **6,343**; distinct on `referral_internal_id` (auth detail key) → **5,815**; distinct on (`ehr_patient_id` + `authorization_number`) → **4,769**. Across 1,322 distinct patients.

**Joins:** `ehr_patient_id` → PatientExtraction.csv; `insurance_company_name` → InsuranceExtraction.csv `Insurance Name` (73/81 match).

**Filters:** For **true prior auths**, exclude referral/visit-limit rows: 392 blank `authorization_number` + 2,432 non-standard values (`no auth req`, `REF REQ`, `NO AUTH REQUIRED`, etc.) and consider `incoming_or_outgoing = O` (1,427 outgoing referrals). Distinguish the `auth detail key` (`referral_internal_id`) from the `auth #` (`authorization_number`) when counting.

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

### **Medications**

**Report:** `MedicationsExtraction.csv`

**Count:** distinct on `ReqID` → **4,028** (across 378 distinct patients)

**Joins:** `patient_id_from_site_ehr` → PatientExtraction.csv

**Filters:** none. All rows are `status = Inactive`. Note 2 medication patients are not in the Patient file (orphans).

### **Problem List**

**Report:** `ProblemList.csv`

**Count:** distinct on `SlNo` → **5,877** problem rows (across 2,793 distinct patients; 570 distinct ICD-10 codes)

**Joins:** `patientid` → PatientExtraction.csv

**Filters:** all rows are `wustatus = confirmed`, `Resolved = 0`, `deleteFlag = 0`, `inactiveFlag = 0` (no filtering needed). `encounterid` barely overlaps Vitals (8) or Appointments (48) — treat as its own encounter space.

---

## ❌ Out of Scope - Unavailable

```
Fields missing by entity (structured)

***Patients***
Missing entirely: emergency contact fields (guarantor now available via InsuranceExtraction.csv)
Sparse: ssn (17.9%), email (32.8%), patient_cell_phone (40.7%), referral_id (37.4%)
Columns exist, almost empty (<13%): marital_status (12.5%), primary_care_provider_first_name (5.4%),
    primary_care_provider_last_name (5.4%), primary_care_provider_npi (4.1%), referring_provider_npi (3.7%),
    middle_name (3.2%), patient_notes (4.9%), gender_identity (1.2%), preferred_name (0.1% — junk values),
    pronouns (0.0%), primary_care_provider_middle_name (0.4%)
Always constant / non-informative: current_patient_balance (all 0), current_guarantor_balance (all 0)

***Appointments***
Missing entirely: case link column (Default Case rule); direct insurance/prior-auth key (linked via patient)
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
Missing entirely (columns exist but 0% filled): Insurance Type, Policy Holder First Name, Policy Holder Last Name,
    Insurance Additional Info, all Worker's Compensation columns (15 WC fields — claim #, accident date/state,
    employer name/address/phone/email/status)
Sparse: Policy Effective Dates From (21.5%), Policy Expiry Dates To (3.4%), Group Number (11.0%),
    Insurance Description (4.2%), Guarantor MI (6.0%), Guarantor Country / Policy Holder Country (4.9%)
Note: subscriber (policy holder) NAME is unavailable although sex/DOB/address are present;
    guarantor block IS available (first/last 100%, DOB 100%, phone 98.8%, email 63.3%)

***Prior Authorizations***
Sparse: referral_number (1.6%), auth_cpt_codes (15.9%), group_number (25.4%), policy_effective_date (45.6%),
    policy_expiry_date (3.6%)
Data-quality: 392 blank authorization_number; 2,432 non-standard values (referrals/visit limits, not true auths);
    11 rows visits_remaining = -1 (invalid); policy_subscriber_number contains junk (e.g. "DOA 05/14/2019")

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

***Medications***
Missing entirely: no dedicated dose / route / stop-date columns (dose embedded in med_name + sig free-text);
    all rows status = Inactive (no active medications)
Sparse: duration (98.0%), internal_notes (77.8%)

***Problem List***
Missing entirely (columns exist but 0% filled): diagnosis_name (code-only — ICD-10 description lookup needed),
    onsetdate, ProblemType, Risk, condition, ResolvedOn
BLOCKER-adjacent: diagnosis_name is 0% — every row carries icd10_code but no human-readable description

***Immunizations***
Missing entirely: no immunizations file delivered in this export.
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

⚠️ Guarantor now sourced from InsuranceExtraction.csv (emergency contact still absent)
   Guarantor first/last name, DOB, sex, address, phone (98.8%) and email (63.3%) are available
   on the insurance file. Emergency-contact columns still do not exist anywhere — BLOCKER only
   if the target marks emergency contact REQUIRED.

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
| `[InsuranceExtraction.csv] → Guarantor *` | `guarantor_*` | ✅ via join — see Insurances section |
| — | `emergency_contact_*` | ❌ not in export |

</aside>

---

<aside>
🧑🏻‍⚕️

# Insurances

**Primary Source**: `InsuranceExtraction.csv` — 2,292 rows, 1 row per patient-policy (1,371 distinct patients; up to 12 policies per patient)
+ `AuthExtraction.csv` — supplement for payer name / policy subscriber number (73/81 payers match)

**Join Logic**:

- → **Patient**: `ehr_patient_id` → `patient_id_from_site_ehr`
- → **Guarantor**: guarantor block carried inline on each row (relation code `1` = self, `2` = other)
- → **Referral/Auth**: `Unique_Record_ID` → AuthExtraction `referral_internal_id` (1,875 overlap)
- `ehr_source_identifier` = `Unique_Record_ID`

🚨

```
⚠️ Coverage-selection logic for multiple policies
   565 patients have >1 insurance row (max 12). Import all and rank by `Insurance priority`:
   Primary (1,308) > Secondary (357) > Tertiary (7). Terminated (569) and Undefined (51) rows
   should be excluded from active coverage (confirm with site).

⚠️ Subscriber (policy holder) NAME is missing
   Policy Holder First Name and Last Name are 0% filled, though Policy Holder Sex, DOB, and
   full address ARE present. For self policies (relation code 1 = 2,287 of 2,292 rows) the
   subscriber can be defaulted to the patient. Only 5 rows are non-self (code 2).

⚠️ Worker's Compensation columns entirely empty
   All 15 Worker's Comp fields (claim #, accident date/state, employer name/address/phone/etc.)
   are 0% filled — even though 3 WC cases exist in MasterCaseExtraction. WC insurance detail
   cannot be imported from this file.

⚠️ Coverage Benefits is a packed string
   e.g. "Copay: 24.00 | PCP: 0.00 | Spec: 0.00 | AssignBen: Y". Parse into copay / assignment-of-
   benefits fields on import (33 distinct patterns).

⚠️ Policy dates sparse; casing not normalized
   Policy Effective From 21.5%, Policy Expiry To 3.4%. Guarantor/Policy Holder State has fl/fL/
   florida variants — normalize to FL. 14 insurance patients are orphans (not in the patient file).
```

### Field Mapping — Insurance / Policy

| Source Column | Colossus Importer | Status / Notes |
| --- | --- | --- |
| `ehr_patient_id` | `patient_id_from_site_ehr` | ✅ 100% (join key) |
| `Unique_Record_ID` | `ehr_source_identifier` | ✅ 100% (unique policy id) |
| `Insurance Name` | `payer_name` | ✅ 100% (240 distinct) |
| `Insurance priority` | `coverage_rank` | ✅ [transform] — Primary/Secondary/Tertiary; Terminated/Undefined → exclude |
| `Policy Number` | `policy_number` | ✅ 100% — some junk (e.g. "DOA 05/14/2019") to scrub |
| `Group Number` | `group_number` | ⚠️ 11.0% |
| `Policy Effective Dates From` | `policy_effective_date` | ⚠️ 21.5% — `MM/DD/YYYY → YYYY-MM-DD` |
| `Policy Expiry Dates To` | `policy_expiry_date` | ⚠️ 3.4% |
| `Insurance Type` | `insurance_type` | ❌ not in export (0%) |
| `Policy Holder First Name` | `subscriber_first_name` | ❌ 0% — default to patient for self policies |
| `Policy Holder Last Name` | `subscriber_last_name` | ❌ 0% — default to patient for self policies |
| `Policy Holder Sex` | `subscriber_sex` | ✅ [transform] — lowercase enum |
| `Policy Holder Date of Birth` | `subscriber_dob` | ✅ 100% |
| `Policy Holder Relationship` | `subscriber_relationship` | ✅ [transform] — 1=self, 2=other |
| `Policy Holder Address 1/2/City/State/Postal` | `subscriber_address_*` | ✅ ~99% — normalize state casing |
| `Policy Holder Phone Number` | `subscriber_phone` | ✅ 98.8% |
| `Coverage Benefits` | `copay` / `assign_benefits` | ✅ [transform] — parse packed string |
| Worker's Comp * (15 cols) | `wc_*` | ❌ not in export (all 0%) |

### Field Mapping — Guarantor

| Source Column | Colossus Importer | Status / Notes |
| --- | --- | --- |
| `Guarantor First Name` | `guarantor_first_name` | ✅ 100% |
| `Guarantor MI` | `guarantor_middle_name` | ⚠️ 6.0% |
| `Guarantor Last Name` | `guarantor_last_name` | ✅ 100% — some "Do Not Use" values to review |
| `Guarantor Sex` | `guarantor_sex` | ✅ [transform] — lowercase enum |
| `Guarantor Date of Birth` | `guarantor_dob` | ✅ [transform] — `MM/DD/YYYY → YYYY-MM-DD` |
| `Guarantor Patient Relation` | `guarantor_relationship` | ✅ [transform] — 1=self (2,286), 2=other (5), 0 (1) |
| `Guarantor Language Preference` | `guarantor_language` | ⚠️ 89.1% |
| `Guarantor Address 1/2/City/State/Postal` | `guarantor_address_*` | ✅ ~99% — normalize state casing |
| `Guarantor Phone Number` | `guarantor_phone` | ✅ 98.8% |
| `Guarantor Email` | `guarantor_email` | ⚠️ 63.3% |
| `Guarantor Additional Info` | `guarantor_notes` | ❌ not in export (0%) |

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

⚠️ Insurance & prior auth columns are empty ON THE CASE FILE
   Insurance Carrier, Claim Number, Prior Authorization ID, Employer Name, and all Court /
   Injury address columns are 0% filled here. Case→insurance and case→auth linkage must be
   derived via the patient (InsuranceExtraction / AuthExtraction share `ehr_patient_id`),
   not from this file.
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

# Prior Authorizations

**Primary Source**: `AuthExtraction.csv` — 6,343 rows, 1 row per auth/referral detail (1,322 distinct patients)

**Import model**: 6,343 auth-bearing rows → separate true auths from referrals/visit-limits → dedupe on (`ehr_patient_id` + `authorization_number`) → **4,769** unique auth records (5,815 distinct `referral_internal_id`).

**Join Logic**:

- → **Patient**: `ehr_patient_id` → `patient_id_from_site_ehr`
- → **Insurance**: `insurance_company_name` → InsuranceExtraction `Insurance Name` (73/81 match); or `referral_internal_id` → `Unique_Record_ID`
- → **Case**: via patient (no direct case key on auth file)
- → **Appointment**: Option A/B (see warning)
- `ehr_source_identifier` = `referral_internal_id` (auth detail key)

🚨

```
⚠️ BLOCKER — Option A vs Option B (visits + appointment linking) — needs Go-Live Date
   visits_authorized and visits_remaining are both 100% filled, and 1,904 of 6,343 rows have
   visits_authorized == visits_remaining. Decision required:
     Option A — import total visits (visits_authorized); link ALL appointments to prior auths.
     Option B — import remaining visits (visits_remaining); link only FUTURE appointments
                (post-GLD) to prior auths.
   No Go-Live Date has been provided — GLD is required to execute Option B.

⚠️ Separate referrals / visit limits from true prior auths
   authorization_number is only "true auth" on some rows. 392 are blank and 2,432 carry
   non-auth text. Distinct non-standard values (285) incl:
     "no auth req" (636), "REF REQ" (367), "NO AUTH REQ" (300), "no auth required" (174),
     "Ref request" (150), "NO AUTH REQUIRED" (147), "NOT REQ" (95), "FU REF REQ" (78)
   Also incoming_or_outgoing = O (1,427) marks outgoing referrals. Import these as
   referrals/visit-limits, NOT as prior auths.

⚠️ De-dupe rule
   Dedupe key: (ehr_patient_id + authorization_number). 6,343 rows → 4,769 distinct.
   Tiebreaker: keep the most recent auth_effective_start (or the addressed row over open).

⚠️ Invalid / junk values
   11 rows have visits_remaining = -1 (invalid — floor to 0). policy_subscriber_number and
   group_number contain junk like "DOA 05/14/2019", "$42 COPAY", "DOA- 8/20/2019".

⚠️ auth_reason contains free-text PII
   auth_reason (96.3%) embeds external provider names, addresses, and phone numbers
   (e.g. "Ref to Dr ... 954-763-6655. 1601 S Andrew Ave ..."). Import as note only; do not
   attempt to parse into structured provider fields.
```

### Field Mapping

| Source Column | Colossus Importer | Status / Notes |
| --- | --- | --- |
| `ehr_patient_id` | `patient_id_from_site_ehr` | ✅ 100% (join key) |
| `referral_internal_id` | `ehr_source_identifier` | ✅ 100% (auth detail key) |
| `authorization_number` | `auth_number` | ⚠️ 93.8% — 392 blank; 2,432 non-standard = referrals |
| `referral_number` | `referral_number` | ⚠️ 1.6% |
| `incoming_or_outgoing` | `direction` | ✅ 100% — I (4,916) / O (1,427 = referral) |
| `auth_status` | `auth_status` | ✅ [transform] — addressed / open / Pending |
| `auth_effective_start` | `auth_start_date` | ✅ [transform] — datetime → date |
| `auth_effective_end` | `auth_end_date` | ✅ [transform] — datetime → date |
| `visits_authorized` | `visits_total` | ✅ 100% — Option A source |
| `visits_remaining` | `visits_remaining` | ✅ 100% — Option B source; 11 rows = -1 → floor 0 |
| `insurance_company_name` | `payer_name` (link) | ✅ 99.5% — join to InsuranceExtraction |
| `policy_subscriber_number` | `subscriber_number` | ⚠️ 94.5% — scrub junk (e.g. "DOA ...") |
| `group_number` | `group_number` | ⚠️ 25.4% — scrub junk |
| `policy_effective_date` | `policy_effective_date` | ⚠️ 45.6% |
| `policy_expiry_date` | `policy_expiry_date` | ⚠️ 3.6% |
| `auth_icd_10_codes` | `icd10_codes` | ✅ 100% — comma-separated multi-value |
| `auth_cpt_codes` | `cpt_codes` | ⚠️ 15.9% — comma-separated multi-value |
| `auth_reason` | `auth_notes` | ⚠️ 96.3% — free-text, contains PII |
| `dob` | — | ✅ 100% — reference only |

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
🧑🏻‍⚕️

# Medications

**Primary Source**: `MedicationsExtraction.csv` — 4,028 rows, 1 row per medication order (378 distinct patients)

**Join Logic**:

- → **Patient**: `patient_id_from_site_ehr` → `patient_id_from_site_ehr`
- → **Referral/Auth**: `ReqID` → AuthExtraction `referral_internal_id` (3,364 overlap)
- `ehr_source_identifier` = `ReqID`

🚨

```
⚠️ All medications are Inactive
   status = "Inactive" for all 4,028 rows. There are no active medications in this export.
   Confirm whether historical/inactive meds should be imported (likely yes as history).

⚠️ No structured dose / route / stop-date
   Dose and frequency are embedded in med_name (e.g. "Fentanyl 50 MCG/HR Patch 72 Hour") and
   the sig free-text (e.g. "1 tablet at bedtime as needed (frequency: qhs)"). There is no
   separate dose, route, or stop-date column. Parse from med_name + sig if the target requires
   structured fields.

⚠️ Controlled-substance heavy + provider concentration
   med_name includes opioids (Fentanyl, Oxycodone, Hydrocodone-Ibuprofen). provider_name is
   effectively one prescriber — Felix Ramirez (4,027) + Kianfa Martinez-Lu (1). No prescriber NPI.
```

### Field Mapping

| Source Column | Colossus Importer | Status / Notes |
| --- | --- | --- |
| `patient_id_from_site_ehr` | `patient_id_from_site_ehr` | ✅ 100% (join key) |
| `ReqID` | `ehr_source_identifier` | ✅ 100% (unique) |
| `med_name` | `medication_name` | ✅ 100% — dose/form embedded |
| `sig` | `sig` | ✅ 100% — free-text directions + frequency |
| `start_date` | `start_date` | ✅ 100% (`YYYY-MM-DD`) |
| `duration` | `duration_days` | ⚠️ 98.0% |
| `provider_name` | `prescriber_name` | ✅ 100% — name only, no NPI |
| `status` | `status` | ✅ 100% — all "Inactive" |
| `internal_notes` | `notes` | ⚠️ 77.8% — contains ICD-10 refs |
| — | `dose` / `route` / `stop_date` | ❌ not in export — parse from med_name/sig |

</aside>

---

<aside>
🧑🏻‍⚕️

# Problem List

**Primary Source**: `ProblemList.csv` — 5,877 rows, 1 row per patient-problem (2,793 distinct patients; 570 distinct ICD-10 codes)

**Join Logic**:

- → **Patient**: `patientid` → `patient_id_from_site_ehr`
- `ehr_source_identifier` = `SlNo`

🚨

```
⚠️ BLOCKER-adjacent — diagnosis name is code-only
   icd10_code is 100% filled (e.g. G95.0, I73.1, M54.16) but diagnosis_name is 0% filled.
   An ICD-10 code→description lookup is required to populate human-readable problem names.

⚠️ Onset date and clinical detail missing
   onsetdate, ProblemType, Risk, condition, and ResolvedOn are 0% filled. Only encounter_date
   (100%) is available as a date anchor.

⚠️ Encounter id is its own space
   encounterid (4,305 distinct) barely overlaps Vitals encounter_id (8) or Appointment
   ehr_source_identifier (48). Do not attempt to join problems to visits by encounter id.

⚠️ Status flags are constant
   wustatus = confirmed, Resolved = 0, deleteFlag = 0, inactiveFlag = 0 for all rows —
   all problems are active/confirmed. No resolved-problem history to import.
```

### Field Mapping

| Source Column | Colossus Importer | Status / Notes |
| --- | --- | --- |
| `patientid` | `patient_id_from_site_ehr` | ✅ 100% (join key) |
| `SlNo` | `ehr_source_identifier` | ✅ 100% (unique) |
| `icd10_code` | `icd10_code` | ✅ 100% (570 distinct) |
| `diagnosis_name` | `problem_name` | ❌ 0% — requires ICD-10 description lookup |
| `encounter_date` | `diagnosed_date` | ✅ [transform] — datetime → date |
| `wustatus` | `status` | ✅ 100% (all "confirmed") |
| `Resolved` | `is_resolved` | ✅ 100% (all 0 = unresolved) |
| `encounterid` | `encounter_id` | ✅ 100% — standalone space, do not join to visits |
| `specify` | `problem_qualifier` | ⚠️ 0.3% |
| `problem_notes` | `notes` | ⚠️ 0.1% |
| `onsetdate` | `onset_date` | ❌ not in export (0%) |
| `ProblemType` / `Risk` / `condition` | `problem_type` / `risk` / `condition` | ❌ not in export (0%) |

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

# Awaiting Data — Attachments & Immunizations

The following entities still cannot be imported from the current export (Insurances, Prior Authorizations, Medications, and Problem List are now covered by the newly delivered files above).

- **Attachments / Chart Notes** — no document/attachment files delivered; the chart note job cannot run. Required: the attachment files themselves + naming convention + patient linkage.
- **Immunizations** — no immunizations file delivered. Required: vaccine (CVX) code, administration date, and patient linkage.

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

**2. Prior auth — Option A vs Option B + Go-Live Date**

`AuthExtraction.csv` provides both `visits_authorized` and `visits_remaining` (both 100% filled), and 1,904 of 6,343 rows have the two values equal. We need to know which visit model to import and how to link auths to appointments — and Option B requires a Go-Live Date to define the future-appointment cutoff.

| Option | Visits imported | Appointment linking |
| --- | --- | --- |
| A | `visits_authorized` (total) | link ALL appointments |
| B | `visits_remaining` | link only FUTURE appointments (post-GLD) |

**Ask:** Do we import total visits and link all appointments (Option A) or remaining visits and link only post-Go-Live appointments (Option B) — and what is the Go-Live Date?

---

**3. Problem List — ICD-10 descriptions**

`ProblemList.csv` has `icd10_code` 100% filled (570 distinct codes, e.g. `G95.0`, `M54.16`) but `diagnosis_name` is 0% filled. The problems have codes but no human-readable descriptions.

**Ask:** Should we populate problem descriptions from a standard ICD-10 code→description lookup, or will you provide the diagnosis names?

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

**5. Orphan patients across files**

Several records reference patient IDs that don't exist in `PatientExtraction.csv`:

| File | Orphan patients |
| --- | --- |
| MasterCaseExtraction.csv | 2 (`15278` Faulkner, Desiree — case 5; `17712` Vermeille, Paulson — case 13) |
| InsuranceExtraction.csv | 14 |
| MedicationsExtraction.csv | 2 |

**Ask:** Can you re-export the missing patients, or should we drop the orphaned case / insurance / medication rows?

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

**12. Prior auth — referrals vs true authorizations**

Of 6,343 auth rows, 392 have a blank `authorization_number` and 2,432 carry non-auth text — these are referrals / visit-limits, not real prior auths.

| Value | Count |
| --- | --- |
| `no auth req` | 636 |
| `REF REQ` | 367 |
| `NO AUTH REQ` | 300 |
| `no auth required` | 174 |
| `Ref request` | 150 |
| *(outgoing referrals, `incoming_or_outgoing = O`)* | 1,427 |

**Ask:** Should these referral / "no auth required" rows import as referrals/visit-limits (separate from prior auths), or be excluded entirely?

---

**13. Insurance — active vs terminated coverage**

`Insurance priority` includes 569 `Terminated` and 51 `Undefined` rows alongside active Primary (1,308) / Secondary (357) / Tertiary (7). 565 patients carry more than one policy (up to 12).

**Ask:** Should we import terminated/undefined policies as historical coverage, or only active Primary/Secondary/Tertiary?

---

**14. Medications — inactive-only history**

Every one of the 4,028 medication rows has `status = Inactive`; there are no active medications, and the set is opioid-heavy from a single prescriber.

**Ask:** Confirm we should import these as historical (inactive) medications.

---

## Tier 3 — 🟢 Quick Confirms

---

**15. Join-key alias**

The patient key is named three ways: `patient_id_from_site_ehr` (Patients/Appointments/Cases/Medications), `ehr_patient_id` (Allergies/Vitals/Auth/Insurance), and `patientid` (ProblemList). We plan to treat all three as the same identifier.

**Ask:** Confirm these three column names all refer to the same patient identifier.

---

**16. Insurance subscriber name defaulting**

`Policy Holder First/Last Name` is 0% filled, but relationship code `1` (self) covers 2,287 of 2,292 policies. We plan to default the subscriber name to the patient for self policies.

**Ask:** Confirm we can default subscriber name = patient for self (code 1) policies.

---

**17. Allergen vs symptom rows**

`allergen_name` mixes true allergens (Sulfur, Plavix) with symptoms ("shortness of breath", "anaphylaxis", "rash").

**Ask:** Should symptom-style rows be imported as allergies, or filtered out?

---

**18. Gender / state / country normalization**

We will normalize gender to {female, male, unknown}, uppercase state (fl/Fl/Florida → FL), and country (US) on import — across Patients and Insurance/Guarantor blocks.

**Ask:** Confirm we can normalize casing/variants as described.

---

**19. Junk `preferred_name`**

`preferred_name` is 0.1% filled and the values are addresses/account numbers, not names.

**Ask:** Confirm we should drop `preferred_name` (do not import).

---

**20. Tab-delimited files**

All nine `.csv` files are actually tab-delimited.

**Ask:** Confirm the exports are always tab-delimited so we parse them correctly.

---

## **Open with this**

> *"Your patient, appointment, case, insurance, prior-auth, medication, problem-list, allergy, and vitals exports are all mapped. We need decisions on case active/archived status, the prior-auth Option A vs B model plus your Go-Live Date, ICD-10 problem descriptions, the referring-provider NPI roster, emergency-contact data, and the orphan patients — then a few sign-offs on patient scope, Default Case creation, referral-vs-auth handling, and active-vs-terminated insurance."*
