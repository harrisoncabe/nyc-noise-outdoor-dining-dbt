-- Cross-mart: borough x day of week over the whole analysis window.
-- Shows whether venue noise and outdoor dining inspections peak on the same days.
-- day_of_week_num (1 = Sunday ... 7 = Saturday) is there so charts sort in calendar order.

with days as (
    select day_of_week_num, day_of_week
    from unnest([
        struct(1 as day_of_week_num, 'Sunday' as day_of_week),
        (2, 'Monday'), (3, 'Tuesday'), (4, 'Wednesday'),
        (5, 'Thursday'), (6, 'Friday'), (7, 'Saturday')
    ])
),

boroughs as (
    select borough
    from unnest(['MANHATTAN', 'BROOKLYN', 'QUEENS', 'BRONX', 'STATEN ISLAND']) as borough
),

noise as (
    select borough, day_of_week_num, count(*) as venue_noise_complaints
    from {{ ref('int_group10_venue_noise_complaints') }}
    group by 1, 2
),

inspections as (
    select
        borough,
        day_of_week_num,
        count(*) as inspections,
        countif(outcome_group = 'non_compliant') as non_compliant_inspections
    from {{ ref('int_group10_outdoor_dining_inspections') }}
    group by 1, 2
)

select
    b.borough,
    d.day_of_week_num,
    d.day_of_week,
    d.day_of_week_num in (1, 7) as is_weekend,
    coalesce(n.venue_noise_complaints, 0) as venue_noise_complaints,
    coalesce(i.inspections, 0) as inspections,
    coalesce(i.non_compliant_inspections, 0) as non_compliant_inspections
from boroughs as b
cross join days as d
left join noise as n
    on n.borough = b.borough and n.day_of_week_num = d.day_of_week_num
left join inspections as i
    on i.borough = b.borough and i.day_of_week_num = d.day_of_week_num
