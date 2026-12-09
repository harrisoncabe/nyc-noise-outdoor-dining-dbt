-- One row per 311 commercial noise complaint that can be tied to a venue
-- (Loud Music/Party, Banging/Pounding, Loud Talking, Loud Television),
-- inside the analysis window. Vehicle noise is excluded here.
-- Built from the noise fact + its dimensions so the dashboard reads the star schema.

select
    f.request_id,
    d.full_date as complaint_date,
    date_trunc(d.full_date, month) as complaint_month,
    d.day_of_week,
    extract(dayofweek from d.full_date) as day_of_week_num,  -- 1 = Sunday
    d.is_weekend,
    l.borough,
    -- keep only real NYC ZIPs (10000-11999); a handful of rows have junk values
    if(regexp_contains(l.zip_code, r'^1[01][0-9]{3}$'), l.zip_code, null) as zip_code,
    n.problem_detail as noise_type,
    f.latitude,
    f.longitude
from {{ ref('fct_group10_311_noise_complaints') }} as f
join {{ ref('dim_group10_date') }} as d
    on f.complaint_date_key = d.date_key
join {{ ref('dim_group10_noise_type') }} as n
    on f.noise_type_key = n.noise_type_key
left join {{ ref('dim_group10_location') }} as l
    on f.location_key = l.location_key
where n.noise_source = 'venue'
    and d.full_date between '{{ var("analysis_start_date") }}' and '{{ var("analysis_end_date") }}'
