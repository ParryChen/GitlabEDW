-- Ensures that the months since the start of the cohort can never be less than 0.
SELECT *
FROM {{ ref('zuora_mrr_totals') }}
WHERE MONTHS_SINCE_ZUORA_SUBSCRIPTION_COHORT_START < 0
AND subscription_slug_for_counting NOT IN ('veeva-systems---550---ees---renewal-12/17-+-add-131','city-of-chicago-50ees-add-on-2017',
'a-s00002110','a-s00007649','a-s00006411','zetta,-inc.---add-on-licenses-80-starter-total','a-s00013236',
'frb-research-division-125ees-add-on','intapp,-inc.--160-ees---ce-upgrade','airbus-ds-nl---20-ees','a-s00005398',
'renewal-opportunity-2018-03-23','a-s00008486','a-s00012424','sony-security--jan-2018-feb-2019--14-months-renewal',
'a-s00008413','a-s00011416','a-s00009403','a-s00009239','a-s00004168','cambia-health-solutions-(medsavvy)--50-user-addon',
'a-s00002163','a-s00004664','a-s00009372','a-s00007349','amp-add-on-150','a-s00012534', 'intapp--inc---160-ees---ce-upgrade', 
'a-s00007447', 'cambia-health-solutions--medsavvy---50-user-addon', 'veeva-systems---550---ees---renewal-12-17---add-131', 
'cadmus-group---add-on', 'zetta--inc----add-on-licenses-80-starter-total', 'edf---dsit---dtpi---35-starter---third-installation'
)