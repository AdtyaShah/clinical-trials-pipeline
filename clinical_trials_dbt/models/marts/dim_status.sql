select distinct
    overall_status as status_name
from {{ ref('stg_studies') }}
where overall_status is not null