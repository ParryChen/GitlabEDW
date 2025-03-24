{% docs test_fct_ping_instance_metric_monthly_basic_calculation %}

This unit test verifies the basic calculation functionality of the fct_ping_instance_metric_monthly model. It tests that the model correctly processes a single ping instance metric record with a 28-day time frame, ensuring that when a ping is marked as the last ping of the month, its metric value is properly captured in the monthly metric value. The test confirms that the model correctly identifies current pings and maintains the appropriate dimensional relationships.

{% enddocs %}

{% docs test_fct_ping_instance_metric_monthly_all_timeframe_calculation %}

This unit test validates the calculation of metrics with the 'all' time frame in the fct_ping_instance_metric_monthly model. It specifically tests the model's ability to calculate monthly differences for cumulative metrics by providing two consecutive monthly pings for the same installation. The test verifies that the model correctly calculates the monthly_metric_value as the difference between consecutive months (150 - 100 = 50) for the second month, while maintaining the raw metric value from each ping.

{% enddocs %}

{% docs test_fct_ping_instance_metric_monthly_filtering %}

This unit test checks the filtering logic of the fct_ping_instance_metric_monthly model. It provides three ping records for the same installation and metric path but with different conditions: a valid ping that is the last of the month, a ping that has timed out, and a ping with a null metric value. The test confirms that the model correctly filters out pings that have timed out or have null values, and only includes pings that are marked as the last ping of the month.

{% enddocs %}

{% docs test_fct_ping_instance_metric_monthly_incremental_logic %}

This unit test examines the incremental processing logic of the fct_ping_instance_metric_monthly model. It simulates an existing table with historical data and tests that the model correctly processes new records while maintaining the incremental nature of the calculations. The test verifies that the model can calculate the monthly metric values across multiple months (December, January, February) and correctly determine the monthly differences for metrics with the 'all' time frame, even when processing incrementally.

{% enddocs %}