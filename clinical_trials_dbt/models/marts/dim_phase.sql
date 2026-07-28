select distinct
    phase_name
from {{ ref('stg_study_phases') }}

union distinct

select 'NA' as phase_name