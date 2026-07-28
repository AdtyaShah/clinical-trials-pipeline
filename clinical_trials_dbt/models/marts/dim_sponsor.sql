select distinct
    lead_sponsor_name_canonical as sponsor_name,
    canonical_sponsor_type as sponsor_type
from {{ ref('int_studies_sponsor_resolved') }}
where lead_sponsor_name_canonical is not null