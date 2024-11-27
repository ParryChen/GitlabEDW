{{ simple_cte([
    ('rpt_arr_snapshot_combined','rpt_arr_snapshot_combined')
]) }},

parent_arr AS (

  SELECT
    rpt_arr_snapshot_combined.arr_month,
    rpt_arr_snapshot_combined.fiscal_quarter_name_fy,
    rpt_arr_snapshot_combined.dim_parent_crm_account_id as dim_parent_crm_account_name_live,
    mart_arr.dim_parent_crm_account_name,
    SUM(rpt_arr_snapshot_combined.arr)      AS parent_arr,
    SUM(rpt_arr_snapshot_combined.quantity) AS parent_quantity
  FROM rpt_arr_snapshot_combined
  LEFT JOIN mart_arr
  ON rpt_arr_snapshot_combined.dim_parent_crm_account_id = mart_arr.dim_parent_crm_account_id
  {{ dbt_utils.group_by(n=4) }}
),

delta_changes AS (

  SELECT
    main.arr_month,
    main.fiscal_quarter_name_fy,
    main.dim_parent_crm_account_id,
    main.dim_parent_crm_account_name_live,
    main.parent_arr,
    main.parent_quantity,
    (main.parent_arr - month.parent_arr)             AS parent_arr_delta_month,
    (main.parent_arr - quarter.parent_arr)           AS parent_arr_delta_quarter,
    (main.parent_arr - year.parent_arr)              AS parent_arr_delta_year,
    (main.parent_quantity - month.parent_quantity)   AS parent_quantity_delta_month,
    (main.parent_quantity - quarter.parent_quantity) AS parent_quantity_delta_quarter,
    (main.parent_quantity - year.parent_quantity)    AS parent_quantity_delta_year
  FROM parent_arr AS main
  LEFT JOIN parent_arr AS month
    ON main.dim_parent_crm_account_id = month.dim_parent_crm_account_id
      AND month.arr_month = DATEADD('month', -1, main.arr_month)
  LEFT JOIN parent_arr AS quarter
    ON main.dim_parent_crm_account_id = quarter.dim_parent_crm_account_id
      AND quarter.arr_month = DATEADD('month', -3, main.arr_month)
  LEFT JOIN parent_arr AS year
    ON main.dim_parent_crm_account_id = year.dim_parent_crm_account_id
      AND year.arr_month = DATEADD('month', -12, main.arr_month)
)


SELECT *
FROM delta_changes
