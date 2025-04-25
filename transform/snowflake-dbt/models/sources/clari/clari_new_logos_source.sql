select * from {{ source('clari', 'new_logos') }}
limit 100