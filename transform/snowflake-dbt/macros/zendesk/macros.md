{% docs support_sla_met %}
This macro implements the `CASE WHEN` logic for Support SLAs, as [documented in the handbook](https://about.gitlab.com/support/#gitlab-support-service-levels).
{% enddocs %}

{% docs calculate_business_hours %}

Calculates actual business hours between ticket creation and completion using Zendesk's specific business hours configuration in Pacific Time.

**Zendesk Business Hours (Pacific Time):**
- **Sunday**: 15:00-23:59 (9 hours)  
- **Monday-Thursday**: 00:00-23:59 (24 hours each)
- **Friday**: 00:00-17:00 (17 hours)
- **Saturday**: Closed (0 hours)

**Logic:**
1. Converts UTC timestamps to Pacific Time
2. Generates each day between creation and completion
3. Calculates business hours for each day based on day of week
4. Sums only the overlapping business hours between creation and completion times
5. Handles edge cases like same-day tickets, weekend-only tickets, etc.

**Parameters:**
- `duration_minutes`: The column containing duration in minutes
- `created_at_column`: The column containing ticket creation timestamp (UTC)

**Returns:** Actual business hours duration in minutes

**Accuracy:** This should match Zendesk's native business hours calculation exactly.

{% enddocs %}