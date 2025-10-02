{% docs rpt_zendesk_tickets_issue_mr_tag_analysis %}

**Description:** Comprehensive analysis of Zendesk support tickets with linked GitLab issues and merge requests, providing detailed tag parsing and product categorization for support operations and product insights.

This report extends the existing issue tag analysis from `rpt_top_issues_by_arr` to include merge request tags and provides a unified view of support ticket relationships with GitLab development artifacts. The model enables analysis of support patterns, product area impact, and customer engagement across the development lifecycle.

**Data Grain:**
- dim_support_ticket_id (one row per support ticket)

**Key Features:**
- **Comprehensive Tag Parsing**: Extracts and categorizes tags from both GitLab issues and merge requests
- **Product Categorization**: Maps GitLab labels to product groups, sections, and categories
- **Customer Attribution**: Links tickets to customer accounts and ARR data
- **Time-based Analysis**: Supports historical trending and time-series analysis
- **Support Metrics**: Includes ticket resolution times, priority levels, and satisfaction scores

**Filters Applied to Model:**
- Include tickets from the last 365 days (configurable via `ticket_lookback_days` variable)
- Include only tickets with GitLab issue or merge request references
- Include only non-confidential issues and merge requests
- Include only active customer subscriptions for ARR attribution

**Business Logic in this Model:**

**Tag Parsing Logic:**
- **Issue Tags**: Extracts tags from GitLab issue labels using regex patterns for product groups, sections, and categories
- **Merge Request Tags**: Parses MR labels using similar logic to identify development areas and feature categories
- **Priority Mapping**: Maps GitLab priority labels to standardized priority levels
- **Type Classification**: Categorizes issues/MRs as bugs, features, maintenance, etc.

**Product Categorization:**
- **Product Group**: Extracted from labels like `group::verify`, `group::package`, etc.
- **Product Section**: Derived from group mappings (e.g., CI/CD section includes verify, package groups)
- **Product Category**: High-level categorization (Platform, DevOps, Security, etc.)
- **Stage Mapping**: Maps to GitLab development stages (Plan, Create, Verify, etc.)

**Customer Attribution:**
- Links tickets to customer accounts via organization mapping
- Calculates ARR attribution using active subscription data
- Includes customer segment information (Enterprise, Mid-Market, SMB)
- Tracks deployment type (Self-Managed, GitLab.com, Dedicated)

**Time-based Metrics:**
- **Resolution Time**: Time from ticket creation to resolution
- **First Response Time**: Time to first agent response
- **Customer Wait Time**: Total time customer waited for responses
- **Escalation Tracking**: Time to escalation and escalation reasons

**Data Sources:**
- `dim_support_ticket`: Core ticket information and metadata
- `prep_support_ticket_tags_and_flags`: Processed ticket tags and categorization
- `dim_issue`: GitLab issue details and labels
- `dim_merge_request`: GitLab merge request information and labels
- `mart_arr`: Customer ARR and subscription data
- `dim_crm_account`: Customer account information

**Intended Usage:**

This model enables several key use cases:

1. **Support Operations Analysis**:
   - Identify most impactful issues by customer ARR
   - Track resolution times by product area
   - Analyze support workload distribution

2. **Product Insights**:
   - Understand which product areas generate most support volume
   - Correlate development activity (MRs) with support tickets
   - Track feature adoption and pain points

3. **Customer Success**:
   - Monitor high-value customer support patterns
   - Identify at-risk accounts based on support volume
   - Track satisfaction trends by customer segment

4. **Engineering Prioritization**:
   - Rank issues by customer impact and ARR
   - Identify development areas needing attention
   - Correlate bug reports with merge request activity

**Tips for Use:**
- Use `ticket_created_date` for time-based filtering and trending analysis
- Filter by `is_confidential = FALSE` for external reporting
- Join with `mart_arr` using `dim_crm_account_id` and `arr_month` for revenue analysis
- Use `product_group_primary` for primary product area attribution
- Filter by `customer_segment` for segment-specific analysis

**Performance Considerations:**
- Model includes cluster key on `ticket_created_date` for time-based queries
- Use date filters in WHERE clauses for optimal performance
- Consider using `ticket_created_month` for monthly aggregations

**Other Comments:**
- This model complements existing support reporting by adding development artifact linkage
- Tag parsing logic is extensible and can be enhanced for new label patterns
- Model supports both historical analysis and real-time operational reporting
- Data freshness depends on underlying Zendesk and GitLab data pipeline schedules

{% enddocs %}