{{ config(
    tags=["six_hourly"],
    materialized="incremental",
    unique_key="primary_key",
    on_schema_change="sync_all_columns"
) }}

{{ simple_cte([
    ('dim_date', 'dim_date'),
    ('sfdc_opportunity_source', 'sfdc_opportunity_source'),
    ('sfdc_opportunity_snapshots_source','sfdc_opportunity_snapshots_source'),
    ('sfdc_account_snapshots_source','sfdc_account_snapshots_source')
]) }}

, first_contact  AS (

    SELECT
      opportunity_id,                                                             -- opportunity_id
      contact_id                                                                  AS sfdc_contact_id,
      {{ dbt_utils.generate_surrogate_key(['contact_id']) }}                      AS dim_crm_person_id,
      ROW_NUMBER() OVER (PARTITION BY opportunity_id ORDER BY created_date ASC)   AS row_num
    FROM {{ ref('sfdc_opportunity_contact_role_source')}}

), account_history_final AS (
 
  SELECT
    account_id_18 AS dim_crm_account_id,
    owner_id AS dim_crm_user_id,
    ultimate_parent_id AS dim_crm_parent_account_id,
    abm_tier_1_date,
    abm_tier_2_date,
    abm_tier,
    MIN(dbt_valid_from)::DATE AS valid_from,
    MAX(dbt_valid_to)::DATE AS valid_to
  FROM sfdc_account_snapshots_source
  WHERE abm_tier_1_date >= '2022-02-01'
    OR abm_tier_2_date >= '2022-02-01'
  {{dbt_utils.group_by(n=6)}}

), attribution_touchpoints AS (

    SELECT *
    FROM {{ ref('sfdc_bizible_attribution_touchpoint_source') }}
    WHERE is_deleted = 'FALSE'

), linear_attribution_base AS ( --the number of attribution touches a given opp has in total
    --linear attribution IACV of an opp / all touches (count_touches) for each opp - weighted by the number of touches in the given bucket (campaign,channel,etc)
    SELECT
     opportunity_id                                         AS dim_crm_opportunity_id,
     COUNT(DISTINCT attribution_touchpoints.touchpoint_id)  AS count_crm_attribution_touchpoints
    FROM  attribution_touchpoints
    GROUP BY 1

), campaigns_per_opp as (

    SELECT
      opportunity_id                                        AS dim_crm_opportunity_id,
      COUNT(DISTINCT attribution_touchpoints.campaign_id)   AS count_campaigns
    FROM attribution_touchpoints
    GROUP BY 1

), snapshot_dates AS (

    SELECT *
    FROM dim_date
    WHERE date_actual::DATE >= '2020-02-01' -- Restricting snapshot model to only have data from this date forward. More information https://gitlab.com/gitlab-data/analytics/-/issues/14418#note_1134521216
      AND date_actual < CURRENT_DATE

    {% if is_incremental() %}

      AND date_actual > (SELECT MAX(snapshot_date) FROM {{ this }} WHERE is_live = 0)

    {% endif %}

), live_date AS (

    SELECT *
    FROM dim_date
    WHERE date_actual = CURRENT_DATE

), sfdc_account_snapshot AS (

    SELECT *
    FROM {{ ref('prep_crm_account_daily_snapshot') }}

), sfdc_user_snapshot AS (

    SELECT *
    FROM {{ ref('prep_crm_user_daily_snapshot') }}

), sfdc_account AS (

    SELECT *
    FROM {{ ref('prep_crm_account') }}

), sfdc_user AS (

    SELECT *
    FROM {{ ref('prep_crm_user') }}

), sfdc_opportunity_snapshot AS (

    SELECT
      sfdc_opportunity_snapshots_source.account_id                                                                  AS dim_crm_account_id,
      sfdc_opportunity_snapshots_source.opportunity_id                                                              AS dim_crm_opportunity_id,
      sfdc_opportunity_snapshots_source.owner_id                                                                    AS dim_crm_user_id,
      sfdc_account_snapshot.dim_crm_user_id                                                                         AS dim_crm_account_user_id,
      sfdc_opportunity_snapshots_source.parent_opportunity_id                                                       AS dim_parent_crm_opportunity_id,
      sfdc_opportunity_snapshots_source.order_type_stamped                                                          AS order_type,
      sfdc_opportunity_snapshots_source.opportunity_term                                                            AS opportunity_term_base,
      {{ sales_qualified_source_cleaning('sfdc_opportunity_snapshots_source.sales_qualified_source') }}             AS sales_qualified_source,
      sfdc_opportunity_snapshots_source.user_segment_stamped                                                        AS crm_opp_owner_sales_segment_stamped,
      sfdc_opportunity_snapshots_source.user_geo_stamped                                                            AS crm_opp_owner_geo_stamped,
      sfdc_opportunity_snapshots_source.user_region_stamped                                                         AS crm_opp_owner_region_stamped,
      sfdc_opportunity_snapshots_source.user_area_stamped                                                           AS crm_opp_owner_area_stamped,
      sfdc_opportunity_snapshots_source.user_segment_geo_region_area_stamped                                        AS crm_opp_owner_sales_segment_geo_region_area_stamped,
      sfdc_opportunity_snapshots_source.user_business_unit_stamped                                                  AS crm_opp_owner_business_unit_stamped,
      sfdc_opportunity_snapshots_source.created_date::DATE                                                          AS created_date,
      sfdc_opportunity_snapshots_source.sales_accepted_date::DATE                                                   AS sales_accepted_date,
      sfdc_opportunity_snapshots_source.close_date::DATE                                                            AS close_date,
      sfdc_opportunity_snapshots_source.net_arr                                                                     AS raw_net_arr,
      {{ dbt_utils.generate_surrogate_key(['sfdc_opportunity_snapshots_source.opportunity_id','snapshot_dates.date_id'])}}   AS crm_opportunity_snapshot_id,
      snapshot_dates.date_id                                                                                        AS snapshot_id,
      snapshot_dates.date_actual                                                                                    AS snapshot_date,
      snapshot_dates.first_day_of_month                                                                             AS snapshot_month,
      snapshot_dates.fiscal_year                                                                                    AS snapshot_fiscal_year,
      snapshot_dates.fiscal_quarter_name_fy                                                                         AS snapshot_fiscal_quarter_name,
      snapshot_dates.first_day_of_fiscal_quarter                                                                    AS snapshot_fiscal_quarter_date,
      snapshot_dates.day_of_fiscal_quarter_normalised                                                               AS snapshot_day_of_fiscal_quarter_normalised,
      snapshot_dates.day_of_fiscal_year_normalised                                                                  AS snapshot_day_of_fiscal_year_normalised,
      snapshot_dates.last_day_of_fiscal_quarter                                                                     AS snapshot_last_day_of_fiscal_quarter,
      sfdc_account_snapshot.parent_crm_account_geo,
      sfdc_account_snapshot.crm_account_owner_sales_segment,
      sfdc_account_snapshot.crm_account_owner_geo,
      sfdc_account_snapshot.crm_account_owner_region,
      sfdc_account_snapshot.crm_account_owner_area,
      sfdc_account_snapshot.crm_account_owner_sales_segment_geo_region_area,
      account_owner.dim_crm_user_hierarchy_sk                                                                       AS dim_crm_user_hierarchy_account_user_sk,
      account_owner.user_role_name                                                                                  AS crm_account_owner_role,
      account_owner.user_role_level_1                                                                               AS crm_account_owner_role_level_1,
      account_owner.user_role_level_2                                                                               AS crm_account_owner_role_level_2,
      account_owner.user_role_level_3                                                                               AS crm_account_owner_role_level_3,
      account_owner.user_role_level_4                                                                               AS crm_account_owner_role_level_4,
      account_owner.user_role_level_5                                                                               AS crm_account_owner_role_level_5,
      account_owner.title                                                                                           AS crm_account_owner_title,
      fulfillment_partner.crm_account_name AS fulfillment_partner_account_name,
      fulfillment_partner.partner_track AS fulfillment_partner_partner_track,
      partner_account.crm_account_name AS partner_account_account_name,
      partner_account.partner_track AS partner_account_partner_track,
      sfdc_account_snapshot.is_jihu_account,
      sfdc_account_snapshot.dim_parent_crm_account_id,
      CASE
        WHEN sfdc_opportunity_snapshots_source.stage_name IN ('8-Closed Lost', 'Closed Lost', '9-Unqualified', 
                                                              'Closed Won', '10-Duplicate')
            THEN 0
        ELSE 1
      END                                                                                                         AS is_open,
      CASE
        WHEN sfdc_opportunity_snapshots_source.user_segment_stamped IS NULL
          OR is_open = 1
          THEN sfdc_account_snapshot.crm_account_owner_sales_segment
        ELSE sfdc_opportunity_snapshots_source.user_segment_stamped
      END                                                                                                         AS opportunity_owner_user_segment,
      sfdc_user_snapshot.user_role_name                                                                           AS opportunity_owner_role,
      sfdc_user_snapshot.user_role_level_1                                                                        AS crm_opp_owner_role_level_1,
      sfdc_user_snapshot.user_role_level_2                                                                        AS crm_opp_owner_role_level_2,
      sfdc_user_snapshot.user_role_level_3                                                                        AS crm_opp_owner_role_level_3,
      sfdc_user_snapshot.user_role_level_4                                                                        AS crm_opp_owner_role_level_4,
      sfdc_user_snapshot.user_role_level_5                                                                        AS crm_opp_owner_role_level_5,
      sfdc_user_snapshot.title                                                                                    AS opportunity_owner_title,
      sfdc_account_snapshot.crm_account_owner_role                                                                AS opportunity_account_owner_role,
      {{ dbt_utils.star(from=ref('sfdc_opportunity_snapshots_source'), except=["ACCOUNT_ID", "OPPORTUNITY_ID", "OWNER_ID", "PARENT_OPPORTUNITY_ID", "ORDER_TYPE_STAMPED",
                                                                               "IS_WON", "ORDER_TYPE", "OPPORTUNITY_TERM", "SALES_QUALIFIED_SOURCE", 
                                                                               "DBT_UPDATED_AT", "CREATED_DATE", "SALES_ACCEPTED_DATE", "CLOSE_DATE", 
                                                                               "NET_ARR", "DEAL_SIZE"],relation_alias="sfdc_opportunity_snapshots_source")}},
      0 AS is_live
    FROM sfdc_opportunity_snapshots_source
    INNER JOIN snapshot_dates
      ON sfdc_opportunity_snapshots_source.dbt_valid_from::DATE <= snapshot_dates.date_actual
        AND (sfdc_opportunity_snapshots_source.dbt_valid_to::DATE > snapshot_dates.date_actual OR sfdc_opportunity_snapshots_source.dbt_valid_to IS NULL)
    LEFT JOIN sfdc_account_snapshot AS fulfillment_partner
      ON sfdc_opportunity_snapshots_source.fulfillment_partner = fulfillment_partner.dim_crm_account_id
        AND snapshot_dates.date_id = fulfillment_partner.snapshot_id
    LEFT JOIN sfdc_account_snapshot AS partner_account
      ON sfdc_opportunity_snapshots_source.partner_account = partner_account.dim_crm_account_id
        AND snapshot_dates.date_id = partner_account.snapshot_id
    LEFT JOIN sfdc_account_snapshot
      ON sfdc_opportunity_snapshots_source.account_id = sfdc_account_snapshot.dim_crm_account_id
        AND snapshot_dates.date_id = sfdc_account_snapshot.snapshot_id
    LEFT JOIN sfdc_user_snapshot
      ON sfdc_opportunity_snapshots_source.owner_id = sfdc_user_snapshot.dim_crm_user_id
        AND snapshot_dates.date_id = sfdc_user_snapshot.snapshot_id
    LEFT JOIN sfdc_user_snapshot AS account_owner
      ON sfdc_account_snapshot.dim_crm_user_id = account_owner.dim_crm_user_id
        AND snapshot_dates.date_id = account_owner.snapshot_id
    WHERE sfdc_opportunity_snapshots_source.account_id IS NOT NULL
      AND sfdc_opportunity_snapshots_source.is_deleted = FALSE

), sfdc_opportunity_live AS (

    SELECT
      sfdc_opportunity_source.account_id                                                                    AS dim_crm_account_id,
      sfdc_opportunity_source.opportunity_id                                                                AS dim_crm_opportunity_id,
      sfdc_opportunity_source.owner_id                                                                      AS dim_crm_user_id,
      sfdc_account.dim_crm_user_id                                                                          AS dim_crm_account_user_id,
      sfdc_opportunity_source.parent_opportunity_id                                                         AS dim_parent_crm_opportunity_id,
      sfdc_opportunity_source.order_type_stamped                                                            AS order_type,
      sfdc_opportunity_source.opportunity_term                                                              AS opportunity_term_base,
      {{ sales_qualified_source_cleaning('sfdc_opportunity_source.sales_qualified_source') }}               AS sales_qualified_source,
      sfdc_opportunity_source.user_segment_stamped                                                          AS crm_opp_owner_sales_segment_stamped,
      sfdc_opportunity_source.user_geo_stamped                                                              AS crm_opp_owner_geo_stamped,
      sfdc_opportunity_source.user_region_stamped                                                           AS crm_opp_owner_region_stamped,
      sfdc_opportunity_source.user_area_stamped                                                             AS crm_opp_owner_area_stamped,
      sfdc_opportunity_source.user_segment_geo_region_area_stamped                                          AS crm_opp_owner_sales_segment_geo_region_area_stamped,
      sfdc_opportunity_source.user_business_unit_stamped                                                    AS crm_opp_owner_business_unit_stamped,
      sfdc_opportunity_source.created_date::DATE                                                            AS created_date,
      sfdc_opportunity_source.sales_accepted_date::DATE                                                     AS sales_accepted_date,
      sfdc_opportunity_source.close_date::DATE                                                              AS close_date,
      sfdc_opportunity_source.net_arr                                                                       AS raw_net_arr,
      {{ dbt_utils.generate_surrogate_key(['sfdc_opportunity_source.opportunity_id',"'99991231'"])}}        AS crm_opportunity_snapshot_id,
      '99991231'                                                                                            AS snapshot_id,
      live_date.date_actual                                                                                 AS snapshot_date,
      live_date.first_day_of_month                                                                          AS snapshot_month,
      live_date.fiscal_year                                                                                 AS snapshot_fiscal_year,
      live_date.fiscal_quarter_name_fy                                                                      AS snapshot_fiscal_quarter_name,
      live_date.first_day_of_fiscal_quarter                                                                 AS snapshot_fiscal_quarter_date,
      live_date.day_of_fiscal_quarter_normalised                                                            AS snapshot_day_of_fiscal_quarter_normalised,
      live_date.day_of_fiscal_year_normalised                                                               AS snapshot_day_of_fiscal_year_normalised,
      live_date.last_day_of_fiscal_quarter                                                                  AS snapshot_last_day_of_fiscal_quarter,
      sfdc_account.parent_crm_account_geo                                                                   AS parent_crm_account_geo,
      account_owner.dim_crm_user_hierarchy_sk                                                               AS dim_crm_user_hierarchy_account_user_sk,
      account_owner.crm_user_sales_segment                                                                  AS crm_account_owner_sales_segment,
      account_owner.crm_user_geo                                                                            AS crm_account_owner_geo,
      account_owner.crm_user_region                                                                         AS crm_account_owner_region,
      account_owner.crm_user_area                                                                           AS crm_account_owner_area,
      account_owner.crm_user_sales_segment_geo_region_area                                                  AS crm_account_owner_sales_segment_geo_region_area,
      account_owner.user_role_name                                                                          AS crm_account_owner_role,
      account_owner.user_role_level_1                                                                       AS crm_account_owner_role_level_1,
      account_owner.user_role_level_2                                                                       AS crm_account_owner_role_level_2,
      account_owner.user_role_level_3                                                                       AS crm_account_owner_role_level_3,
      account_owner.user_role_level_4                                                                       AS crm_account_owner_role_level_4,
      account_owner.user_role_level_5                                                                       AS crm_account_owner_role_level_5,
      account_owner.title                                                                                   AS crm_account_owner_title,
      fulfillment_partner.crm_account_name                                                                  AS fulfillment_partner_account_name,
      fulfillment_partner.partner_track                                                                     AS fulfillment_partner_partner_track,
      partner_account.crm_account_name                                                                      AS partner_account_account_name,
      partner_account.partner_track                                                                         AS partner_account_partner_track,
      sfdc_account.is_jihu_account,
      sfdc_account.dim_parent_crm_account_id                                                                AS dim_parent_crm_account_id,
      CASE
        WHEN sfdc_opportunity_source.stage_name IN ('8-Closed Lost', 'Closed Lost', '9-Unqualified', 
                                                    'Closed Won', '10-Duplicate')
            THEN 0
        ELSE 1
      END                                                                                                   AS is_open,
      CASE
        WHEN sfdc_opportunity_source.user_segment_stamped IS NULL
          OR is_open = 1
          THEN account_owner.crm_user_sales_segment
        ELSE sfdc_opportunity_source.user_segment_stamped
      END                                                                                                   AS opportunity_owner_user_segment,
      opportunity_owner.user_role_name                                                                      AS opportunity_owner_role,
      opportunity_owner.user_role_level_1                                                                   AS crm_opp_owner_role_level_1,
      opportunity_owner.user_role_level_2                                                                   AS crm_opp_owner_role_level_2,
      opportunity_owner.user_role_level_3                                                                   AS crm_opp_owner_role_level_3,
      opportunity_owner.user_role_level_4                                                                   AS crm_opp_owner_role_level_4,
      opportunity_owner.user_role_level_5                                                                   AS crm_opp_owner_role_level_5,
      opportunity_owner.title                                                                               AS opportunity_owner_title,
      sfdc_account.crm_account_owner_role                                                                   AS opportunity_account_owner_role,
      {{ dbt_utils.star(from=ref('sfdc_opportunity_source'), except=["ACCOUNT_ID", "OPPORTUNITY_ID", "OWNER_ID", "PARENT_OPPORTUNITY_ID", "ORDER_TYPE_STAMPED", "IS_WON", 
                                                                     "ORDER_TYPE", "OPPORTUNITY_TERM","SALES_QUALIFIED_SOURCE", "DBT_UPDATED_AT", 
                                                                     "CREATED_DATE", "SALES_ACCEPTED_DATE", "CLOSE_DATE", "NET_ARR", "DEAL_SIZE"],relation_alias="sfdc_opportunity_source")}},
      NULL                                                                                                  AS dbt_scd_id,
      CURRENT_DATE()                                                                                        AS dbt_valid_from,
      CURRENT_DATE()                                                                                        AS dbt_valid_to,
      1                                                                                                     AS is_live
    FROM sfdc_opportunity_source
    LEFT JOIN live_date
      ON CURRENT_DATE() = live_date.date_actual
    LEFT JOIN sfdc_account AS fulfillment_partner
      ON sfdc_opportunity_source.fulfillment_partner = fulfillment_partner.dim_crm_account_id
    LEFT JOIN sfdc_account AS partner_account
      ON sfdc_opportunity_source.partner_account = partner_account.dim_crm_account_id
    LEFT JOIN sfdc_account
      ON sfdc_opportunity_source.account_id= sfdc_account.dim_crm_account_id
    LEFT JOIN sfdc_user AS account_owner
      ON sfdc_account.dim_crm_user_id = account_owner.dim_crm_user_id
    LEFT JOIN sfdc_user AS opportunity_owner
      ON sfdc_opportunity_source.owner_id = opportunity_owner.dim_crm_user_id
    WHERE sfdc_opportunity_source.account_id IS NOT NULL
      AND sfdc_opportunity_source.is_deleted = FALSE

), sfdc_opportunity AS (

    SELECT *
    FROM sfdc_opportunity_snapshot

    UNION ALL 

    SELECT * 
    FROM sfdc_opportunity_live

), final AS (

    SELECT * 
    FROM sfdc_opportunity

)


{{ dbt_audit(
    cte_ref="final",
    created_by="@michellecooper",
    updated_by="@chrissharp",
    created_date="2024-10-14",
    updated_date="2024-10-14"
) }}