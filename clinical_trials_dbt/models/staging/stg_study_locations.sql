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

studies_with_locations as (

    select
        JSON_VALUE(study_json, '$.protocolSection.identificationModule.nctId') as nct_id,
        JSON_QUERY_ARRAY(study_json, '$.protocolSection.contactsLocationsModule.locations') as locations_array

    from parsed

),

unnested as (

    select
        nct_id,
        location_json,
        offset as location_index
    from studies_with_locations,
    unnest(locations_array) as location_json with offset

)

select
    nct_id,
    location_index,
    JSON_VALUE(location_json, '$.facility') as facility_name,
    JSON_VALUE(location_json, '$.city') as city,
    JSON_VALUE(location_json, '$.country') as country,
    SAFE_CAST(JSON_VALUE(location_json, '$.geoPoint.lat') as FLOAT64) as latitude,
    SAFE_CAST(JSON_VALUE(location_json, '$.geoPoint.lon') as FLOAT64) as longitude

from unnested
where nct_id is not null