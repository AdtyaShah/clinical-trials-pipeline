select
    nct_id,
    intervention_index,
    intervention_type,
    intervention_name,
    intervention_description
from {{ ref('stg_study_interventions') }}
