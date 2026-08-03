-- Appointment data-quality metrics.
--
-- Filters:
--   table23.selectedRow.site_id  -> required site
--   select25.selectedItem.id     -> optional facility
--   switch4.value                -> FALSE = upcoming appointments, TRUE = past appointments
--   date_7.value                 -> optional lower bound on appointments.from_date_range
--   date_8.value                 -> optional upper bound on appointments.to_date_range
--
-- Both date bounds are independently optional: leaving either (or both) empty
-- removes that side of the range, so an empty pair scans every date.

WITH params AS (
  SELECT
    {{ table23.selectedRow.site_id }}::bigint            AS site_id,
    NULLIF({{ select25.selectedItem.id }}, '')::bigint   AS facility_id,
    NULLIF({{ date_7.value }}, '')::date                 AS start_date,
    NULLIF({{ date_8.value }}, '')::date                 AS end_date
),

prior_auth_counts AS (
  SELECT
    p.id AS patient_id,
    COUNT(DISTINCT pa.id) AS no_prior_auths
  FROM appointments
  JOIN patients p
    ON p.id = appointments.patient_id
  LEFT JOIN prior_auths pa
    ON pa.patient_id = p.id
   AND pa.effective_date <= CURRENT_DATE
  CROSS JOIN params prm
  WHERE appointments.site_id = prm.site_id
    AND (prm.facility_id IS NULL OR appointments.facility_id = prm.facility_id)
    AND (
      ({{ switch4.value }} = FALSE AND appointments.from_date_range::date >= CURRENT_DATE)
      OR
      ({{ switch4.value }} = TRUE  AND appointments.from_date_range::date <  CURRENT_DATE)
    )
    AND (prm.start_date IS NULL OR appointments.from_date_range::date >= prm.start_date)
    AND (
      prm.end_date IS NULL
      OR COALESCE(appointments.to_date_range, appointments.from_date_range)::date <= prm.end_date
    )
  GROUP BY 1
),

future_appts AS (
  SELECT
    a.id,
    a.patient_id,
    a.case_id,
    a.appointment_type,
    a.primary_pii_id,
    a.referring_provider_id,
    a.appointment_status,
    a.rendering_provider_id,
    a.supervising_provider_id,
    a.from_date_range,
    a.to_date_range,
    a.site_id,
    a.facility_id,
    a.prior_auth_id AS appt_prior_auth_id,
    pac.no_prior_auths,
    eat.id AS ehr_appt_type_id,
    eat.duration_in_minutes AS ehr_appt_type_duration
  FROM appointments a
  LEFT JOIN appointments_auxiliary_data aad ON aad.appointment_id = a.id
  LEFT JOIN ehr_appointment_types eat ON eat.id = aad.appointment_type_id
  LEFT JOIN prior_auth_counts pac ON a.patient_id = pac.patient_id
  CROSS JOIN params prm
  WHERE a.site_id = prm.site_id
    AND (prm.facility_id IS NULL OR a.facility_id = prm.facility_id)
    AND (
      ({{ switch4.value }} = FALSE AND a.from_date_range::date >= CURRENT_DATE)
      OR
      ({{ switch4.value }} = TRUE  AND a.from_date_range::date <  CURRENT_DATE)
    )
    AND (prm.start_date IS NULL OR a.from_date_range::date >= prm.start_date)
    AND (
      prm.end_date IS NULL
      OR COALESCE(a.to_date_range, a.from_date_range)::date <= prm.end_date
    )
),

appts_with_cases AS (
  SELECT
    fa.id,
    fa.patient_id,
    fa.case_id,
    fa.appointment_type,
    fa.primary_pii_id,
    fa.referring_provider_id,
    fa.appointment_status,
    fa.rendering_provider_id,
    fa.supervising_provider_id,
    fa.from_date_range,
    fa.to_date_range,
    fa.site_id,
    fa.facility_id,
    fa.appt_prior_auth_id,
    fa.no_prior_auths,
    fa.ehr_appt_type_id,
    fa.ehr_appt_type_duration,
    ac.patient_insurance_info_id,
    ac.prior_auth_id AS case_pa_id,
    pa_case.effective_date AS case_pa_effective_date,
    pa_case.expiration_date AS case_pa_expiration_date,
    fac.is_archived_in_insights AS facility_status
  FROM future_appts fa
  JOIN patients ON fa.patient_id = patients.id
  JOIN facilities fac ON fac.id = fa.facility_id
  LEFT JOIN appointment_cases ac ON fa.case_id = ac.id
  LEFT JOIN prior_auths pa_case
    ON ac.prior_auth_id = pa_case.id
   AND pa_case.effective_date <= CURRENT_DATE
  WHERE fa.appointment_status NOT IN ('ARCHIVED', 'CANCELLED', 'NO_SHOW')
    AND patients.full_name NOT ILIKE '%test%'
    AND patients.full_name NOT ILIKE '%demo%'
    AND patients.full_name NOT ILIKE '%new%'
    AND patients.full_name NOT ILIKE '%open%'
    AND patients.full_name NOT ILIKE '%training%'
    AND patients.full_name NOT ILIKE '%qa%'
    AND patients.full_name NOT ILIKE '%dummy%'
    AND patients.full_name NOT ILIKE '%sample%'
    AND patients.full_name NOT ILIKE '%etc%'
)

