with studies as (
    select * from {{ ref('stg_studies') }}
),

mapping as (
    select * from {{ ref('sponsor_name_mapping') }}
),

matched as (

    select
        s.*,
        m.canonical_sponsor_name,
        m.canonical_sponsor_type,
        ROW_NUMBER() over (
            partition by s.nct_id
            order by LENGTH(m.raw_name_contains) desc
        ) as match_rank
    from studies s
    left join mapping m
        on LOWER(s.lead_sponsor_name) like '%' || m.raw_name_contains || '%'

),

resolved as (

    select *
    from matched
    where match_rank = 1 or match_rank is null

)

select
    * except(canonical_sponsor_name, canonical_sponsor_type, match_rank, lead_sponsor_name),
    lead_sponsor_name as lead_sponsor_name_raw,
    COALESCE(canonical_sponsor_name, lead_sponsor_name) as lead_sponsor_name_canonical,
    canonical_sponsor_type

from resolved