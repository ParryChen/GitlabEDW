{% docs rpt_issue_tag_product %}

**Purpose**: Extracts and analyzes GitLab issue and merge request tags from Zendesk support tickets, enriching them with product metadata to understand which GitLab features are most frequently mentioned in customer support interactions.

**Business Value**: 
- Identifies which GitLab issues/features generate the most customer support volume
- Provides product teams visibility into customer pain points and feature requests
- Enables prioritization of engineering work based on customer support impact
- Links customer support data with product development workflow

**Data Sources**:
- `dim_support_ticket` - Zendesk ticket data with tags
- `fct_support_ticket` - Support ticket facts and timestamps  
- `dim_issue` - GitLab issue metadata (title, state, severity, etc.)
- `mart_user_request` - Product categorization and metadata

**Key Transformations**:
1. **Tag Parsing**: Splits comma-separated ticket tags and filters for GitLab-related tags (gitlab-com, gitlab-org) containing issue or merge request references
2. **URL Construction**: Converts tag patterns like `gitlab-org_gitlab_issue_12345` or `gitlab-org_gitlab_mergerequest_456` into proper GitLab URLs (issues and merge requests have different URL patterns)
3. **Issue Matching**: Matches extracted issue/MR numbers from tags to actual GitLab issues by comparing the number at the end of the tag with the number at the end of the issue URL
4. **Product Enrichment**: Adds product group, stage, and category information from mart_user_request
5. **Deduplication**: Uses ROW_NUMBER() to handle cases where multiple issues match the same tag, keeping the most recently updated issue

**Output Schema**: One row per unique tag with associated issue metadata and ticket counts

Columns:
- `tag` - Original Zendesk tag (e.g., "gitlab-org_gitlab_issue_12345")
- `ticket_count` - Number of support tickets mentioning this tag
- `ticket_ids` - Comma-separated list of ticket IDs for traceability
- `issue_mr_number` - Extracted issue or merge request number
- `issue_id`, `issue_title`, `issue_url` - Core issue identifiers
- `issue_state`, `issue_type` - Issue status information
- `milestone_title`, `severity`, `priority`, `weight` - Planning and prioritization metadata
- `product_group`, `product_stage`, `product_category` - Product hierarchy for team-based analysis
- `issue_created_at`, `issue_closed_at`, `updated_at` - Issue lifecycle timestamps
- `rn` - Row number (always 1 in final output after deduplication)

**Key Metrics**:
- `ticket_count`: Number of support tickets mentioning this issue/MR
- `ticket_ids`: List of specific tickets for traceability
- `issue_state`, `severity`, `priority`: Issue metadata for filtering and prioritization analysis
- Product categorization fields (group/stage/category): Enable analysis by team, stage, or product area

**Filtering Options**:
This report supports optional date filtering on support tickets at the `ticket_tags_unnested` CTE level:
- `ticket_created_at` - Filter tickets by creation date
- `ticket_solved_at` - Filter tickets by resolution date

*Note: Date filters are currently commented out to provide a full historical view*

**Example Usage**:
```sql
-- Filter to tickets created in a specific week
WHERE fct_support_ticket.ticket_created_at BETWEEN '2025-09-21' AND '2025-09-27'

-- Or filter to tickets solved in a specific period  
WHERE fct_support_ticket.ticket_solved_at BETWEEN '2025-09-21' AND '2025-09-27'

{% enddocs %}

{% docs rpt_top_issues_by_arr %}

This report is at the issue grain and ranks issues in terms of the ARR represented by the accounts that mention those issues in Zendesk tickets.

The model identifies GitLab engineering issues (from gitlab-org projects) that are referenced in customer support tickets, 
then ranks them by the total ARR of customers who mentioned each issue. Only non-confidential issues are included in the final ranking.

Key filters applied:
- Only tickets from last 'ticket_lookback_days', (default 60) days
- Only tickets with gitlab-org issue tags
- Only active subscriptions for the current fiscal year
- Excludes confidential engineering issues

{% enddocs %}

{% docs rpt_tickets_per_engineer_per_timezone_interval %}

Support engineer workload metrics captured at 6 daily snapshot intervals across global regions.
Provides comprehensive tracking of ticket assignment patterns, workload distribution, and engineer
productivity with precise time-based analysis for support operations management.

## Snapshot Schedule (Daily)
- **MORNING_APAC**: 00:00 UTC
- **EVENING_AMER**: 04:00 UTC 
- **MORNING_EMEA**: 08:00 UTC
- **MORNING_AMER**: 12:00 UTC
- **EVENING_APAC**: 16:00 UTC
- **EVENING_EMEA**: 20:00 UTC

## Key Metrics Tracked
- **State Metrics**: Current workload composition (baseline + newly assigned = total active)
- **Activity Metrics**: Period-specific actions (assignments, closures, reassignments)
- **Breakdown Metrics**: Status, priority, and form categorization of active tickets

## Data Sources
- Assignment tracking via fct_support_ticket_field_history with IGNORE NULLS LAG functions
- Status changes and closure tracking from ticket field history audit trail
- Support engineer mapping from dim_support_user (GitLab email domains only)

{% enddocs %}
