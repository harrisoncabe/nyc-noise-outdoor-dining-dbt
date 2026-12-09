-- Cross-mart: borough x month, venue noise complaints next to outdoor dining inspections.
-- Every borough/month in the window gets a row, even with zero activity, so trend lines don't skip.
-- Feeds: monthly trend (complaints vs inspections), borough comparison, noise-type mix,
--        compliance vs complaints.

with months as (
    select month
    from unnest(generate_date_array(
        date_trunc(date '{{ var("analysis_start_date") }}', month),
        date '{{ var("analysis_end_date") }}',
        interval 1 month
    )) as month
),

boroughs as (
    select borough
    from unnest(['MANHATTAN', 'BROOKLYN', 'QUEENS', 'BRONX', 'STATEN ISLAND']) as borough
),

noise as (
    select
        borough,
        complaint_month as month,
        count(*) as venue_noise_complaints,
        countif(noise_type = 'Loud Music/Party') as loud_music_party_complaints,
        countif(noise_type = 'Loud Talking') as loud_talking_complaints,
        countif(noise_type = 'Banging/Pounding') as banging_pounding_complaints,
        countif(noise_type = 'Loud Television') as loud_television_complaints
    from {{ ref('int_group10_venue_noise_complaints') }}
    group by 1, 2
),

inspections as (
    select
        borough,
        inspection_month as month,
        count(*) as inspections,
        count(distinct restaurant_key) as restaurants_inspected,
        countif(outcome_group = 'compliant') as compliant_inspections,
        countif(outcome_group = 'non_compliant') as non_compliant_inspections,
        countif(outcome_group = 'enforcement') as enforcement_actions
    from {{ ref('int_group10_outdoor_dining_inspections') }}
    group by 1, 2
)

select
    b.borough,
    m.month,
    coalesce(n.venue_noise_complaints, 0) as venue_noise_complaints,
    coalesce(n.loud_music_party_complaints, 0) as loud_music_party_complaints,
    coalesce(n.loud_talking_complaints, 0) as loud_talking_complaints,
    coalesce(n.banging_pounding_complaints, 0) as banging_pounding_complaints,
    coalesce(n.loud_television_complaints, 0) as loud_television_complaints,
    coalesce(i.inspections, 0) as inspections,
    coalesce(i.restaurants_inspected, 0) as restaurants_inspected,
    coalesce(i.compliant_inspections, 0) as compliant_inspections,
    coalesce(i.non_compliant_inspections, 0) as non_compliant_inspections,
    coalesce(i.enforcement_actions, 0) as enforcement_actions,
    -- share of graded inspections that passed; null when nothing was graded
    safe_divide(i.compliant_inspections,
                i.compliant_inspections + i.non_compliant_inspections) as compliance_rate,
    -- complaints per restaurant inspected that month (null when no inspections)
    safe_divide(n.venue_noise_complaints, i.restaurants_inspected) as complaints_per_restaurant
from months as m
cross join boroughs as b
left join noise as n
    on n.borough = b.borough and n.month = m.month
left join inspections as i
    on i.borough = b.borough and i.month = m.month
