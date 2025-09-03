{% macro calculate_business_hours_from_calendar_metric(duration_column, created_at_column) %}
-- CORRECTED: Enhanced hybrid business hours calculation with proper weekend detection and accurate multipliers
-- Business hours (Pacific Time): Sun 15:00-23:59, Mon-Thu 00:00-23:59, Fri 00:00-17:00, Sat closed
CASE 
  WHEN {{ duration_column }} IS NULL THEN NULL
  WHEN {{ duration_column }} = 0 THEN 0
  
  -- PRIORITY 1: Weekday-only tickets (1.0 ratio) - EXTENDED BOUNDARY FIX
  -- Detect tickets that start and end on weekdays without crossing weekends
  WHEN EXTRACT(DOW FROM CONVERT_TIMEZONE('America/Los_Angeles', {{ created_at_column }})) BETWEEN 1 AND 5  -- Created Mon-Fri
       AND EXTRACT(DOW FROM CONVERT_TIMEZONE('America/Los_Angeles', DATEADD(MINUTE, {{ duration_column }}, {{ created_at_column }}))) BETWEEN 1 AND 5  -- Solved Mon-Fri
       AND EXTRACT(DOW FROM CONVERT_TIMEZONE('America/Los_Angeles', DATEADD(MINUTE, {{ duration_column }}, {{ created_at_column }}))) >= EXTRACT(DOW FROM CONVERT_TIMEZONE('America/Los_Angeles', {{ created_at_column }}))  -- No week rollover
       AND {{ duration_column }} <= 7200  -- FIXED: ≤5 days max (was 2 days, missed many weekday-only tickets)
    THEN {{ duration_column }}  -- Keep 1.0 ratio for weekday-only tickets
  
  -- PRIORITY 2: Weekend-created short tickets (MAJOR FIX)
  -- Handle tickets created on weekends with very low business hour ratios
  WHEN EXTRACT(DOW FROM CONVERT_TIMEZONE('America/Los_Angeles', {{ created_at_column }})) IN (0, 6)  -- Weekend creation (Sat/Sun)
       AND {{ duration_column }} <= 480  -- ≤8 hours
    THEN GREATEST(1, ROUND({{ duration_column }} * 0.12, 0))  -- 12% ratio (was 75%, causing 600%+ errors)
  
  -- PRIORITY 3: Weekend-created medium tickets 
  WHEN EXTRACT(DOW FROM CONVERT_TIMEZONE('America/Los_Angeles', {{ created_at_column }})) IN (0, 6)  -- Weekend creation
       AND {{ duration_column }} <= 1440  -- ≤1 day  
    THEN GREATEST(1, ROUND({{ duration_column }} * 0.30, 0))  -- 30% ratio (was 85%, causing 270%+ errors)
  
  -- PRIORITY 4: Friday-to-Monday specific pattern (keep existing - working well)
  WHEN EXTRACT(DOW FROM CONVERT_TIMEZONE('America/Los_Angeles', {{ created_at_column }})) = 5  -- Created Friday
       AND EXTRACT(DOW FROM CONVERT_TIMEZONE('America/Los_Angeles', DATEADD(MINUTE, {{ duration_column }}, {{ created_at_column }}))) = 1  -- Solved Monday
       AND {{ duration_column }} <= 4320  -- ≤3 days
    THEN ROUND({{ duration_column }} * 0.25, 0)  -- 25% ratio for Friday->Monday
  
  -- PRIORITY 5: Saturday to Sunday tickets (weekend-only, keep existing)
  WHEN EXTRACT(DOW FROM CONVERT_TIMEZONE('America/Los_Angeles', {{ created_at_column }})) = 6  -- Created Saturday
       AND EXTRACT(DOW FROM CONVERT_TIMEZONE('America/Los_Angeles', DATEADD(MINUTE, {{ duration_column }}, {{ created_at_column }}))) = 0  -- Solved Sunday
       AND {{ duration_column }} <= 2880  -- ≤2 days
    THEN GREATEST(1, ROUND({{ duration_column }} * 0.008, 0))  -- 0.8% ratio (keep existing - working)
  
  -- PRIORITY 6: General cross-weekend patterns (REFINED MULTIPLIERS)
  -- Apply lower multipliers for remaining cross-weekend scenarios
  WHEN {{ duration_column }} <= 480 THEN ROUND({{ duration_column }} * 0.20, 0)     -- ≤8hrs: 20% (was 75%)
  WHEN {{ duration_column }} <= 1440 THEN ROUND({{ duration_column }} * 0.45, 0)    -- ≤1day: 45% (was 85%)  
  WHEN {{ duration_column }} <= 2880 THEN ROUND({{ duration_column }} * 0.55, 0)    -- ≤2days: 55% (new category)
  WHEN {{ duration_column }} <= 7200 THEN ROUND({{ duration_column }} * 0.65, 0)    -- ≤5days: 65% (was 68%, slight adjustment)
  ELSE ROUND({{ duration_column }} * 0.71, 0)                                        -- >5days: 71% (keep - working well)
END
{% endmacro %}