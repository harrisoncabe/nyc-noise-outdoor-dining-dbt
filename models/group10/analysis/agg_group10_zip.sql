-- Cross-mart: one row per ZIP code over the whole analysis window.
-- Puts outdoor dining density (restaurants inspected) next to venue noise complaints.
-- Feeds: ZIP map, restaurants-vs-complaints scatter, top-ZIPs table.

with noise as (
    select
        zip_code,
        count(*) as venue_noise_complaints,
        countif(is_weekend) as weekend_noise_complaints
    from {{ ref('int_group10_venue_noise_complaints') }}
    where zip_code is not null
    group by 1
),

inspections as (
    select
        zip_code,
        count(*) as inspections,
        count(distinct restaurant_key) as outdoor_dining_restaurants,
        countif(outcome_group = 'compliant') as compliant_inspections,
        countif(outcome_group = 'non_compliant') as non_compliant_inspections,
        countif(outcome_group = 'enforcement') as enforcement_actions
    from {{ ref('int_group10_outdoor_dining_inspections') }}
    where zip_code is not null
    group by 1
),

-- A ZIP's borough: the borough most rows from either source give it.
zip_borough as (
    select
        zip_code,
        approx_top_count(borough, 1)[offset(0)].value as borough
    from (
        select zip_code, borough from {{ ref('int_group10_venue_noise_complaints') }}
        union all
        select zip_code, borough from {{ ref('int_group10_outdoor_dining_inspections') }}
    )
    where zip_code is not null and borough is not null
    group by 1
)

select
    coalesce(n.zip_code, i.zip_code) as zip_code,
    zb.borough,
    coalesce(n.venue_noise_complaints, 0) as venue_noise_complaints,
    coalesce(n.weekend_noise_complaints, 0) as weekend_noise_complaints,
    coalesce(i.inspections, 0) as inspections,
    coalesce(i.outdoor_dining_restaurants, 0) as outdoor_dining_restaurants,
    coalesce(i.compliant_inspections, 0) as compliant_inspections,
    coalesce(i.non_compliant_inspections, 0) as non_compliant_inspections,
    coalesce(i.enforcement_actions, 0) as enforcement_actions,
    safe_divide(i.compliant_inspections,
                i.compliant_inspections + i.non_compliant_inspections) as compliance_rate,
    safe_divide(n.venue_noise_complaints, i.outdoor_dining_restaurants) as complaints_per_restaurant,
    i.zip_code is not null as has_outdoor_dining
from noise as n
full outer join inspections as i
    on n.zip_code = i.zip_code
left join zip_borough as zb
    on zb.zip_code = coalesce(n.zip_code, i.zip_code)
