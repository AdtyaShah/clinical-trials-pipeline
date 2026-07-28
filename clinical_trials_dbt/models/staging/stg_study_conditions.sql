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

studies_with_conditions as (

    select
        JSON_VALUE(study_json, '$.protocolSection.identificationModule.nctId') as nct_id,
        JSON_QUERY_ARRAY(study_json, '$.protocolSection.conditionsModule.conditions') as conditions_array

    from parsed

),

unnested as (

    select
        nct_id,
        condition_json,
        offset as condition_index
    from studies_with_conditions,
    unnest(conditions_array) as condition_json with offset

)

select
    nct_id,
    condition_index,
    JSON_VALUE(condition_json) as condition_name

from unnested
where nct_id is not null