select * from {{ source('clari', 'new_logo') }}
limit 100