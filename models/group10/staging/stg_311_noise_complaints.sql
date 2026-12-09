select distinct
    unique_key as request_id,
    created_date as created_at,
    date(created_date) as complaint_date,
    nullif(trim(complaint_type), '') as complaint_type,
    nullif(trim(descriptor), '') as descriptor,
    -- Which commercial-noise subtypes can be tied to a restaurant/venue.
    -- Analysis models filter to 'venue'; vehicle noise is kept for comparison only.
    case lower(trim(descriptor))
        when 'loud music/party' then 'venue'
        when 'banging/pounding' then 'venue'
        when 'loud talking' then 'venue'
        when 'loud television' then 'venue'
        when 'car/truck music' then 'vehicle'
        when 'car/truck horn' then 'vehicle'
        else 'other'  -- e.g. Rooftop Activity, Partial Access (none in Jul 2020-Apr 2024)
    end as noise_source,
    nullif(upper(trim(status)), '') as status,
    nullif(trim(resolution_description), '') as resolution_description,
    nullif(trim(incident_zip), '') as zip_code,
    nullif(upper(trim(borough)), '') as borough,
    nullif(trim(community_board), '') as community_board,
    latitude,
    longitude
from {{ source('group10_raw', 'source_nyc_311_noise_complaints') }}
where lower(trim(complaint_type)) = 'noise - commercial'

