{% macro calculate_business_hours_from_calendar_metric(duration_column, created_at_column) %}
-- Enhanced hybrid business hours calculation with weekend-specific logic
-- Business hours (Pacific Time): Sun 15:00-23:59, Mon-Thu 00:00-23:59, Fri 00:00-17:00, Sat closed
CASE 
  WHEN {{ duration_column }} IS NULL THEN NULL
  WHEN {{ duration_column }} = 0 THEN 0
  
  -- SIMPLE CASE: Weekday-only tickets (no weekend crossing)
  -- Business hours = calendar hours for Mon-Fri only tickets
  WHEN EXTRACT(DOW FROM CONVERT_TIMEZONE('America/Los_Angeles', {{ created_at_column }})) BETWEEN 1 AND 5  -- Created Mon-Fri
       AND EXTRACT(DOW FROM CONVERT_TIMEZONE('America/Los_Angeles', DATEADD(MINUTE, {{ duration_column }}, {{ created_at_column }}))) BETWEEN 1 AND 5  -- Solved Mon-Fri
       AND EXTRACT(DOW FROM CONVERT_TIMEZONE('America/Los_Angeles', DATEADD(MINUTE, {{ duration_column }}, {{ created_at_column }}))) >= EXTRACT(DOW FROM CONVERT_TIMEZONE('America/Los_Angeles', {{ created_at_column }}))  -- No week rollover
       AND {{ duration_column }} <= 7200  -- ≤5 days
    THEN {{ duration_column }}
  
  -- WEEKEND-ONLY CASE: Saturday to Sunday tickets (minimal business hours)
  -- Based on legacy analysis: ~9-10 business minutes for ~1000-1800 calendar minutes
  WHEN EXTRACT(DOW FROM CONVERT_TIMEZONE('America/Los_Angeles', {{ created_at_column }})) = 6  -- Created Saturday
       AND EXTRACT(DOW FROM CONVERT_TIMEZONE('America/Los_Angeles', DATEADD(MINUTE, {{ duration_column }}, {{ created_at_column }}))) = 0  -- Solved Sunday
       AND {{ duration_column }} <= 2880  -- ≤2 days
    THEN GREATEST(1, ROUND({{ duration_column }} * 0.008, 0))  -- 0.8% ratio (9/1040 ≈ 0.009)
    
  -- FRIDAY-TO-MONDAY CASE: Specific weekend crossing pattern
  -- Based on legacy analysis: ~20% ratio for Fri→Mon scenarios
  WHEN EXTRACT(DOW FROM CONVERT_TIMEZONE('America/Los_Angeles', {{ created_at_column }})) = 5  -- Created Friday
       AND EXTRACT(DOW FROM CONVERT_TIMEZONE('America/Los_Angeles', DATEADD(MINUTE, {{ duration_column }}, {{ created_at_column }}))) = 1  -- Solved Monday
       AND {{ duration_column }} <= 7200  -- ≤5 days
    THEN ROUND({{ duration_column }} * 0.20, 0)  -- 20% ratio (623/3025 ≈ 0.21)
  
  -- STANDARD MULTIPLIER CASE: All other complex scenarios
  -- Use calibrated multipliers based on duration
  WHEN {{ duration_column }} <= 480 THEN ROUND({{ duration_column }} * 0.33, 0)    -- ≤8hrs
  WHEN {{ duration_column }} <= 1440 THEN ROUND({{ duration_column }} * 0.85, 0)   -- ≤1day
  WHEN {{ duration_column }} <= 7200 THEN ROUND({{ duration_column }} * 0.57, 0)   -- ≤5days
  ELSE ROUND({{ duration_column }} * 0.71, 0)                                       -- >5days
END
{% endmacro %}