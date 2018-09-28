create  table
    "eburke_scratch"."retention_sfdc_parent_account_churn_history__dbt_tmp"
  as (
    

WITH zuora_subs AS (
    SELECT *
    FROM "eburke_scratch"."zuora_subscription"
    WHERE subscription_status <> ALL (ARRAY ['Draft' :: TEXT, 'Expired' :: TEXT])
),

    zuora_accts AS (
      SELECT *
      FROM "eburke_scratch"."zuora_account"
  ),

    zuora_rateplan AS (
      SELECT *
      FROM "eburke_scratch"."zuora_rate_plan"
  ),

    zuora_rateplancharge AS (
      SELECT *
      FROM "eburke_scratch"."zuora_rate_plan_charge"
  ),

    sfdc_acct AS (
      SELECT *
      FROM "eburke_scratch"."sfdc_account"
  ),

    

        

    


    current_subs_0 AS (
      SELECT
        pa_1.account_id,
        min(s_1.term_start_date)     AS curr_start_date,
        max(s_1.term_end_date)       AS curr_end_date,
        sum(c_1.mrr)                 AS current_mrr,
        sum(c_1.mrr * 12 :: NUMERIC) AS current_arr,
        sum(c_1.tcv)                 AS amount
      FROM zuora_subs s_1
        JOIN zuora_accts a_1            ON s_1.account_id = a_1.account_id :: TEXT
        JOIN zuora_rateplan r_1         ON r_1.subscription_id :: TEXT = s_1.subscription_id
        JOIN zuora_rateplancharge c_1   ON c_1.rate_plan_id :: TEXT = r_1.rate_plan_id :: TEXT
        JOIN sfdc_acct sa_1             ON a_1.crm_id = sa_1.account_id :: TEXT
        JOIN sfdc_acct pa_1             ON sa_1.ultimate_parent_account_id = pa_1.account_id :: TEXT
      WHERE c_1.effective_start_date <= '2018-09-11'::DATE
            AND (c_1.effective_end_date > '2018-09-11'::DATE OR c_1.effective_end_date IS NULL)
      GROUP BY pa_1.account_id
    ),

   acct_churn_0 AS (
    SELECT
        pa.account_id,
        pa.account_name,
        min(c.effective_start_date)             AS year_ago_start_date,
        max(c.effective_end_date)               AS year_ago_end_date,
        sum(c.mrr)                              AS year_ago_mrr,
        sum((c.mrr * (12) :: NUMERIC))          AS year_ago_arr,
        o.curr_start_date                       AS curr_start_date,
        o.curr_end_date                         AS curr_end_date,
        COALESCE(o.current_mrr, (0) :: NUMERIC) AS current_mrr,
        COALESCE(o.current_arr, (0) :: NUMERIC) AS current_arr
      FROM zuora_subs s
        JOIN zuora_accts a ON s.account_id = a.account_id :: TEXT
        JOIN zuora_rateplan r ON r.subscription_id :: TEXT = s.subscription_id
        JOIN zuora_rateplancharge c ON c.rate_plan_id :: TEXT = r.rate_plan_id :: TEXT
        JOIN sfdc_acct sa ON a.crm_id = sa.account_id :: TEXT
        JOIN sfdc_acct pa ON sa.ultimate_parent_account_id = pa.account_id :: TEXT
        LEFT JOIN current_subs_0 o ON o.account_id :: TEXT = pa.account_id :: TEXT
      WHERE c.effective_start_date <= '2018-09-11'::DATE - '1 year'::INTERVAL AND
            (c.effective_end_date > '2018-09-11'::DATE - '1 year'::INTERVAL
                OR c.effective_end_date IS NULL)
      GROUP BY
        pa.account_id,
        pa.account_name,
        o.current_mrr,
        o.current_arr,
        COALESCE(o.amount, (0) :: NUMERIC),
        o.curr_start_date,
        o.curr_end_date
),


    trueups_0 AS (
        SELECT
        pa.account_id,
        sum(
            CASE
            WHEN c.effective_start_date >= z.year_ago_start_date AND c.effective_start_date < z.year_ago_end_date
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS year_ago_trueup,
        sum(
            CASE
            WHEN c.effective_start_date >= z.curr_start_date AND c.effective_start_date < z.curr_end_date
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS current_trueup,
        sum(
            CASE
            WHEN c.effective_start_date >= (z.year_ago_start_date - '75 days' :: INTERVAL) AND
                 c.effective_start_date < (z.year_ago_end_date - '75 days' :: INTERVAL)
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS year_ago_trueup_new,
        sum(
            CASE
            WHEN c.effective_start_date >= (z.curr_start_date - '75 days' :: INTERVAL) AND c.effective_start_date < (z.curr_end_date - '75 days' :: INTERVAL)
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS current_trueup_new
      FROM zuora_subs s
        JOIN zuora_accts a ON s.account_id = a.account_id :: TEXT
        JOIN zuora_rateplan r ON r.subscription_id :: TEXT = s.subscription_id
        JOIN zuora_rateplancharge c ON c.rate_plan_id :: TEXT = r.rate_plan_id :: TEXT
        JOIN sfdc_acct sa ON a.crm_id = sa.account_id :: TEXT
        JOIN sfdc_acct pa ON sa.ultimate_parent_account_id = pa.account_id :: TEXT
        JOIN acct_churn_0 z ON z.account_id :: TEXT = pa.account_id :: TEXT
      WHERE r.rate_plan_name :: TEXT = 'Trueup' :: TEXT
      GROUP BY pa.account_id

    )



        

            ,

        

        

    


    current_subs_1 AS (
      SELECT
        pa_1.account_id,
        min(s_1.term_start_date)     AS curr_start_date,
        max(s_1.term_end_date)       AS curr_end_date,
        sum(c_1.mrr)                 AS current_mrr,
        sum(c_1.mrr * 12 :: NUMERIC) AS current_arr,
        sum(c_1.tcv)                 AS amount
      FROM zuora_subs s_1
        JOIN zuora_accts a_1            ON s_1.account_id = a_1.account_id :: TEXT
        JOIN zuora_rateplan r_1         ON r_1.subscription_id :: TEXT = s_1.subscription_id
        JOIN zuora_rateplancharge c_1   ON c_1.rate_plan_id :: TEXT = r_1.rate_plan_id :: TEXT
        JOIN sfdc_acct sa_1             ON a_1.crm_id = sa_1.account_id :: TEXT
        JOIN sfdc_acct pa_1             ON sa_1.ultimate_parent_account_id = pa_1.account_id :: TEXT
      WHERE c_1.effective_start_date <= '2018-08-31 00:00:00+00:00'::DATE
            AND (c_1.effective_end_date > '2018-08-31 00:00:00+00:00'::DATE OR c_1.effective_end_date IS NULL)
      GROUP BY pa_1.account_id
    ),

   acct_churn_1 AS (
    SELECT
        pa.account_id,
        pa.account_name,
        min(c.effective_start_date)             AS year_ago_start_date,
        max(c.effective_end_date)               AS year_ago_end_date,
        sum(c.mrr)                              AS year_ago_mrr,
        sum((c.mrr * (12) :: NUMERIC))          AS year_ago_arr,
        o.curr_start_date                       AS curr_start_date,
        o.curr_end_date                         AS curr_end_date,
        COALESCE(o.current_mrr, (0) :: NUMERIC) AS current_mrr,
        COALESCE(o.current_arr, (0) :: NUMERIC) AS current_arr
      FROM zuora_subs s
        JOIN zuora_accts a ON s.account_id = a.account_id :: TEXT
        JOIN zuora_rateplan r ON r.subscription_id :: TEXT = s.subscription_id
        JOIN zuora_rateplancharge c ON c.rate_plan_id :: TEXT = r.rate_plan_id :: TEXT
        JOIN sfdc_acct sa ON a.crm_id = sa.account_id :: TEXT
        JOIN sfdc_acct pa ON sa.ultimate_parent_account_id = pa.account_id :: TEXT
        LEFT JOIN current_subs_1 o ON o.account_id :: TEXT = pa.account_id :: TEXT
      WHERE c.effective_start_date <= '2018-08-31 00:00:00+00:00'::DATE - '1 year'::INTERVAL AND
            (c.effective_end_date > '2018-08-31 00:00:00+00:00'::DATE - '1 year'::INTERVAL
                OR c.effective_end_date IS NULL)
      GROUP BY
        pa.account_id,
        pa.account_name,
        o.current_mrr,
        o.current_arr,
        COALESCE(o.amount, (0) :: NUMERIC),
        o.curr_start_date,
        o.curr_end_date
),


    trueups_1 AS (
        SELECT
        pa.account_id,
        sum(
            CASE
            WHEN c.effective_start_date >= z.year_ago_start_date AND c.effective_start_date < z.year_ago_end_date
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS year_ago_trueup,
        sum(
            CASE
            WHEN c.effective_start_date >= z.curr_start_date AND c.effective_start_date < z.curr_end_date
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS current_trueup,
        sum(
            CASE
            WHEN c.effective_start_date >= (z.year_ago_start_date - '75 days' :: INTERVAL) AND
                 c.effective_start_date < (z.year_ago_end_date - '75 days' :: INTERVAL)
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS year_ago_trueup_new,
        sum(
            CASE
            WHEN c.effective_start_date >= (z.curr_start_date - '75 days' :: INTERVAL) AND c.effective_start_date < (z.curr_end_date - '75 days' :: INTERVAL)
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS current_trueup_new
      FROM zuora_subs s
        JOIN zuora_accts a ON s.account_id = a.account_id :: TEXT
        JOIN zuora_rateplan r ON r.subscription_id :: TEXT = s.subscription_id
        JOIN zuora_rateplancharge c ON c.rate_plan_id :: TEXT = r.rate_plan_id :: TEXT
        JOIN sfdc_acct sa ON a.crm_id = sa.account_id :: TEXT
        JOIN sfdc_acct pa ON sa.ultimate_parent_account_id = pa.account_id :: TEXT
        JOIN acct_churn_1 z ON z.account_id :: TEXT = pa.account_id :: TEXT
      WHERE r.rate_plan_name :: TEXT = 'Trueup' :: TEXT
      GROUP BY pa.account_id

    )



        

            ,

        

        

    


    current_subs_2 AS (
      SELECT
        pa_1.account_id,
        min(s_1.term_start_date)     AS curr_start_date,
        max(s_1.term_end_date)       AS curr_end_date,
        sum(c_1.mrr)                 AS current_mrr,
        sum(c_1.mrr * 12 :: NUMERIC) AS current_arr,
        sum(c_1.tcv)                 AS amount
      FROM zuora_subs s_1
        JOIN zuora_accts a_1            ON s_1.account_id = a_1.account_id :: TEXT
        JOIN zuora_rateplan r_1         ON r_1.subscription_id :: TEXT = s_1.subscription_id
        JOIN zuora_rateplancharge c_1   ON c_1.rate_plan_id :: TEXT = r_1.rate_plan_id :: TEXT
        JOIN sfdc_acct sa_1             ON a_1.crm_id = sa_1.account_id :: TEXT
        JOIN sfdc_acct pa_1             ON sa_1.ultimate_parent_account_id = pa_1.account_id :: TEXT
      WHERE c_1.effective_start_date <= '2018-07-31 00:00:00+00:00'::DATE
            AND (c_1.effective_end_date > '2018-07-31 00:00:00+00:00'::DATE OR c_1.effective_end_date IS NULL)
      GROUP BY pa_1.account_id
    ),

   acct_churn_2 AS (
    SELECT
        pa.account_id,
        pa.account_name,
        min(c.effective_start_date)             AS year_ago_start_date,
        max(c.effective_end_date)               AS year_ago_end_date,
        sum(c.mrr)                              AS year_ago_mrr,
        sum((c.mrr * (12) :: NUMERIC))          AS year_ago_arr,
        o.curr_start_date                       AS curr_start_date,
        o.curr_end_date                         AS curr_end_date,
        COALESCE(o.current_mrr, (0) :: NUMERIC) AS current_mrr,
        COALESCE(o.current_arr, (0) :: NUMERIC) AS current_arr
      FROM zuora_subs s
        JOIN zuora_accts a ON s.account_id = a.account_id :: TEXT
        JOIN zuora_rateplan r ON r.subscription_id :: TEXT = s.subscription_id
        JOIN zuora_rateplancharge c ON c.rate_plan_id :: TEXT = r.rate_plan_id :: TEXT
        JOIN sfdc_acct sa ON a.crm_id = sa.account_id :: TEXT
        JOIN sfdc_acct pa ON sa.ultimate_parent_account_id = pa.account_id :: TEXT
        LEFT JOIN current_subs_2 o ON o.account_id :: TEXT = pa.account_id :: TEXT
      WHERE c.effective_start_date <= '2018-07-31 00:00:00+00:00'::DATE - '1 year'::INTERVAL AND
            (c.effective_end_date > '2018-07-31 00:00:00+00:00'::DATE - '1 year'::INTERVAL
                OR c.effective_end_date IS NULL)
      GROUP BY
        pa.account_id,
        pa.account_name,
        o.current_mrr,
        o.current_arr,
        COALESCE(o.amount, (0) :: NUMERIC),
        o.curr_start_date,
        o.curr_end_date
),


    trueups_2 AS (
        SELECT
        pa.account_id,
        sum(
            CASE
            WHEN c.effective_start_date >= z.year_ago_start_date AND c.effective_start_date < z.year_ago_end_date
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS year_ago_trueup,
        sum(
            CASE
            WHEN c.effective_start_date >= z.curr_start_date AND c.effective_start_date < z.curr_end_date
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS current_trueup,
        sum(
            CASE
            WHEN c.effective_start_date >= (z.year_ago_start_date - '75 days' :: INTERVAL) AND
                 c.effective_start_date < (z.year_ago_end_date - '75 days' :: INTERVAL)
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS year_ago_trueup_new,
        sum(
            CASE
            WHEN c.effective_start_date >= (z.curr_start_date - '75 days' :: INTERVAL) AND c.effective_start_date < (z.curr_end_date - '75 days' :: INTERVAL)
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS current_trueup_new
      FROM zuora_subs s
        JOIN zuora_accts a ON s.account_id = a.account_id :: TEXT
        JOIN zuora_rateplan r ON r.subscription_id :: TEXT = s.subscription_id
        JOIN zuora_rateplancharge c ON c.rate_plan_id :: TEXT = r.rate_plan_id :: TEXT
        JOIN sfdc_acct sa ON a.crm_id = sa.account_id :: TEXT
        JOIN sfdc_acct pa ON sa.ultimate_parent_account_id = pa.account_id :: TEXT
        JOIN acct_churn_2 z ON z.account_id :: TEXT = pa.account_id :: TEXT
      WHERE r.rate_plan_name :: TEXT = 'Trueup' :: TEXT
      GROUP BY pa.account_id

    )



        

            ,

        

        

    


    current_subs_3 AS (
      SELECT
        pa_1.account_id,
        min(s_1.term_start_date)     AS curr_start_date,
        max(s_1.term_end_date)       AS curr_end_date,
        sum(c_1.mrr)                 AS current_mrr,
        sum(c_1.mrr * 12 :: NUMERIC) AS current_arr,
        sum(c_1.tcv)                 AS amount
      FROM zuora_subs s_1
        JOIN zuora_accts a_1            ON s_1.account_id = a_1.account_id :: TEXT
        JOIN zuora_rateplan r_1         ON r_1.subscription_id :: TEXT = s_1.subscription_id
        JOIN zuora_rateplancharge c_1   ON c_1.rate_plan_id :: TEXT = r_1.rate_plan_id :: TEXT
        JOIN sfdc_acct sa_1             ON a_1.crm_id = sa_1.account_id :: TEXT
        JOIN sfdc_acct pa_1             ON sa_1.ultimate_parent_account_id = pa_1.account_id :: TEXT
      WHERE c_1.effective_start_date <= '2018-06-30 00:00:00+00:00'::DATE
            AND (c_1.effective_end_date > '2018-06-30 00:00:00+00:00'::DATE OR c_1.effective_end_date IS NULL)
      GROUP BY pa_1.account_id
    ),

   acct_churn_3 AS (
    SELECT
        pa.account_id,
        pa.account_name,
        min(c.effective_start_date)             AS year_ago_start_date,
        max(c.effective_end_date)               AS year_ago_end_date,
        sum(c.mrr)                              AS year_ago_mrr,
        sum((c.mrr * (12) :: NUMERIC))          AS year_ago_arr,
        o.curr_start_date                       AS curr_start_date,
        o.curr_end_date                         AS curr_end_date,
        COALESCE(o.current_mrr, (0) :: NUMERIC) AS current_mrr,
        COALESCE(o.current_arr, (0) :: NUMERIC) AS current_arr
      FROM zuora_subs s
        JOIN zuora_accts a ON s.account_id = a.account_id :: TEXT
        JOIN zuora_rateplan r ON r.subscription_id :: TEXT = s.subscription_id
        JOIN zuora_rateplancharge c ON c.rate_plan_id :: TEXT = r.rate_plan_id :: TEXT
        JOIN sfdc_acct sa ON a.crm_id = sa.account_id :: TEXT
        JOIN sfdc_acct pa ON sa.ultimate_parent_account_id = pa.account_id :: TEXT
        LEFT JOIN current_subs_3 o ON o.account_id :: TEXT = pa.account_id :: TEXT
      WHERE c.effective_start_date <= '2018-06-30 00:00:00+00:00'::DATE - '1 year'::INTERVAL AND
            (c.effective_end_date > '2018-06-30 00:00:00+00:00'::DATE - '1 year'::INTERVAL
                OR c.effective_end_date IS NULL)
      GROUP BY
        pa.account_id,
        pa.account_name,
        o.current_mrr,
        o.current_arr,
        COALESCE(o.amount, (0) :: NUMERIC),
        o.curr_start_date,
        o.curr_end_date
),


    trueups_3 AS (
        SELECT
        pa.account_id,
        sum(
            CASE
            WHEN c.effective_start_date >= z.year_ago_start_date AND c.effective_start_date < z.year_ago_end_date
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS year_ago_trueup,
        sum(
            CASE
            WHEN c.effective_start_date >= z.curr_start_date AND c.effective_start_date < z.curr_end_date
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS current_trueup,
        sum(
            CASE
            WHEN c.effective_start_date >= (z.year_ago_start_date - '75 days' :: INTERVAL) AND
                 c.effective_start_date < (z.year_ago_end_date - '75 days' :: INTERVAL)
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS year_ago_trueup_new,
        sum(
            CASE
            WHEN c.effective_start_date >= (z.curr_start_date - '75 days' :: INTERVAL) AND c.effective_start_date < (z.curr_end_date - '75 days' :: INTERVAL)
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS current_trueup_new
      FROM zuora_subs s
        JOIN zuora_accts a ON s.account_id = a.account_id :: TEXT
        JOIN zuora_rateplan r ON r.subscription_id :: TEXT = s.subscription_id
        JOIN zuora_rateplancharge c ON c.rate_plan_id :: TEXT = r.rate_plan_id :: TEXT
        JOIN sfdc_acct sa ON a.crm_id = sa.account_id :: TEXT
        JOIN sfdc_acct pa ON sa.ultimate_parent_account_id = pa.account_id :: TEXT
        JOIN acct_churn_3 z ON z.account_id :: TEXT = pa.account_id :: TEXT
      WHERE r.rate_plan_name :: TEXT = 'Trueup' :: TEXT
      GROUP BY pa.account_id

    )



        

            ,

        

        

    


    current_subs_4 AS (
      SELECT
        pa_1.account_id,
        min(s_1.term_start_date)     AS curr_start_date,
        max(s_1.term_end_date)       AS curr_end_date,
        sum(c_1.mrr)                 AS current_mrr,
        sum(c_1.mrr * 12 :: NUMERIC) AS current_arr,
        sum(c_1.tcv)                 AS amount
      FROM zuora_subs s_1
        JOIN zuora_accts a_1            ON s_1.account_id = a_1.account_id :: TEXT
        JOIN zuora_rateplan r_1         ON r_1.subscription_id :: TEXT = s_1.subscription_id
        JOIN zuora_rateplancharge c_1   ON c_1.rate_plan_id :: TEXT = r_1.rate_plan_id :: TEXT
        JOIN sfdc_acct sa_1             ON a_1.crm_id = sa_1.account_id :: TEXT
        JOIN sfdc_acct pa_1             ON sa_1.ultimate_parent_account_id = pa_1.account_id :: TEXT
      WHERE c_1.effective_start_date <= '2018-05-31 00:00:00+00:00'::DATE
            AND (c_1.effective_end_date > '2018-05-31 00:00:00+00:00'::DATE OR c_1.effective_end_date IS NULL)
      GROUP BY pa_1.account_id
    ),

   acct_churn_4 AS (
    SELECT
        pa.account_id,
        pa.account_name,
        min(c.effective_start_date)             AS year_ago_start_date,
        max(c.effective_end_date)               AS year_ago_end_date,
        sum(c.mrr)                              AS year_ago_mrr,
        sum((c.mrr * (12) :: NUMERIC))          AS year_ago_arr,
        o.curr_start_date                       AS curr_start_date,
        o.curr_end_date                         AS curr_end_date,
        COALESCE(o.current_mrr, (0) :: NUMERIC) AS current_mrr,
        COALESCE(o.current_arr, (0) :: NUMERIC) AS current_arr
      FROM zuora_subs s
        JOIN zuora_accts a ON s.account_id = a.account_id :: TEXT
        JOIN zuora_rateplan r ON r.subscription_id :: TEXT = s.subscription_id
        JOIN zuora_rateplancharge c ON c.rate_plan_id :: TEXT = r.rate_plan_id :: TEXT
        JOIN sfdc_acct sa ON a.crm_id = sa.account_id :: TEXT
        JOIN sfdc_acct pa ON sa.ultimate_parent_account_id = pa.account_id :: TEXT
        LEFT JOIN current_subs_4 o ON o.account_id :: TEXT = pa.account_id :: TEXT
      WHERE c.effective_start_date <= '2018-05-31 00:00:00+00:00'::DATE - '1 year'::INTERVAL AND
            (c.effective_end_date > '2018-05-31 00:00:00+00:00'::DATE - '1 year'::INTERVAL
                OR c.effective_end_date IS NULL)
      GROUP BY
        pa.account_id,
        pa.account_name,
        o.current_mrr,
        o.current_arr,
        COALESCE(o.amount, (0) :: NUMERIC),
        o.curr_start_date,
        o.curr_end_date
),


    trueups_4 AS (
        SELECT
        pa.account_id,
        sum(
            CASE
            WHEN c.effective_start_date >= z.year_ago_start_date AND c.effective_start_date < z.year_ago_end_date
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS year_ago_trueup,
        sum(
            CASE
            WHEN c.effective_start_date >= z.curr_start_date AND c.effective_start_date < z.curr_end_date
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS current_trueup,
        sum(
            CASE
            WHEN c.effective_start_date >= (z.year_ago_start_date - '75 days' :: INTERVAL) AND
                 c.effective_start_date < (z.year_ago_end_date - '75 days' :: INTERVAL)
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS year_ago_trueup_new,
        sum(
            CASE
            WHEN c.effective_start_date >= (z.curr_start_date - '75 days' :: INTERVAL) AND c.effective_start_date < (z.curr_end_date - '75 days' :: INTERVAL)
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS current_trueup_new
      FROM zuora_subs s
        JOIN zuora_accts a ON s.account_id = a.account_id :: TEXT
        JOIN zuora_rateplan r ON r.subscription_id :: TEXT = s.subscription_id
        JOIN zuora_rateplancharge c ON c.rate_plan_id :: TEXT = r.rate_plan_id :: TEXT
        JOIN sfdc_acct sa ON a.crm_id = sa.account_id :: TEXT
        JOIN sfdc_acct pa ON sa.ultimate_parent_account_id = pa.account_id :: TEXT
        JOIN acct_churn_4 z ON z.account_id :: TEXT = pa.account_id :: TEXT
      WHERE r.rate_plan_name :: TEXT = 'Trueup' :: TEXT
      GROUP BY pa.account_id

    )



        

            ,

        

        

    


    current_subs_5 AS (
      SELECT
        pa_1.account_id,
        min(s_1.term_start_date)     AS curr_start_date,
        max(s_1.term_end_date)       AS curr_end_date,
        sum(c_1.mrr)                 AS current_mrr,
        sum(c_1.mrr * 12 :: NUMERIC) AS current_arr,
        sum(c_1.tcv)                 AS amount
      FROM zuora_subs s_1
        JOIN zuora_accts a_1            ON s_1.account_id = a_1.account_id :: TEXT
        JOIN zuora_rateplan r_1         ON r_1.subscription_id :: TEXT = s_1.subscription_id
        JOIN zuora_rateplancharge c_1   ON c_1.rate_plan_id :: TEXT = r_1.rate_plan_id :: TEXT
        JOIN sfdc_acct sa_1             ON a_1.crm_id = sa_1.account_id :: TEXT
        JOIN sfdc_acct pa_1             ON sa_1.ultimate_parent_account_id = pa_1.account_id :: TEXT
      WHERE c_1.effective_start_date <= '2018-04-30 00:00:00+00:00'::DATE
            AND (c_1.effective_end_date > '2018-04-30 00:00:00+00:00'::DATE OR c_1.effective_end_date IS NULL)
      GROUP BY pa_1.account_id
    ),

   acct_churn_5 AS (
    SELECT
        pa.account_id,
        pa.account_name,
        min(c.effective_start_date)             AS year_ago_start_date,
        max(c.effective_end_date)               AS year_ago_end_date,
        sum(c.mrr)                              AS year_ago_mrr,
        sum((c.mrr * (12) :: NUMERIC))          AS year_ago_arr,
        o.curr_start_date                       AS curr_start_date,
        o.curr_end_date                         AS curr_end_date,
        COALESCE(o.current_mrr, (0) :: NUMERIC) AS current_mrr,
        COALESCE(o.current_arr, (0) :: NUMERIC) AS current_arr
      FROM zuora_subs s
        JOIN zuora_accts a ON s.account_id = a.account_id :: TEXT
        JOIN zuora_rateplan r ON r.subscription_id :: TEXT = s.subscription_id
        JOIN zuora_rateplancharge c ON c.rate_plan_id :: TEXT = r.rate_plan_id :: TEXT
        JOIN sfdc_acct sa ON a.crm_id = sa.account_id :: TEXT
        JOIN sfdc_acct pa ON sa.ultimate_parent_account_id = pa.account_id :: TEXT
        LEFT JOIN current_subs_5 o ON o.account_id :: TEXT = pa.account_id :: TEXT
      WHERE c.effective_start_date <= '2018-04-30 00:00:00+00:00'::DATE - '1 year'::INTERVAL AND
            (c.effective_end_date > '2018-04-30 00:00:00+00:00'::DATE - '1 year'::INTERVAL
                OR c.effective_end_date IS NULL)
      GROUP BY
        pa.account_id,
        pa.account_name,
        o.current_mrr,
        o.current_arr,
        COALESCE(o.amount, (0) :: NUMERIC),
        o.curr_start_date,
        o.curr_end_date
),


    trueups_5 AS (
        SELECT
        pa.account_id,
        sum(
            CASE
            WHEN c.effective_start_date >= z.year_ago_start_date AND c.effective_start_date < z.year_ago_end_date
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS year_ago_trueup,
        sum(
            CASE
            WHEN c.effective_start_date >= z.curr_start_date AND c.effective_start_date < z.curr_end_date
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS current_trueup,
        sum(
            CASE
            WHEN c.effective_start_date >= (z.year_ago_start_date - '75 days' :: INTERVAL) AND
                 c.effective_start_date < (z.year_ago_end_date - '75 days' :: INTERVAL)
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS year_ago_trueup_new,
        sum(
            CASE
            WHEN c.effective_start_date >= (z.curr_start_date - '75 days' :: INTERVAL) AND c.effective_start_date < (z.curr_end_date - '75 days' :: INTERVAL)
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS current_trueup_new
      FROM zuora_subs s
        JOIN zuora_accts a ON s.account_id = a.account_id :: TEXT
        JOIN zuora_rateplan r ON r.subscription_id :: TEXT = s.subscription_id
        JOIN zuora_rateplancharge c ON c.rate_plan_id :: TEXT = r.rate_plan_id :: TEXT
        JOIN sfdc_acct sa ON a.crm_id = sa.account_id :: TEXT
        JOIN sfdc_acct pa ON sa.ultimate_parent_account_id = pa.account_id :: TEXT
        JOIN acct_churn_5 z ON z.account_id :: TEXT = pa.account_id :: TEXT
      WHERE r.rate_plan_name :: TEXT = 'Trueup' :: TEXT
      GROUP BY pa.account_id

    )



        

            ,

        

        

    


    current_subs_6 AS (
      SELECT
        pa_1.account_id,
        min(s_1.term_start_date)     AS curr_start_date,
        max(s_1.term_end_date)       AS curr_end_date,
        sum(c_1.mrr)                 AS current_mrr,
        sum(c_1.mrr * 12 :: NUMERIC) AS current_arr,
        sum(c_1.tcv)                 AS amount
      FROM zuora_subs s_1
        JOIN zuora_accts a_1            ON s_1.account_id = a_1.account_id :: TEXT
        JOIN zuora_rateplan r_1         ON r_1.subscription_id :: TEXT = s_1.subscription_id
        JOIN zuora_rateplancharge c_1   ON c_1.rate_plan_id :: TEXT = r_1.rate_plan_id :: TEXT
        JOIN sfdc_acct sa_1             ON a_1.crm_id = sa_1.account_id :: TEXT
        JOIN sfdc_acct pa_1             ON sa_1.ultimate_parent_account_id = pa_1.account_id :: TEXT
      WHERE c_1.effective_start_date <= '2018-03-31 00:00:00+00:00'::DATE
            AND (c_1.effective_end_date > '2018-03-31 00:00:00+00:00'::DATE OR c_1.effective_end_date IS NULL)
      GROUP BY pa_1.account_id
    ),

   acct_churn_6 AS (
    SELECT
        pa.account_id,
        pa.account_name,
        min(c.effective_start_date)             AS year_ago_start_date,
        max(c.effective_end_date)               AS year_ago_end_date,
        sum(c.mrr)                              AS year_ago_mrr,
        sum((c.mrr * (12) :: NUMERIC))          AS year_ago_arr,
        o.curr_start_date                       AS curr_start_date,
        o.curr_end_date                         AS curr_end_date,
        COALESCE(o.current_mrr, (0) :: NUMERIC) AS current_mrr,
        COALESCE(o.current_arr, (0) :: NUMERIC) AS current_arr
      FROM zuora_subs s
        JOIN zuora_accts a ON s.account_id = a.account_id :: TEXT
        JOIN zuora_rateplan r ON r.subscription_id :: TEXT = s.subscription_id
        JOIN zuora_rateplancharge c ON c.rate_plan_id :: TEXT = r.rate_plan_id :: TEXT
        JOIN sfdc_acct sa ON a.crm_id = sa.account_id :: TEXT
        JOIN sfdc_acct pa ON sa.ultimate_parent_account_id = pa.account_id :: TEXT
        LEFT JOIN current_subs_6 o ON o.account_id :: TEXT = pa.account_id :: TEXT
      WHERE c.effective_start_date <= '2018-03-31 00:00:00+00:00'::DATE - '1 year'::INTERVAL AND
            (c.effective_end_date > '2018-03-31 00:00:00+00:00'::DATE - '1 year'::INTERVAL
                OR c.effective_end_date IS NULL)
      GROUP BY
        pa.account_id,
        pa.account_name,
        o.current_mrr,
        o.current_arr,
        COALESCE(o.amount, (0) :: NUMERIC),
        o.curr_start_date,
        o.curr_end_date
),


    trueups_6 AS (
        SELECT
        pa.account_id,
        sum(
            CASE
            WHEN c.effective_start_date >= z.year_ago_start_date AND c.effective_start_date < z.year_ago_end_date
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS year_ago_trueup,
        sum(
            CASE
            WHEN c.effective_start_date >= z.curr_start_date AND c.effective_start_date < z.curr_end_date
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS current_trueup,
        sum(
            CASE
            WHEN c.effective_start_date >= (z.year_ago_start_date - '75 days' :: INTERVAL) AND
                 c.effective_start_date < (z.year_ago_end_date - '75 days' :: INTERVAL)
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS year_ago_trueup_new,
        sum(
            CASE
            WHEN c.effective_start_date >= (z.curr_start_date - '75 days' :: INTERVAL) AND c.effective_start_date < (z.curr_end_date - '75 days' :: INTERVAL)
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS current_trueup_new
      FROM zuora_subs s
        JOIN zuora_accts a ON s.account_id = a.account_id :: TEXT
        JOIN zuora_rateplan r ON r.subscription_id :: TEXT = s.subscription_id
        JOIN zuora_rateplancharge c ON c.rate_plan_id :: TEXT = r.rate_plan_id :: TEXT
        JOIN sfdc_acct sa ON a.crm_id = sa.account_id :: TEXT
        JOIN sfdc_acct pa ON sa.ultimate_parent_account_id = pa.account_id :: TEXT
        JOIN acct_churn_6 z ON z.account_id :: TEXT = pa.account_id :: TEXT
      WHERE r.rate_plan_name :: TEXT = 'Trueup' :: TEXT
      GROUP BY pa.account_id

    )



        

            ,

        

        

    


    current_subs_7 AS (
      SELECT
        pa_1.account_id,
        min(s_1.term_start_date)     AS curr_start_date,
        max(s_1.term_end_date)       AS curr_end_date,
        sum(c_1.mrr)                 AS current_mrr,
        sum(c_1.mrr * 12 :: NUMERIC) AS current_arr,
        sum(c_1.tcv)                 AS amount
      FROM zuora_subs s_1
        JOIN zuora_accts a_1            ON s_1.account_id = a_1.account_id :: TEXT
        JOIN zuora_rateplan r_1         ON r_1.subscription_id :: TEXT = s_1.subscription_id
        JOIN zuora_rateplancharge c_1   ON c_1.rate_plan_id :: TEXT = r_1.rate_plan_id :: TEXT
        JOIN sfdc_acct sa_1             ON a_1.crm_id = sa_1.account_id :: TEXT
        JOIN sfdc_acct pa_1             ON sa_1.ultimate_parent_account_id = pa_1.account_id :: TEXT
      WHERE c_1.effective_start_date <= '2018-02-28 00:00:00+00:00'::DATE
            AND (c_1.effective_end_date > '2018-02-28 00:00:00+00:00'::DATE OR c_1.effective_end_date IS NULL)
      GROUP BY pa_1.account_id
    ),

   acct_churn_7 AS (
    SELECT
        pa.account_id,
        pa.account_name,
        min(c.effective_start_date)             AS year_ago_start_date,
        max(c.effective_end_date)               AS year_ago_end_date,
        sum(c.mrr)                              AS year_ago_mrr,
        sum((c.mrr * (12) :: NUMERIC))          AS year_ago_arr,
        o.curr_start_date                       AS curr_start_date,
        o.curr_end_date                         AS curr_end_date,
        COALESCE(o.current_mrr, (0) :: NUMERIC) AS current_mrr,
        COALESCE(o.current_arr, (0) :: NUMERIC) AS current_arr
      FROM zuora_subs s
        JOIN zuora_accts a ON s.account_id = a.account_id :: TEXT
        JOIN zuora_rateplan r ON r.subscription_id :: TEXT = s.subscription_id
        JOIN zuora_rateplancharge c ON c.rate_plan_id :: TEXT = r.rate_plan_id :: TEXT
        JOIN sfdc_acct sa ON a.crm_id = sa.account_id :: TEXT
        JOIN sfdc_acct pa ON sa.ultimate_parent_account_id = pa.account_id :: TEXT
        LEFT JOIN current_subs_7 o ON o.account_id :: TEXT = pa.account_id :: TEXT
      WHERE c.effective_start_date <= '2018-02-28 00:00:00+00:00'::DATE - '1 year'::INTERVAL AND
            (c.effective_end_date > '2018-02-28 00:00:00+00:00'::DATE - '1 year'::INTERVAL
                OR c.effective_end_date IS NULL)
      GROUP BY
        pa.account_id,
        pa.account_name,
        o.current_mrr,
        o.current_arr,
        COALESCE(o.amount, (0) :: NUMERIC),
        o.curr_start_date,
        o.curr_end_date
),


    trueups_7 AS (
        SELECT
        pa.account_id,
        sum(
            CASE
            WHEN c.effective_start_date >= z.year_ago_start_date AND c.effective_start_date < z.year_ago_end_date
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS year_ago_trueup,
        sum(
            CASE
            WHEN c.effective_start_date >= z.curr_start_date AND c.effective_start_date < z.curr_end_date
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS current_trueup,
        sum(
            CASE
            WHEN c.effective_start_date >= (z.year_ago_start_date - '75 days' :: INTERVAL) AND
                 c.effective_start_date < (z.year_ago_end_date - '75 days' :: INTERVAL)
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS year_ago_trueup_new,
        sum(
            CASE
            WHEN c.effective_start_date >= (z.curr_start_date - '75 days' :: INTERVAL) AND c.effective_start_date < (z.curr_end_date - '75 days' :: INTERVAL)
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS current_trueup_new
      FROM zuora_subs s
        JOIN zuora_accts a ON s.account_id = a.account_id :: TEXT
        JOIN zuora_rateplan r ON r.subscription_id :: TEXT = s.subscription_id
        JOIN zuora_rateplancharge c ON c.rate_plan_id :: TEXT = r.rate_plan_id :: TEXT
        JOIN sfdc_acct sa ON a.crm_id = sa.account_id :: TEXT
        JOIN sfdc_acct pa ON sa.ultimate_parent_account_id = pa.account_id :: TEXT
        JOIN acct_churn_7 z ON z.account_id :: TEXT = pa.account_id :: TEXT
      WHERE r.rate_plan_name :: TEXT = 'Trueup' :: TEXT
      GROUP BY pa.account_id

    )



        

            ,

        

        

    


    current_subs_8 AS (
      SELECT
        pa_1.account_id,
        min(s_1.term_start_date)     AS curr_start_date,
        max(s_1.term_end_date)       AS curr_end_date,
        sum(c_1.mrr)                 AS current_mrr,
        sum(c_1.mrr * 12 :: NUMERIC) AS current_arr,
        sum(c_1.tcv)                 AS amount
      FROM zuora_subs s_1
        JOIN zuora_accts a_1            ON s_1.account_id = a_1.account_id :: TEXT
        JOIN zuora_rateplan r_1         ON r_1.subscription_id :: TEXT = s_1.subscription_id
        JOIN zuora_rateplancharge c_1   ON c_1.rate_plan_id :: TEXT = r_1.rate_plan_id :: TEXT
        JOIN sfdc_acct sa_1             ON a_1.crm_id = sa_1.account_id :: TEXT
        JOIN sfdc_acct pa_1             ON sa_1.ultimate_parent_account_id = pa_1.account_id :: TEXT
      WHERE c_1.effective_start_date <= '2018-01-31 00:00:00+00:00'::DATE
            AND (c_1.effective_end_date > '2018-01-31 00:00:00+00:00'::DATE OR c_1.effective_end_date IS NULL)
      GROUP BY pa_1.account_id
    ),

   acct_churn_8 AS (
    SELECT
        pa.account_id,
        pa.account_name,
        min(c.effective_start_date)             AS year_ago_start_date,
        max(c.effective_end_date)               AS year_ago_end_date,
        sum(c.mrr)                              AS year_ago_mrr,
        sum((c.mrr * (12) :: NUMERIC))          AS year_ago_arr,
        o.curr_start_date                       AS curr_start_date,
        o.curr_end_date                         AS curr_end_date,
        COALESCE(o.current_mrr, (0) :: NUMERIC) AS current_mrr,
        COALESCE(o.current_arr, (0) :: NUMERIC) AS current_arr
      FROM zuora_subs s
        JOIN zuora_accts a ON s.account_id = a.account_id :: TEXT
        JOIN zuora_rateplan r ON r.subscription_id :: TEXT = s.subscription_id
        JOIN zuora_rateplancharge c ON c.rate_plan_id :: TEXT = r.rate_plan_id :: TEXT
        JOIN sfdc_acct sa ON a.crm_id = sa.account_id :: TEXT
        JOIN sfdc_acct pa ON sa.ultimate_parent_account_id = pa.account_id :: TEXT
        LEFT JOIN current_subs_8 o ON o.account_id :: TEXT = pa.account_id :: TEXT
      WHERE c.effective_start_date <= '2018-01-31 00:00:00+00:00'::DATE - '1 year'::INTERVAL AND
            (c.effective_end_date > '2018-01-31 00:00:00+00:00'::DATE - '1 year'::INTERVAL
                OR c.effective_end_date IS NULL)
      GROUP BY
        pa.account_id,
        pa.account_name,
        o.current_mrr,
        o.current_arr,
        COALESCE(o.amount, (0) :: NUMERIC),
        o.curr_start_date,
        o.curr_end_date
),


    trueups_8 AS (
        SELECT
        pa.account_id,
        sum(
            CASE
            WHEN c.effective_start_date >= z.year_ago_start_date AND c.effective_start_date < z.year_ago_end_date
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS year_ago_trueup,
        sum(
            CASE
            WHEN c.effective_start_date >= z.curr_start_date AND c.effective_start_date < z.curr_end_date
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS current_trueup,
        sum(
            CASE
            WHEN c.effective_start_date >= (z.year_ago_start_date - '75 days' :: INTERVAL) AND
                 c.effective_start_date < (z.year_ago_end_date - '75 days' :: INTERVAL)
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS year_ago_trueup_new,
        sum(
            CASE
            WHEN c.effective_start_date >= (z.curr_start_date - '75 days' :: INTERVAL) AND c.effective_start_date < (z.curr_end_date - '75 days' :: INTERVAL)
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS current_trueup_new
      FROM zuora_subs s
        JOIN zuora_accts a ON s.account_id = a.account_id :: TEXT
        JOIN zuora_rateplan r ON r.subscription_id :: TEXT = s.subscription_id
        JOIN zuora_rateplancharge c ON c.rate_plan_id :: TEXT = r.rate_plan_id :: TEXT
        JOIN sfdc_acct sa ON a.crm_id = sa.account_id :: TEXT
        JOIN sfdc_acct pa ON sa.ultimate_parent_account_id = pa.account_id :: TEXT
        JOIN acct_churn_8 z ON z.account_id :: TEXT = pa.account_id :: TEXT
      WHERE r.rate_plan_name :: TEXT = 'Trueup' :: TEXT
      GROUP BY pa.account_id

    )



        

            ,

        

        

    


    current_subs_9 AS (
      SELECT
        pa_1.account_id,
        min(s_1.term_start_date)     AS curr_start_date,
        max(s_1.term_end_date)       AS curr_end_date,
        sum(c_1.mrr)                 AS current_mrr,
        sum(c_1.mrr * 12 :: NUMERIC) AS current_arr,
        sum(c_1.tcv)                 AS amount
      FROM zuora_subs s_1
        JOIN zuora_accts a_1            ON s_1.account_id = a_1.account_id :: TEXT
        JOIN zuora_rateplan r_1         ON r_1.subscription_id :: TEXT = s_1.subscription_id
        JOIN zuora_rateplancharge c_1   ON c_1.rate_plan_id :: TEXT = r_1.rate_plan_id :: TEXT
        JOIN sfdc_acct sa_1             ON a_1.crm_id = sa_1.account_id :: TEXT
        JOIN sfdc_acct pa_1             ON sa_1.ultimate_parent_account_id = pa_1.account_id :: TEXT
      WHERE c_1.effective_start_date <= '2017-12-31 00:00:00+00:00'::DATE
            AND (c_1.effective_end_date > '2017-12-31 00:00:00+00:00'::DATE OR c_1.effective_end_date IS NULL)
      GROUP BY pa_1.account_id
    ),

   acct_churn_9 AS (
    SELECT
        pa.account_id,
        pa.account_name,
        min(c.effective_start_date)             AS year_ago_start_date,
        max(c.effective_end_date)               AS year_ago_end_date,
        sum(c.mrr)                              AS year_ago_mrr,
        sum((c.mrr * (12) :: NUMERIC))          AS year_ago_arr,
        o.curr_start_date                       AS curr_start_date,
        o.curr_end_date                         AS curr_end_date,
        COALESCE(o.current_mrr, (0) :: NUMERIC) AS current_mrr,
        COALESCE(o.current_arr, (0) :: NUMERIC) AS current_arr
      FROM zuora_subs s
        JOIN zuora_accts a ON s.account_id = a.account_id :: TEXT
        JOIN zuora_rateplan r ON r.subscription_id :: TEXT = s.subscription_id
        JOIN zuora_rateplancharge c ON c.rate_plan_id :: TEXT = r.rate_plan_id :: TEXT
        JOIN sfdc_acct sa ON a.crm_id = sa.account_id :: TEXT
        JOIN sfdc_acct pa ON sa.ultimate_parent_account_id = pa.account_id :: TEXT
        LEFT JOIN current_subs_9 o ON o.account_id :: TEXT = pa.account_id :: TEXT
      WHERE c.effective_start_date <= '2017-12-31 00:00:00+00:00'::DATE - '1 year'::INTERVAL AND
            (c.effective_end_date > '2017-12-31 00:00:00+00:00'::DATE - '1 year'::INTERVAL
                OR c.effective_end_date IS NULL)
      GROUP BY
        pa.account_id,
        pa.account_name,
        o.current_mrr,
        o.current_arr,
        COALESCE(o.amount, (0) :: NUMERIC),
        o.curr_start_date,
        o.curr_end_date
),


    trueups_9 AS (
        SELECT
        pa.account_id,
        sum(
            CASE
            WHEN c.effective_start_date >= z.year_ago_start_date AND c.effective_start_date < z.year_ago_end_date
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS year_ago_trueup,
        sum(
            CASE
            WHEN c.effective_start_date >= z.curr_start_date AND c.effective_start_date < z.curr_end_date
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS current_trueup,
        sum(
            CASE
            WHEN c.effective_start_date >= (z.year_ago_start_date - '75 days' :: INTERVAL) AND
                 c.effective_start_date < (z.year_ago_end_date - '75 days' :: INTERVAL)
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS year_ago_trueup_new,
        sum(
            CASE
            WHEN c.effective_start_date >= (z.curr_start_date - '75 days' :: INTERVAL) AND c.effective_start_date < (z.curr_end_date - '75 days' :: INTERVAL)
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS current_trueup_new
      FROM zuora_subs s
        JOIN zuora_accts a ON s.account_id = a.account_id :: TEXT
        JOIN zuora_rateplan r ON r.subscription_id :: TEXT = s.subscription_id
        JOIN zuora_rateplancharge c ON c.rate_plan_id :: TEXT = r.rate_plan_id :: TEXT
        JOIN sfdc_acct sa ON a.crm_id = sa.account_id :: TEXT
        JOIN sfdc_acct pa ON sa.ultimate_parent_account_id = pa.account_id :: TEXT
        JOIN acct_churn_9 z ON z.account_id :: TEXT = pa.account_id :: TEXT
      WHERE r.rate_plan_name :: TEXT = 'Trueup' :: TEXT
      GROUP BY pa.account_id

    )



        

            ,

        

        

    


    current_subs_10 AS (
      SELECT
        pa_1.account_id,
        min(s_1.term_start_date)     AS curr_start_date,
        max(s_1.term_end_date)       AS curr_end_date,
        sum(c_1.mrr)                 AS current_mrr,
        sum(c_1.mrr * 12 :: NUMERIC) AS current_arr,
        sum(c_1.tcv)                 AS amount
      FROM zuora_subs s_1
        JOIN zuora_accts a_1            ON s_1.account_id = a_1.account_id :: TEXT
        JOIN zuora_rateplan r_1         ON r_1.subscription_id :: TEXT = s_1.subscription_id
        JOIN zuora_rateplancharge c_1   ON c_1.rate_plan_id :: TEXT = r_1.rate_plan_id :: TEXT
        JOIN sfdc_acct sa_1             ON a_1.crm_id = sa_1.account_id :: TEXT
        JOIN sfdc_acct pa_1             ON sa_1.ultimate_parent_account_id = pa_1.account_id :: TEXT
      WHERE c_1.effective_start_date <= '2017-11-30 00:00:00+00:00'::DATE
            AND (c_1.effective_end_date > '2017-11-30 00:00:00+00:00'::DATE OR c_1.effective_end_date IS NULL)
      GROUP BY pa_1.account_id
    ),

   acct_churn_10 AS (
    SELECT
        pa.account_id,
        pa.account_name,
        min(c.effective_start_date)             AS year_ago_start_date,
        max(c.effective_end_date)               AS year_ago_end_date,
        sum(c.mrr)                              AS year_ago_mrr,
        sum((c.mrr * (12) :: NUMERIC))          AS year_ago_arr,
        o.curr_start_date                       AS curr_start_date,
        o.curr_end_date                         AS curr_end_date,
        COALESCE(o.current_mrr, (0) :: NUMERIC) AS current_mrr,
        COALESCE(o.current_arr, (0) :: NUMERIC) AS current_arr
      FROM zuora_subs s
        JOIN zuora_accts a ON s.account_id = a.account_id :: TEXT
        JOIN zuora_rateplan r ON r.subscription_id :: TEXT = s.subscription_id
        JOIN zuora_rateplancharge c ON c.rate_plan_id :: TEXT = r.rate_plan_id :: TEXT
        JOIN sfdc_acct sa ON a.crm_id = sa.account_id :: TEXT
        JOIN sfdc_acct pa ON sa.ultimate_parent_account_id = pa.account_id :: TEXT
        LEFT JOIN current_subs_10 o ON o.account_id :: TEXT = pa.account_id :: TEXT
      WHERE c.effective_start_date <= '2017-11-30 00:00:00+00:00'::DATE - '1 year'::INTERVAL AND
            (c.effective_end_date > '2017-11-30 00:00:00+00:00'::DATE - '1 year'::INTERVAL
                OR c.effective_end_date IS NULL)
      GROUP BY
        pa.account_id,
        pa.account_name,
        o.current_mrr,
        o.current_arr,
        COALESCE(o.amount, (0) :: NUMERIC),
        o.curr_start_date,
        o.curr_end_date
),


    trueups_10 AS (
        SELECT
        pa.account_id,
        sum(
            CASE
            WHEN c.effective_start_date >= z.year_ago_start_date AND c.effective_start_date < z.year_ago_end_date
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS year_ago_trueup,
        sum(
            CASE
            WHEN c.effective_start_date >= z.curr_start_date AND c.effective_start_date < z.curr_end_date
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS current_trueup,
        sum(
            CASE
            WHEN c.effective_start_date >= (z.year_ago_start_date - '75 days' :: INTERVAL) AND
                 c.effective_start_date < (z.year_ago_end_date - '75 days' :: INTERVAL)
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS year_ago_trueup_new,
        sum(
            CASE
            WHEN c.effective_start_date >= (z.curr_start_date - '75 days' :: INTERVAL) AND c.effective_start_date < (z.curr_end_date - '75 days' :: INTERVAL)
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS current_trueup_new
      FROM zuora_subs s
        JOIN zuora_accts a ON s.account_id = a.account_id :: TEXT
        JOIN zuora_rateplan r ON r.subscription_id :: TEXT = s.subscription_id
        JOIN zuora_rateplancharge c ON c.rate_plan_id :: TEXT = r.rate_plan_id :: TEXT
        JOIN sfdc_acct sa ON a.crm_id = sa.account_id :: TEXT
        JOIN sfdc_acct pa ON sa.ultimate_parent_account_id = pa.account_id :: TEXT
        JOIN acct_churn_10 z ON z.account_id :: TEXT = pa.account_id :: TEXT
      WHERE r.rate_plan_name :: TEXT = 'Trueup' :: TEXT
      GROUP BY pa.account_id

    )



        

            ,

        

        

    


    current_subs_11 AS (
      SELECT
        pa_1.account_id,
        min(s_1.term_start_date)     AS curr_start_date,
        max(s_1.term_end_date)       AS curr_end_date,
        sum(c_1.mrr)                 AS current_mrr,
        sum(c_1.mrr * 12 :: NUMERIC) AS current_arr,
        sum(c_1.tcv)                 AS amount
      FROM zuora_subs s_1
        JOIN zuora_accts a_1            ON s_1.account_id = a_1.account_id :: TEXT
        JOIN zuora_rateplan r_1         ON r_1.subscription_id :: TEXT = s_1.subscription_id
        JOIN zuora_rateplancharge c_1   ON c_1.rate_plan_id :: TEXT = r_1.rate_plan_id :: TEXT
        JOIN sfdc_acct sa_1             ON a_1.crm_id = sa_1.account_id :: TEXT
        JOIN sfdc_acct pa_1             ON sa_1.ultimate_parent_account_id = pa_1.account_id :: TEXT
      WHERE c_1.effective_start_date <= '2017-10-31 00:00:00+00:00'::DATE
            AND (c_1.effective_end_date > '2017-10-31 00:00:00+00:00'::DATE OR c_1.effective_end_date IS NULL)
      GROUP BY pa_1.account_id
    ),

   acct_churn_11 AS (
    SELECT
        pa.account_id,
        pa.account_name,
        min(c.effective_start_date)             AS year_ago_start_date,
        max(c.effective_end_date)               AS year_ago_end_date,
        sum(c.mrr)                              AS year_ago_mrr,
        sum((c.mrr * (12) :: NUMERIC))          AS year_ago_arr,
        o.curr_start_date                       AS curr_start_date,
        o.curr_end_date                         AS curr_end_date,
        COALESCE(o.current_mrr, (0) :: NUMERIC) AS current_mrr,
        COALESCE(o.current_arr, (0) :: NUMERIC) AS current_arr
      FROM zuora_subs s
        JOIN zuora_accts a ON s.account_id = a.account_id :: TEXT
        JOIN zuora_rateplan r ON r.subscription_id :: TEXT = s.subscription_id
        JOIN zuora_rateplancharge c ON c.rate_plan_id :: TEXT = r.rate_plan_id :: TEXT
        JOIN sfdc_acct sa ON a.crm_id = sa.account_id :: TEXT
        JOIN sfdc_acct pa ON sa.ultimate_parent_account_id = pa.account_id :: TEXT
        LEFT JOIN current_subs_11 o ON o.account_id :: TEXT = pa.account_id :: TEXT
      WHERE c.effective_start_date <= '2017-10-31 00:00:00+00:00'::DATE - '1 year'::INTERVAL AND
            (c.effective_end_date > '2017-10-31 00:00:00+00:00'::DATE - '1 year'::INTERVAL
                OR c.effective_end_date IS NULL)
      GROUP BY
        pa.account_id,
        pa.account_name,
        o.current_mrr,
        o.current_arr,
        COALESCE(o.amount, (0) :: NUMERIC),
        o.curr_start_date,
        o.curr_end_date
),


    trueups_11 AS (
        SELECT
        pa.account_id,
        sum(
            CASE
            WHEN c.effective_start_date >= z.year_ago_start_date AND c.effective_start_date < z.year_ago_end_date
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS year_ago_trueup,
        sum(
            CASE
            WHEN c.effective_start_date >= z.curr_start_date AND c.effective_start_date < z.curr_end_date
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS current_trueup,
        sum(
            CASE
            WHEN c.effective_start_date >= (z.year_ago_start_date - '75 days' :: INTERVAL) AND
                 c.effective_start_date < (z.year_ago_end_date - '75 days' :: INTERVAL)
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS year_ago_trueup_new,
        sum(
            CASE
            WHEN c.effective_start_date >= (z.curr_start_date - '75 days' :: INTERVAL) AND c.effective_start_date < (z.curr_end_date - '75 days' :: INTERVAL)
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS current_trueup_new
      FROM zuora_subs s
        JOIN zuora_accts a ON s.account_id = a.account_id :: TEXT
        JOIN zuora_rateplan r ON r.subscription_id :: TEXT = s.subscription_id
        JOIN zuora_rateplancharge c ON c.rate_plan_id :: TEXT = r.rate_plan_id :: TEXT
        JOIN sfdc_acct sa ON a.crm_id = sa.account_id :: TEXT
        JOIN sfdc_acct pa ON sa.ultimate_parent_account_id = pa.account_id :: TEXT
        JOIN acct_churn_11 z ON z.account_id :: TEXT = pa.account_id :: TEXT
      WHERE r.rate_plan_name :: TEXT = 'Trueup' :: TEXT
      GROUP BY pa.account_id

    )



        

            ,

        

        

    


    current_subs_12 AS (
      SELECT
        pa_1.account_id,
        min(s_1.term_start_date)     AS curr_start_date,
        max(s_1.term_end_date)       AS curr_end_date,
        sum(c_1.mrr)                 AS current_mrr,
        sum(c_1.mrr * 12 :: NUMERIC) AS current_arr,
        sum(c_1.tcv)                 AS amount
      FROM zuora_subs s_1
        JOIN zuora_accts a_1            ON s_1.account_id = a_1.account_id :: TEXT
        JOIN zuora_rateplan r_1         ON r_1.subscription_id :: TEXT = s_1.subscription_id
        JOIN zuora_rateplancharge c_1   ON c_1.rate_plan_id :: TEXT = r_1.rate_plan_id :: TEXT
        JOIN sfdc_acct sa_1             ON a_1.crm_id = sa_1.account_id :: TEXT
        JOIN sfdc_acct pa_1             ON sa_1.ultimate_parent_account_id = pa_1.account_id :: TEXT
      WHERE c_1.effective_start_date <= '2017-09-30 00:00:00+00:00'::DATE
            AND (c_1.effective_end_date > '2017-09-30 00:00:00+00:00'::DATE OR c_1.effective_end_date IS NULL)
      GROUP BY pa_1.account_id
    ),

   acct_churn_12 AS (
    SELECT
        pa.account_id,
        pa.account_name,
        min(c.effective_start_date)             AS year_ago_start_date,
        max(c.effective_end_date)               AS year_ago_end_date,
        sum(c.mrr)                              AS year_ago_mrr,
        sum((c.mrr * (12) :: NUMERIC))          AS year_ago_arr,
        o.curr_start_date                       AS curr_start_date,
        o.curr_end_date                         AS curr_end_date,
        COALESCE(o.current_mrr, (0) :: NUMERIC) AS current_mrr,
        COALESCE(o.current_arr, (0) :: NUMERIC) AS current_arr
      FROM zuora_subs s
        JOIN zuora_accts a ON s.account_id = a.account_id :: TEXT
        JOIN zuora_rateplan r ON r.subscription_id :: TEXT = s.subscription_id
        JOIN zuora_rateplancharge c ON c.rate_plan_id :: TEXT = r.rate_plan_id :: TEXT
        JOIN sfdc_acct sa ON a.crm_id = sa.account_id :: TEXT
        JOIN sfdc_acct pa ON sa.ultimate_parent_account_id = pa.account_id :: TEXT
        LEFT JOIN current_subs_12 o ON o.account_id :: TEXT = pa.account_id :: TEXT
      WHERE c.effective_start_date <= '2017-09-30 00:00:00+00:00'::DATE - '1 year'::INTERVAL AND
            (c.effective_end_date > '2017-09-30 00:00:00+00:00'::DATE - '1 year'::INTERVAL
                OR c.effective_end_date IS NULL)
      GROUP BY
        pa.account_id,
        pa.account_name,
        o.current_mrr,
        o.current_arr,
        COALESCE(o.amount, (0) :: NUMERIC),
        o.curr_start_date,
        o.curr_end_date
),


    trueups_12 AS (
        SELECT
        pa.account_id,
        sum(
            CASE
            WHEN c.effective_start_date >= z.year_ago_start_date AND c.effective_start_date < z.year_ago_end_date
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS year_ago_trueup,
        sum(
            CASE
            WHEN c.effective_start_date >= z.curr_start_date AND c.effective_start_date < z.curr_end_date
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS current_trueup,
        sum(
            CASE
            WHEN c.effective_start_date >= (z.year_ago_start_date - '75 days' :: INTERVAL) AND
                 c.effective_start_date < (z.year_ago_end_date - '75 days' :: INTERVAL)
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS year_ago_trueup_new,
        sum(
            CASE
            WHEN c.effective_start_date >= (z.curr_start_date - '75 days' :: INTERVAL) AND c.effective_start_date < (z.curr_end_date - '75 days' :: INTERVAL)
              THEN c.tcv
            ELSE 0 :: NUMERIC
            END) AS current_trueup_new
      FROM zuora_subs s
        JOIN zuora_accts a ON s.account_id = a.account_id :: TEXT
        JOIN zuora_rateplan r ON r.subscription_id :: TEXT = s.subscription_id
        JOIN zuora_rateplancharge c ON c.rate_plan_id :: TEXT = r.rate_plan_id :: TEXT
        JOIN sfdc_acct sa ON a.crm_id = sa.account_id :: TEXT
        JOIN sfdc_acct pa ON sa.ultimate_parent_account_id = pa.account_id :: TEXT
        JOIN acct_churn_12 z ON z.account_id :: TEXT = pa.account_id :: TEXT
      WHERE r.rate_plan_name :: TEXT = 'Trueup' :: TEXT
      GROUP BY pa.account_id

    )



        


    

        

        SELECT
          date_part('year', current_date - '0 month'::INTERVAL) || '/M' ||
          CASE
            WHEN date_part('month', current_date - '0 month'::INTERVAL) < 10
                THEN '0' || date_part('month', current_date - '0 month'::INTERVAL) :: TEXT
            ELSE date_part('month', current_date - '0 month'::INTERVAL) :: TEXT
                END                            AS period,
          s.account_id,
          s.year_ago_start_date,
          s.year_ago_end_date,
          s.year_ago_mrr,
          s.year_ago_arr,
          COALESCE(t.year_ago_trueup, 0 :: NUMERIC)                                                                               AS year_ago_trueup,
          round(COALESCE(t.year_ago_trueup, 0 :: NUMERIC) + s.year_ago_arr, 2)                                                    AS year_ago_total,
          s.curr_start_date,
          s.curr_end_date,
          s.current_mrr,
          s.current_arr,
          COALESCE(t.current_trueup, 0 :: NUMERIC)                                                                                AS current_trueup,
          round(COALESCE(t.current_trueup, 0 :: NUMERIC) + s.current_arr, 2)                                                      AS current_total,
          COALESCE(t.current_trueup, 0 :: NUMERIC) + s.current_arr - (COALESCE(t.year_ago_trueup, 0 :: NUMERIC) + s.year_ago_arr) AS change
        FROM acct_churn_0 s
          LEFT JOIN trueups_0 t ON t.account_id :: TEXT = s.account_id :: TEXT



        

            UNION

        

        

        SELECT
          date_part('year', current_date - '1 month'::INTERVAL) || '/M' ||
          CASE
            WHEN date_part('month', current_date - '1 month'::INTERVAL) < 10
                THEN '0' || date_part('month', current_date - '1 month'::INTERVAL) :: TEXT
            ELSE date_part('month', current_date - '1 month'::INTERVAL) :: TEXT
                END                            AS period,
          s.account_id,
          s.year_ago_start_date,
          s.year_ago_end_date,
          s.year_ago_mrr,
          s.year_ago_arr,
          COALESCE(t.year_ago_trueup, 0 :: NUMERIC)                                                                               AS year_ago_trueup,
          round(COALESCE(t.year_ago_trueup, 0 :: NUMERIC) + s.year_ago_arr, 2)                                                    AS year_ago_total,
          s.curr_start_date,
          s.curr_end_date,
          s.current_mrr,
          s.current_arr,
          COALESCE(t.current_trueup, 0 :: NUMERIC)                                                                                AS current_trueup,
          round(COALESCE(t.current_trueup, 0 :: NUMERIC) + s.current_arr, 2)                                                      AS current_total,
          COALESCE(t.current_trueup, 0 :: NUMERIC) + s.current_arr - (COALESCE(t.year_ago_trueup, 0 :: NUMERIC) + s.year_ago_arr) AS change
        FROM acct_churn_1 s
          LEFT JOIN trueups_1 t ON t.account_id :: TEXT = s.account_id :: TEXT



        

            UNION

        

        

        SELECT
          date_part('year', current_date - '2 month'::INTERVAL) || '/M' ||
          CASE
            WHEN date_part('month', current_date - '2 month'::INTERVAL) < 10
                THEN '0' || date_part('month', current_date - '2 month'::INTERVAL) :: TEXT
            ELSE date_part('month', current_date - '2 month'::INTERVAL) :: TEXT
                END                            AS period,
          s.account_id,
          s.year_ago_start_date,
          s.year_ago_end_date,
          s.year_ago_mrr,
          s.year_ago_arr,
          COALESCE(t.year_ago_trueup, 0 :: NUMERIC)                                                                               AS year_ago_trueup,
          round(COALESCE(t.year_ago_trueup, 0 :: NUMERIC) + s.year_ago_arr, 2)                                                    AS year_ago_total,
          s.curr_start_date,
          s.curr_end_date,
          s.current_mrr,
          s.current_arr,
          COALESCE(t.current_trueup, 0 :: NUMERIC)                                                                                AS current_trueup,
          round(COALESCE(t.current_trueup, 0 :: NUMERIC) + s.current_arr, 2)                                                      AS current_total,
          COALESCE(t.current_trueup, 0 :: NUMERIC) + s.current_arr - (COALESCE(t.year_ago_trueup, 0 :: NUMERIC) + s.year_ago_arr) AS change
        FROM acct_churn_2 s
          LEFT JOIN trueups_2 t ON t.account_id :: TEXT = s.account_id :: TEXT



        

            UNION

        

        

        SELECT
          date_part('year', current_date - '3 month'::INTERVAL) || '/M' ||
          CASE
            WHEN date_part('month', current_date - '3 month'::INTERVAL) < 10
                THEN '0' || date_part('month', current_date - '3 month'::INTERVAL) :: TEXT
            ELSE date_part('month', current_date - '3 month'::INTERVAL) :: TEXT
                END                            AS period,
          s.account_id,
          s.year_ago_start_date,
          s.year_ago_end_date,
          s.year_ago_mrr,
          s.year_ago_arr,
          COALESCE(t.year_ago_trueup, 0 :: NUMERIC)                                                                               AS year_ago_trueup,
          round(COALESCE(t.year_ago_trueup, 0 :: NUMERIC) + s.year_ago_arr, 2)                                                    AS year_ago_total,
          s.curr_start_date,
          s.curr_end_date,
          s.current_mrr,
          s.current_arr,
          COALESCE(t.current_trueup, 0 :: NUMERIC)                                                                                AS current_trueup,
          round(COALESCE(t.current_trueup, 0 :: NUMERIC) + s.current_arr, 2)                                                      AS current_total,
          COALESCE(t.current_trueup, 0 :: NUMERIC) + s.current_arr - (COALESCE(t.year_ago_trueup, 0 :: NUMERIC) + s.year_ago_arr) AS change
        FROM acct_churn_3 s
          LEFT JOIN trueups_3 t ON t.account_id :: TEXT = s.account_id :: TEXT



        

            UNION

        

        

        SELECT
          date_part('year', current_date - '4 month'::INTERVAL) || '/M' ||
          CASE
            WHEN date_part('month', current_date - '4 month'::INTERVAL) < 10
                THEN '0' || date_part('month', current_date - '4 month'::INTERVAL) :: TEXT
            ELSE date_part('month', current_date - '4 month'::INTERVAL) :: TEXT
                END                            AS period,
          s.account_id,
          s.year_ago_start_date,
          s.year_ago_end_date,
          s.year_ago_mrr,
          s.year_ago_arr,
          COALESCE(t.year_ago_trueup, 0 :: NUMERIC)                                                                               AS year_ago_trueup,
          round(COALESCE(t.year_ago_trueup, 0 :: NUMERIC) + s.year_ago_arr, 2)                                                    AS year_ago_total,
          s.curr_start_date,
          s.curr_end_date,
          s.current_mrr,
          s.current_arr,
          COALESCE(t.current_trueup, 0 :: NUMERIC)                                                                                AS current_trueup,
          round(COALESCE(t.current_trueup, 0 :: NUMERIC) + s.current_arr, 2)                                                      AS current_total,
          COALESCE(t.current_trueup, 0 :: NUMERIC) + s.current_arr - (COALESCE(t.year_ago_trueup, 0 :: NUMERIC) + s.year_ago_arr) AS change
        FROM acct_churn_4 s
          LEFT JOIN trueups_4 t ON t.account_id :: TEXT = s.account_id :: TEXT



        

            UNION

        

        

        SELECT
          date_part('year', current_date - '5 month'::INTERVAL) || '/M' ||
          CASE
            WHEN date_part('month', current_date - '5 month'::INTERVAL) < 10
                THEN '0' || date_part('month', current_date - '5 month'::INTERVAL) :: TEXT
            ELSE date_part('month', current_date - '5 month'::INTERVAL) :: TEXT
                END                            AS period,
          s.account_id,
          s.year_ago_start_date,
          s.year_ago_end_date,
          s.year_ago_mrr,
          s.year_ago_arr,
          COALESCE(t.year_ago_trueup, 0 :: NUMERIC)                                                                               AS year_ago_trueup,
          round(COALESCE(t.year_ago_trueup, 0 :: NUMERIC) + s.year_ago_arr, 2)                                                    AS year_ago_total,
          s.curr_start_date,
          s.curr_end_date,
          s.current_mrr,
          s.current_arr,
          COALESCE(t.current_trueup, 0 :: NUMERIC)                                                                                AS current_trueup,
          round(COALESCE(t.current_trueup, 0 :: NUMERIC) + s.current_arr, 2)                                                      AS current_total,
          COALESCE(t.current_trueup, 0 :: NUMERIC) + s.current_arr - (COALESCE(t.year_ago_trueup, 0 :: NUMERIC) + s.year_ago_arr) AS change
        FROM acct_churn_5 s
          LEFT JOIN trueups_5 t ON t.account_id :: TEXT = s.account_id :: TEXT



        

            UNION

        

        

        SELECT
          date_part('year', current_date - '6 month'::INTERVAL) || '/M' ||
          CASE
            WHEN date_part('month', current_date - '6 month'::INTERVAL) < 10
                THEN '0' || date_part('month', current_date - '6 month'::INTERVAL) :: TEXT
            ELSE date_part('month', current_date - '6 month'::INTERVAL) :: TEXT
                END                            AS period,
          s.account_id,
          s.year_ago_start_date,
          s.year_ago_end_date,
          s.year_ago_mrr,
          s.year_ago_arr,
          COALESCE(t.year_ago_trueup, 0 :: NUMERIC)                                                                               AS year_ago_trueup,
          round(COALESCE(t.year_ago_trueup, 0 :: NUMERIC) + s.year_ago_arr, 2)                                                    AS year_ago_total,
          s.curr_start_date,
          s.curr_end_date,
          s.current_mrr,
          s.current_arr,
          COALESCE(t.current_trueup, 0 :: NUMERIC)                                                                                AS current_trueup,
          round(COALESCE(t.current_trueup, 0 :: NUMERIC) + s.current_arr, 2)                                                      AS current_total,
          COALESCE(t.current_trueup, 0 :: NUMERIC) + s.current_arr - (COALESCE(t.year_ago_trueup, 0 :: NUMERIC) + s.year_ago_arr) AS change
        FROM acct_churn_6 s
          LEFT JOIN trueups_6 t ON t.account_id :: TEXT = s.account_id :: TEXT



        

            UNION

        

        

        SELECT
          date_part('year', current_date - '7 month'::INTERVAL) || '/M' ||
          CASE
            WHEN date_part('month', current_date - '7 month'::INTERVAL) < 10
                THEN '0' || date_part('month', current_date - '7 month'::INTERVAL) :: TEXT
            ELSE date_part('month', current_date - '7 month'::INTERVAL) :: TEXT
                END                            AS period,
          s.account_id,
          s.year_ago_start_date,
          s.year_ago_end_date,
          s.year_ago_mrr,
          s.year_ago_arr,
          COALESCE(t.year_ago_trueup, 0 :: NUMERIC)                                                                               AS year_ago_trueup,
          round(COALESCE(t.year_ago_trueup, 0 :: NUMERIC) + s.year_ago_arr, 2)                                                    AS year_ago_total,
          s.curr_start_date,
          s.curr_end_date,
          s.current_mrr,
          s.current_arr,
          COALESCE(t.current_trueup, 0 :: NUMERIC)                                                                                AS current_trueup,
          round(COALESCE(t.current_trueup, 0 :: NUMERIC) + s.current_arr, 2)                                                      AS current_total,
          COALESCE(t.current_trueup, 0 :: NUMERIC) + s.current_arr - (COALESCE(t.year_ago_trueup, 0 :: NUMERIC) + s.year_ago_arr) AS change
        FROM acct_churn_7 s
          LEFT JOIN trueups_7 t ON t.account_id :: TEXT = s.account_id :: TEXT



        

            UNION

        

        

        SELECT
          date_part('year', current_date - '8 month'::INTERVAL) || '/M' ||
          CASE
            WHEN date_part('month', current_date - '8 month'::INTERVAL) < 10
                THEN '0' || date_part('month', current_date - '8 month'::INTERVAL) :: TEXT
            ELSE date_part('month', current_date - '8 month'::INTERVAL) :: TEXT
                END                            AS period,
          s.account_id,
          s.year_ago_start_date,
          s.year_ago_end_date,
          s.year_ago_mrr,
          s.year_ago_arr,
          COALESCE(t.year_ago_trueup, 0 :: NUMERIC)                                                                               AS year_ago_trueup,
          round(COALESCE(t.year_ago_trueup, 0 :: NUMERIC) + s.year_ago_arr, 2)                                                    AS year_ago_total,
          s.curr_start_date,
          s.curr_end_date,
          s.current_mrr,
          s.current_arr,
          COALESCE(t.current_trueup, 0 :: NUMERIC)                                                                                AS current_trueup,
          round(COALESCE(t.current_trueup, 0 :: NUMERIC) + s.current_arr, 2)                                                      AS current_total,
          COALESCE(t.current_trueup, 0 :: NUMERIC) + s.current_arr - (COALESCE(t.year_ago_trueup, 0 :: NUMERIC) + s.year_ago_arr) AS change
        FROM acct_churn_8 s
          LEFT JOIN trueups_8 t ON t.account_id :: TEXT = s.account_id :: TEXT



        

            UNION

        

        

        SELECT
          date_part('year', current_date - '9 month'::INTERVAL) || '/M' ||
          CASE
            WHEN date_part('month', current_date - '9 month'::INTERVAL) < 10
                THEN '0' || date_part('month', current_date - '9 month'::INTERVAL) :: TEXT
            ELSE date_part('month', current_date - '9 month'::INTERVAL) :: TEXT
                END                            AS period,
          s.account_id,
          s.year_ago_start_date,
          s.year_ago_end_date,
          s.year_ago_mrr,
          s.year_ago_arr,
          COALESCE(t.year_ago_trueup, 0 :: NUMERIC)                                                                               AS year_ago_trueup,
          round(COALESCE(t.year_ago_trueup, 0 :: NUMERIC) + s.year_ago_arr, 2)                                                    AS year_ago_total,
          s.curr_start_date,
          s.curr_end_date,
          s.current_mrr,
          s.current_arr,
          COALESCE(t.current_trueup, 0 :: NUMERIC)                                                                                AS current_trueup,
          round(COALESCE(t.current_trueup, 0 :: NUMERIC) + s.current_arr, 2)                                                      AS current_total,
          COALESCE(t.current_trueup, 0 :: NUMERIC) + s.current_arr - (COALESCE(t.year_ago_trueup, 0 :: NUMERIC) + s.year_ago_arr) AS change
        FROM acct_churn_9 s
          LEFT JOIN trueups_9 t ON t.account_id :: TEXT = s.account_id :: TEXT



        

            UNION

        

        

        SELECT
          date_part('year', current_date - '10 month'::INTERVAL) || '/M' ||
          CASE
            WHEN date_part('month', current_date - '10 month'::INTERVAL) < 10
                THEN '0' || date_part('month', current_date - '10 month'::INTERVAL) :: TEXT
            ELSE date_part('month', current_date - '10 month'::INTERVAL) :: TEXT
                END                            AS period,
          s.account_id,
          s.year_ago_start_date,
          s.year_ago_end_date,
          s.year_ago_mrr,
          s.year_ago_arr,
          COALESCE(t.year_ago_trueup, 0 :: NUMERIC)                                                                               AS year_ago_trueup,
          round(COALESCE(t.year_ago_trueup, 0 :: NUMERIC) + s.year_ago_arr, 2)                                                    AS year_ago_total,
          s.curr_start_date,
          s.curr_end_date,
          s.current_mrr,
          s.current_arr,
          COALESCE(t.current_trueup, 0 :: NUMERIC)                                                                                AS current_trueup,
          round(COALESCE(t.current_trueup, 0 :: NUMERIC) + s.current_arr, 2)                                                      AS current_total,
          COALESCE(t.current_trueup, 0 :: NUMERIC) + s.current_arr - (COALESCE(t.year_ago_trueup, 0 :: NUMERIC) + s.year_ago_arr) AS change
        FROM acct_churn_10 s
          LEFT JOIN trueups_10 t ON t.account_id :: TEXT = s.account_id :: TEXT



        

            UNION

        

        

        SELECT
          date_part('year', current_date - '11 month'::INTERVAL) || '/M' ||
          CASE
            WHEN date_part('month', current_date - '11 month'::INTERVAL) < 10
                THEN '0' || date_part('month', current_date - '11 month'::INTERVAL) :: TEXT
            ELSE date_part('month', current_date - '11 month'::INTERVAL) :: TEXT
                END                            AS period,
          s.account_id,
          s.year_ago_start_date,
          s.year_ago_end_date,
          s.year_ago_mrr,
          s.year_ago_arr,
          COALESCE(t.year_ago_trueup, 0 :: NUMERIC)                                                                               AS year_ago_trueup,
          round(COALESCE(t.year_ago_trueup, 0 :: NUMERIC) + s.year_ago_arr, 2)                                                    AS year_ago_total,
          s.curr_start_date,
          s.curr_end_date,
          s.current_mrr,
          s.current_arr,
          COALESCE(t.current_trueup, 0 :: NUMERIC)                                                                                AS current_trueup,
          round(COALESCE(t.current_trueup, 0 :: NUMERIC) + s.current_arr, 2)                                                      AS current_total,
          COALESCE(t.current_trueup, 0 :: NUMERIC) + s.current_arr - (COALESCE(t.year_ago_trueup, 0 :: NUMERIC) + s.year_ago_arr) AS change
        FROM acct_churn_11 s
          LEFT JOIN trueups_11 t ON t.account_id :: TEXT = s.account_id :: TEXT



        

            UNION

        

        

        SELECT
          date_part('year', current_date - '12 month'::INTERVAL) || '/M' ||
          CASE
            WHEN date_part('month', current_date - '12 month'::INTERVAL) < 10
                THEN '0' || date_part('month', current_date - '12 month'::INTERVAL) :: TEXT
            ELSE date_part('month', current_date - '12 month'::INTERVAL) :: TEXT
                END                            AS period,
          s.account_id,
          s.year_ago_start_date,
          s.year_ago_end_date,
          s.year_ago_mrr,
          s.year_ago_arr,
          COALESCE(t.year_ago_trueup, 0 :: NUMERIC)                                                                               AS year_ago_trueup,
          round(COALESCE(t.year_ago_trueup, 0 :: NUMERIC) + s.year_ago_arr, 2)                                                    AS year_ago_total,
          s.curr_start_date,
          s.curr_end_date,
          s.current_mrr,
          s.current_arr,
          COALESCE(t.current_trueup, 0 :: NUMERIC)                                                                                AS current_trueup,
          round(COALESCE(t.current_trueup, 0 :: NUMERIC) + s.current_arr, 2)                                                      AS current_total,
          COALESCE(t.current_trueup, 0 :: NUMERIC) + s.current_arr - (COALESCE(t.year_ago_trueup, 0 :: NUMERIC) + s.year_ago_arr) AS change
        FROM acct_churn_12 s
          LEFT JOIN trueups_12 t ON t.account_id :: TEXT = s.account_id :: TEXT



        



  );