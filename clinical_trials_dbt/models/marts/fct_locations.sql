select
    nct_id,
    location_index,
    facility_name,
    city,
    country,
    latitude,
    longitude
from {{ ref('stg_study_locations') }}