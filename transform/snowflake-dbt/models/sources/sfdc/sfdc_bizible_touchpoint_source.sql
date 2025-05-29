WITH source AS (

  SELECT *
  FROM {{ source('salesforce', 'bizible_touchpoint') }}

), renamed AS (

    SELECT
      id                                      AS touchpoint_id,
      bizible2__bizible_person__c             AS bizible_person_id,

      -- sfdc object lookups
      bizible2__sf_campaign__c                AS campaign_id_raw,
      bizible2__contact__c                    AS bizible_contact,
      bizible2__account__c                    AS bizible_account,

      -- attribution counts
      bizible2__count_first_touch__c          AS bizible_count_first_touch,
      bizible2__count_lead_creation_touch__c  AS bizible_count_lead_creation_touch,
      bizible2__count_u_shaped__c             AS bizible_count_u_shaped,

      -- touchpoint info
      bizible2__touchpoint_date__c            AS bizible_touchpoint_date,
      bizible2__touchpoint_position__c        AS bizible_touchpoint_position,
      bizible2__touchpoint_source__c          AS bizible_touchpoint_source,
      source_type__c                          AS bizible_touchpoint_source_type,
      bizible2__touchpoint_type__c            AS bizible_touchpoint_type,
      bizible2__ad_campaign_name__c           AS bizible_ad_campaign_name,
      bizible2__ad_content__c                 AS bizible_ad_content,
      bizible2__ad_group_name__c              AS bizible_ad_group_name,
      bizible2__form_url__c                   AS bizible_form_url,
      bizible2__form_url_raw__c               AS bizible_form_url_raw,
      bizible2__landing_page__c               AS bizible_landing_page,
      bizible2__landing_page_raw__c           AS bizible_landing_page_raw,
      bizible2__marketing_channel__c          AS bizible_marketing_channel,
      bizible2__marketing_channel_path__c     AS bizible_marketing_channel_path,
      bizible2__medium__c                     AS bizible_medium,
      bizible2__referrer_page__c              AS bizible_referrer_page,
      bizible2__referrer_page_raw__c          AS bizible_referrer_page_raw,
      bizible2__sf_campaign__c                AS bizible_salesforce_campaign,
      NULL                                    AS utm_budget,
      NULL                                    AS utm_offersubtype,
      NULL                                    AS utm_offertype,
      NULL                                    AS utm_targetregion,
      NULL                                    AS utm_targetsubregion,
      NULL                                    AS utm_targetterritory,
      NULL                                    AS utm_usecase,
      CASE
        WHEN SPLIT_PART(SPLIT_PART(bizible_form_url_raw,'utm_content=',2),'&',1)IS null
          THEN SPLIT_PART(SPLIT_PART(bizible_landing_page_raw,'utm_content=',2),'&',1)
        ELSE SPLIT_PART(SPLIT_PART(bizible_form_url_raw,'utm_content=',2),'&',1)
      END AS utm_content,

      isdeleted                               AS is_deleted,
      createddate                             AS bizible_created_date

    FROM source
),

campaigns AS (
  SELECT
    id AS campaign_id,
    name AS campaign_name,
    ownerid
  FROM {{ source('salesforce', 'campaign') }}
  WHERE isdeleted = FALSE
),

-- Join touchpoints with campaign lookup
touchpoints_with_campaign AS (
  SELECT 
    renamed.*,
    -- 'Owned by Bizible'
    CASE WHEN campaigns.ownerid = '0054M000003VYp0QAG' THEN
      TRUE
      ELSE
      FALSE
    END AS owned_by_bizible,
    CASE WHEN owned_by_bizible THEN
      campaigns.campaign_id
    ELSE 
      renamed.campaign_id_raw
    END AS campaign_id,
    -- Flag to track if campaign was matched by name
    CASE WHEN owned_by_bizible THEN
     TRUE 
      ELSE
     FALSE 
    END AS campaign_matched_by_name
  FROM renamed
  LEFT JOIN campaigns
    ON owned_by_bizible
    AND renamed.bizible_ad_campaign_name = campaigns.campaign_name
)

SELECT 
  touchpoint_id,
  bizible_person_id,
  campaign_id,  -- This is now the coalesced value
  bizible_contact,
  bizible_account,
  bizible_count_first_touch,
  bizible_count_lead_creation_touch,
  bizible_count_u_shaped,
  bizible_touchpoint_date,
  bizible_touchpoint_position,
  bizible_touchpoint_source,
  bizible_touchpoint_source_type,
  bizible_touchpoint_type,
  bizible_ad_campaign_name,
  bizible_ad_content,
  bizible_ad_group_name,
  bizible_form_url,
  bizible_form_url_raw,
  bizible_landing_page,
  bizible_landing_page_raw,
  bizible_marketing_channel,
  bizible_marketing_channel_path,
  bizible_medium,
  bizible_referrer_page,
  bizible_referrer_page_raw,
  bizible_salesforce_campaign,
  utm_budget,
  utm_offersubtype,
  utm_offertype,
  utm_targetregion,
  utm_targetsubregion,
  utm_targetterritory,
  utm_usecase,
  utm_content,
  is_deleted,
  bizible_created_date,
  campaign_matched_by_name
FROM touchpoints_with_campaign
-- exclude records containing strings which cannot be parsed from the bizible_touchpoint lineage https://gitlab.com/gitlab-data/analytics/-/issues/18230 https://gitlab.com/gitlab-data/analytics/-/merge_requests/8744#note_1544239076
WHERE (bizible_form_url_raw LIKE 'http%' OR bizible_form_url_raw IS NULL)
  AND (bizible_landing_page_raw LIKE 'http%' OR bizible_landing_page_raw IS NULL)