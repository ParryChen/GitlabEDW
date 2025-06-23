{{ simple_cte([
    ('mart_crm_person', 'mart_crm_person'),
    ('sheetload_persona_mapping_keywords_source', 'sheetload_persona_mapping_keywords_source')

]) }}


, person_base AS (

    SELECT DISTINCT
        mart_crm_person.dim_crm_person_id,
        mart_crm_person.title,
        sheetload_persona_mapping_keywords_source.title_group
    FROM mart_crm_person
    LEFT JOIN sheetload_persona_mapping_keywords_source
        ON CONTAINS(mart_crm_person.title,sheetload_persona_mapping_keywords_source.title_keyword)

), title_matches AS (

    SELECT
        person_base.dim_crm_person_id,
        LOWER(person_base.title) AS lower_title,
        IFF(person_base.title_group = 'security_titles',TRUE,FALSE) AS security_match,
        IFF(person_base.title_group = 'short_c_level_titles',TRUE,FALSE) AS short_c_level_match,
        IFF(person_base.title_group = 'exact_c_level_titles',TRUE,FALSE) AS exact_c_level_match,
        IFF(person_base.title_group = 'c_level_titles',TRUE,FALSE) AS c_level_match,
        IFF(person_base.title_group = 'upper_management_titles',TRUE,FALSE) AS mgmt_match,
        IFF(person_base.title_group = 'release_change_mgmt_titles',TRUE,FALSE) AS release_match,
        IFF(person_base.title_group = 'edu_titles',TRUE,FALSE) AS edu_match,
        IFF(person_base.title_group = 'program_mgmt_titles',TRUE,FALSE) AS program_match,
        IFF(person_base.title_group = 'sales_exclusions',TRUE,FALSE) AS sales_exclusion,
        IFF(person_base.title_group = 'ic_developer_titles',TRUE,FALSE) AS ic_dev_match,
        IFF(person_base.title_group = 'non_dev_back_office_titles',TRUE,FALSE) AS non_dev_back_office_match,
        IFF(person_base.title_group = 'platform_ops_titles',TRUE,FALSE) AS platform_ops_match,
        IFF(person_base.title_group = 'not_enough_info_titles',TRUE,FALSE) AS not_enough_info_match
    FROM person_base   

), priority_scored AS (

    SELECT 
        dim_crm_person_id,
        lower_title,
        security_match,
        c_level_match,
        short_c_level_match,
        exact_c_level_match,
        mgmt_match,
        release_match,
        edu_match,
        program_match,
        ic_dev_match,
        non_dev_back_office_match,
        platform_ops_match,
        not_enough_info_match,
        sales_exclusion,
        CASE 
            WHEN security_match = TRUE 
                AND mgmt_match IS NOT NULL 
                THEN 1
            WHEN (c_level_match = TRUE 
                OR short_c_level_match = TRUE 
                OR exact_c_level_match = TRUE) 
                AND NOT CONTAINS(lower_title, 'vice') 
                THEN 2
            WHEN security_match = TRUE 
                THEN 3
            WHEN release_match = TRUE 
                AND mgmt_match = TRUE 
                THEN 4
            WHEN release_match = TRUE 
                THEN 5
            WHEN program_match = TRUE 
                AND mgmt_match = TRUE 
                AND sales_exclusion != TRUE 
                THEN 6
            WHEN program_match = TRUE 
                AND sales_exclusion != TRUE 
                THEN 7
            WHEN platform_ops_match = TRUE 
                AND mgmt_match = TRUE 
                AND sales_exclusion != TRUE 
                THEN 8
            WHEN platform_ops_match = TRUE 
                AND sales_exclusion != TRUE 
                THEN 9
            WHEN mgmt_match = TRUE 
                THEN 10
            WHEN edu_match = TRUE 
                THEN 11
            WHEN non_dev_back_office_match = TRUE 
                THEN 12
            WHEN ic_dev_match = TRUE 
                AND sales_exclusion != TRUE 
                THEN 13
            WHEN not_enough_info_match = TRUE 
                THEN 14
            ELSE 15 
        END AS priority_score
    FROM title_matches

), caegorized_personas AS (

    SELECT 
        dim_crm_person_id,
        lower_title,
        security_match,
        c_level_match,
        short_c_level_match,
        exact_c_level_match,
        mgmt_match,
        release_match,
        edu_match,
        program_match,
        ic_dev_match,
        non_dev_back_office_match,
        platform_ops_match,
        not_enough_info_match,
        sales_exclusion,
        priority_score,
        CASE priority_score
            WHEN 1 
                THEN 'Info Security Management'
            WHEN 2 
                THEN 'C Level'
            WHEN 3 
                THEN 'Info Security'
            WHEN 4 
                THEN 'Release & Change Mgmt - Management'
            WHEN 5 
                THEN 'Release & Change Mgmt'
            WHEN 6 
                THEN 'Program Management - Management'
            WHEN 7 
                THEN 'Program Management'
            WHEN 8 
                THEN 'Platform / Ops / Infrastructure Engineering - Management'
            WHEN 9 
                THEN 'Platform / Ops / Infrastructure Engineering'
            WHEN 10 
                THEN 'Upper Management'
            WHEN 11 
                THEN 'Education'
            WHEN 12 
                THEN 'Non-Development Back Office'
            WHEN 13 
                THEN 'IC Developer'
            WHEN 14 
                THEN 'Not Enough Info'
            ELSE 'Uncategorized'
        END AS persona_category,
        ROW_NUMBER() OVER (PARTITION BY dim_crm_person_id ORDER BY priority_score ASC) AS priority_rank
  FROM priority_scored
  QUALIFY priority_rank = 1

), final AS (

    SELECT
        dim_crm_person_id,
        persona_category,
        lower_title,
        security_match,
        c_level_match,
        short_c_level_match,
        exact_c_level_match,
        mgmt_match,
        release_match,
        edu_match,
        program_match,
        ic_dev_match,
        non_dev_back_office_match,
        platform_ops_match,
        not_enough_info_match,
        sales_exclusion
    FROM caegorized_personas

)

SELECT *
FROM final