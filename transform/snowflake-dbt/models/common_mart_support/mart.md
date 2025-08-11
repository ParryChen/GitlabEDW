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

{% docs rpt_support_tickets_with_issues_by_product_category %}

This model categorizes support tickets by GitLab product areas based on linked GitLab issues and ticket content analysis. 
It identifies which product domains (Core DevOps, AI, Security, Platforms & Infrastructure, Monetization, and Other) are 
generating the most support volume by analyzing GitLab issue labels and matching text patterns in ticket subjects and descriptions. 
The model extracts GitLab issue references from support ticket tags, joins with issue metadata to get group/section labels, and 
connects to customer namespace data to include GitLab plan information.

Each ticket can be flagged for multiple product categories simultaneously, providing overlapping 
insights for cross-functional issues, and includes customer context like Salesforce account mapping.

{% enddocs %}
