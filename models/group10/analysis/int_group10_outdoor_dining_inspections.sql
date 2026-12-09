-- One row per Open Restaurants (outdoor dining) inspection inside the analysis window,
-- with its outcome grouped into a few buckets the dashboard can use.

select
    f.inspection_id,
    f.restaurant_key,
    d.full_date as inspection_date,
    date_trunc(d.full_date, month) as inspection_month,
    d.day_of_week,
    extract(dayofweek from d.full_date) as day_of_week_num,  -- 1 = Sunday
    d.is_weekend,
    l.borough,
    if(regexp_contains(l.zip_code, r'^1[01][0-9]{3}$'), l.zip_code, null) as zip_code,
    r.seating_choice,
    r.roadway_compliance_status,
    -- Outcome buckets:
    --   compliant / non_compliant = an inspection was done and graded
    --   enforcement = escalated (cease and desist, suspension, removal steps)
    --   skipped     = no grade (no seating, sidewalk-only, open street, private property)
    --   other       = administrative states (reset, under review, HIQA review)
    case
        when r.roadway_compliance_status = 'Compliant' then 'compliant'
        when r.roadway_compliance_status = 'Non-Compliant' then 'non_compliant'
        when r.roadway_compliance_status in (
            'Cease and Desist', 'Pre-Suspension', 'Suspended and Deactivated',
            'Pre-Removal', 'Marked For Removal', 'Removed and Deactivated'
        ) then 'enforcement'
        when r.roadway_compliance_status = 'Skipped Inspection' then 'skipped'
        else 'other'
    end as outcome_group,
    f.latitude,
    f.longitude
from {{ ref('fct_group10_restaurant_inspections') }} as f
join {{ ref('dim_group10_date') }} as d
    on f.inspection_date_key = d.date_key
left join {{ ref('dim_group10_location') }} as l
    on f.location_key = l.location_key
left join {{ ref('dim_group10_inspection_result') }} as r
    on f.inspection_result_key = r.inspection_result_key
where d.full_date between '{{ var("analysis_start_date") }}' and '{{ var("analysis_end_date") }}'
