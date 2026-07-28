with unioned as (

    select raw_json, 'diabetes' as source_condition
    from {{ source('raw_clinical_trials', 'raw_studies_diabetes') }}

    union all

    select raw_json, 'oncology' as source_condition
    from {{ source('raw_clinical_trials', 'raw_studies_oncology') }}

    union all

    select raw_json, 'cardiovascular' as source_condition
    from {{ source('raw_clinical_trials', 'raw_studies_cardiovascular') }}

    union all

    select raw_json, 'alzheimer' as source_condition
    from {{ source('raw_clinical_trials', 'raw_studies_alzheimer') }}

    union all

    select raw_json, 'autoimmune' as source_condition
    from {{ source('raw_clinical_trials', 'raw_studies_autoimmune') }}

),

parsed as (

    select
        PARSE_JSON(JSON_VALUE(raw_json), wide_number_mode => 'round') as study_json,
        source_condition
    from unioned

),

flattened as (

    select
        JSON_VALUE(study_json, '$.protocolSection.identificationModule.nctId') as nct_id,
        JSON_VALUE(study_json, '$.protocolSection.identificationModule.briefTitle') as brief_title,
        JSON_VALUE(study_json, '$.protocolSection.identificationModule.officialTitle') as official_title,
        JSON_VALUE(study_json, '$.protocolSection.identificationModule.organization.fullName') as org_full_name,
        JSON_VALUE(study_json, '$.protocolSection.identificationModule.organization.class') as org_class,

        JSON_VALUE(study_json, '$.protocolSection.statusModule.overallStatus') as overall_status,
        JSON_VALUE(study_json, '$.protocolSection.statusModule.startDateStruct.date') as start_date_raw,
        JSON_VALUE(study_json, '$.protocolSection.statusModule.primaryCompletionDateStruct.date') as primary_completion_date_raw,
        JSON_VALUE(study_json, '$.protocolSection.statusModule.completionDateStruct.date') as completion_date_raw,
        JSON_VALUE(study_json, '$.protocolSection.statusModule.studyFirstSubmitDate') as study_first_submit_date,
        JSON_VALUE(study_json, '$.protocolSection.statusModule.lastUpdateSubmitDate') as last_update_submit_date,

        JSON_VALUE(study_json, '$.protocolSection.sponsorCollaboratorsModule.leadSponsor.name') as lead_sponsor_name,
        JSON_VALUE(study_json, '$.protocolSection.sponsorCollaboratorsModule.leadSponsor.class') as lead_sponsor_class,

        JSON_VALUE(study_json, '$.protocolSection.designModule.studyType') as study_type,
        JSON_QUERY(study_json, '$.protocolSection.designModule.phases') as phases_raw,
        JSON_VALUE(study_json, '$.protocolSection.designModule.designInfo.allocation') as allocation,
        JSON_VALUE(study_json, '$.protocolSection.designModule.designInfo.interventionModel') as intervention_model,
        JSON_VALUE(study_json, '$.protocolSection.designModule.designInfo.primaryPurpose') as primary_purpose,
        SAFE_CAST(JSON_VALUE(study_json, '$.protocolSection.designModule.enrollmentInfo.count') as INT64) as enrollment_count,
        JSON_VALUE(study_json, '$.protocolSection.designModule.enrollmentInfo.type') as enrollment_type,

        JSON_QUERY(study_json, '$.protocolSection.conditionsModule.conditions') as conditions_raw,

        JSON_VALUE(study_json, '$.protocolSection.eligibilityModule.sex') as eligibility_sex,
        JSON_VALUE(study_json, '$.protocolSection.eligibilityModule.minimumAge') as minimum_age,
        SAFE_CAST(JSON_VALUE(study_json, '$.protocolSection.eligibilityModule.healthyVolunteers') as BOOL) as healthy_volunteers,

        SAFE_CAST(JSON_VALUE(study_json, '$.hasResults') as BOOL) as has_results,

        source_condition

    from parsed

)

select * from flattened