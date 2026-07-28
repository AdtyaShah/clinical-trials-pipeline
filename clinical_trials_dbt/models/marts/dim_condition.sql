select distinct
    condition_name
from {{ ref('stg_study_conditions') }}
where condition_name is not null