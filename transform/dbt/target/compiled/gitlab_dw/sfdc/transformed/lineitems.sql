with quotelineitems as (
    SELECT *
           FROM "eburke_scratch"."quotelineitems" 
),

opplineitems as (
  SELECT *
              FROM  "eburke_scratch"."opplineitems" 
),

nolineitems as (
  SELECT *  FROM "eburke_scratch"."nolineitems"
)

SELECT * FROM quotelineitems
UNION ALL
SELECT * FROM opplineitems
UNION ALL
SELECT * FROM nolineitems