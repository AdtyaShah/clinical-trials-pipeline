select
    nct_id,
    intervention_index,
    count(*) as cnt
from {{ ref('fct_interventions') }}
group by nct_id, intervention_index
having count(*) > 1