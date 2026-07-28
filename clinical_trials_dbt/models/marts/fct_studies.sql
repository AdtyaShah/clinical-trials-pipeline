with base as (

    select * from {{ ref('int_studies_sponsor_resolved') }}

),

phase_derived as (

    select
        nct_id,
        array_agg(phase_name order by phase_index desc limit 1)[offset(0)] as primary_phase
    from {{ ref('stg_study_phases') }}
    group by nct_id

),

final as (

    select
        b.nct_id,
        b.brief_title,
        b.official_title,
        b.overall_status,
        b.start_date_raw,
        b.primary_completion_date_raw,
        b.completion_date_raw,
        b.study_first_submit_date,
        b.last_update_submit_date,
        b.lead_sponsor_name_raw,
        b.lead_sponsor_name_canonical,
        b.canonical_sponsor_type,
        b.study_type,
        COALESCE(p.primary_phase, 'NA') as primary_phase,
        b.allocation,
        b.intervention_model,
        b.primary_purpose,
        b.enrollment_count,
        b.enrollment_type,
        b.eligibility_sex,
        b.minimum_age,
        b.healthy_volunteers,
        b.has_results,
        b.source_condition

    from base b
    left join phase_derived p
        on b.nct_id = p.nct_id

)

select * from final