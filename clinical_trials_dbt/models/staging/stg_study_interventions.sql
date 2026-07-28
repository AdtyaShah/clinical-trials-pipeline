with unioned as (

    select raw_json
    from {{ source('raw_clinical_trials', 'raw_studies_diabetes') }}

    union all

    select raw_json
    from {{ source('raw_clinical_trials', 'raw_studies_oncology') }}

    union all

    select raw_json
    from {{ source('raw_clinical_trials', 'raw_studies_cardiovascular') }}

    union all

    select raw_json
    from {{ source('raw_clinical_trials', 'raw_studies_alzheimer') }}

    union all

    select raw_json
    from {{ source('raw_clinical_trials', 'raw_studies_autoimmune') }}

),

parsed_with_id as (

    select
        raw_json,
        PARSE_JSON(JSON_VALUE(raw_json), wide_number_mode => 'round') as study_json,
        JSON_VALUE(PARSE_JSON(JSON_VALUE(raw_json), wide_number_mode => 'round'), '$.protocolSection.identificationModule.nctId') as nct_id_for_dedup
    from unioned

),

deduped as (

    select
        study_json,
        ROW_NUMBER() over (partition by nct_id_for_dedup order by nct_id_for_dedup) as row_num
    from parsed_with_id

),

parsed as (

    select study_json
    from deduped
    where row_num = 1

),

studies_with_interventions as (

    select
        JSON_VALUE(study_json, '$.protocolSection.identificationModule.nctId') as nct_id,
        JSON_QUERY_ARRAY(study_json, '$.protocolSection.armsInterventionsModule.interventions') as interventions_array

    from parsed

),

unnested as (

    select
        nct_id,
        intervention_json,
        offset as intervention_index
    from studies_with_interventions,
    unnest(interventions_array) as intervention_json with offset

)

select
    nct_id,
    intervention_index,
    JSON_VALUE(intervention_json, '$.type') as intervention_type,
    JSON_VALUE(intervention_json, '$.name') as intervention_name,
    JSON_VALUE(intervention_json, '$.description') as intervention_description,
    JSON_QUERY(intervention_json, '$.armGroupLabels') as arm_group_labels_raw,
    JSON_QUERY(intervention_json, '$.otherNames') as other_names_raw

from unnested
where nct_id is not null