SELECT
  COUNT(*) AS total_appts,

  MIN(awc.from_date_range)::date AS date_range_start,
  MAX(COALESCE(awc.to_date_range, awc.from_date_range))::date AS date_range_end,

  1.0 * SUM(CASE WHEN awc.appointment_type IS NOT NULL THEN 1 ELSE 0 END)
      / NULLIF(COUNT(*), 0) AS pct_with_appointment_type,

  1.0 * SUM(CASE WHEN awc.ehr_appt_type_duration IS NOT NULL THEN 1 ELSE 0 END)
      / NULLIF(COUNT(*), 0) AS pct_with_valid_appointment_type,

  1.0 * SUM(CASE WHEN awc.primary_pii_id IS NOT NULL THEN 1 ELSE 0 END)
      / NULLIF(COUNT(*), 0) AS pct_with_insurance,

  1.0 * SUM(CASE WHEN awc.case_id IS NOT NULL THEN 1 ELSE 0 END)
      / NULLIF(COUNT(*), 0) AS pct_with_case,

  1.0 * SUM(CASE WHEN awc.patient_insurance_info_id = awc.primary_pii_id THEN 1 ELSE 0 END)
      FILTER (WHERE awc.case_id IS NOT NULL)
      / NULLIF(COUNT(*) FILTER (WHERE awc.case_id IS NOT NULL), 0) AS pct_with_insurance_on_linked_case,

  1.0 * SUM(CASE WHEN awc.referring_provider_id IS NOT NULL THEN 1 ELSE 0 END)
      / NULLIF(COUNT(*), 0) AS pct_with_referring_provider,

  1.0 * SUM(CASE WHEN awc.appointment_status IS NOT NULL THEN 1 ELSE 0 END)
      / NULLIF(COUNT(*), 0) AS pct_with_non_null_status,

  1.0 * COUNT(DISTINCT awc.id)
      FILTER (
        WHERE awc.appt_prior_auth_id IS NOT NULL
          AND awc.case_pa_id IS NOT NULL
          AND awc.case_pa_effective_date <= CURRENT_DATE
          AND awc.case_pa_expiration_date >= CURRENT_DATE
      )
      / NULLIF(
          COUNT(DISTINCT awc.id)
            FILTER (
              WHERE awc.case_pa_id IS NOT NULL
                AND awc.case_pa_effective_date <= CURRENT_DATE
                AND awc.case_pa_expiration_date >= CURRENT_DATE
            ),
        0
      ) AS pct_with_prior_auth,

  COUNT(DISTINCT awc.id) FILTER (WHERE COALESCE(awc.no_prior_auths,0) > 0)
    AS total_appts_where_patients_have_prior_auths,

  1.0 * SUM(CASE WHEN awc.rendering_provider_id IS NOT NULL THEN 1 ELSE 0 END)
      / NULLIF(COUNT(*), 0) AS pct_with_rendering_provider,

  SUM(CASE WHEN awc.facility_status = TRUE THEN 1 ELSE 0 END) AS total_appts_at_inactive_facility,

  1.0 * SUM(CASE WHEN awc.facility_status = TRUE THEN 1 ELSE 0 END)
      / NULLIF(COUNT(*), 0) AS pct_with_inactive_facility,

  COUNT(DISTINCT awc.id)
    FILTER (
      WHERE awc.rendering_provider_id IS NOT NULL
        AND awc.supervising_provider_id IS NOT NULL
        AND awc.rendering_provider_id = awc.supervising_provider_id
        AND awc.from_date_range::date > CURRENT_DATE
    ) AS total_future_appts_same_rendering_and_supervising_provider

FROM appts_with_cases awc;
