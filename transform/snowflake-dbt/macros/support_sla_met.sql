
CASE
  -- Logic for urgent tickets with a 24/7 SLA of 30 minutes
  WHEN first_reply_time <= 30
      AND ticket_priority = 'urgent' THEN 'Met'
  -- Logic for high priority tickets with a 24/5 SLA of 4 hours or 240 minutes
  WHEN first_reply_time <= 240
      AND ticket_priority = 'high'  THEN 'Met'
  -- Logic for tickets submitted on a Friday after 8 pm. Minutes remaining in day +  minutes elapsed over the weekend (2880) + unused SLA minutes
  WHEN ticket_priority = 'high' AND day_of_week_submitted = 5
      AND hour_submitted >= 20
      AND first_reply_time <= minutes_before_day_end + 2880 + (240 - minutes_before_day_end)
      THEN 'Met'
  -- Logic for high priority tickets submitted over the weekend. Minutes elapsed over the weekend (2880) + allotted SLA minutes
  WHEN ticket_priority = 'high' AND day_of_week_submitted = 6 OR day_of_week_submitted = 0 AND first_reply_time <= 2880 + 240
      THEN 'Met'
  -- Logic for normal priority tickets with a 24/5 SLA of 8 hours or 480 minutes
  WHEN first_reply_time <= 480
      AND ticket_priority = 'normal' THEN 'Met'
  -- Logic for normal priority tickets submitted on a Friday after 4 pm. Minutes remaining in day +  minutes elapsed over the weekend (2880) + Unused SLA minutes
  WHEN ticket_priority = 'normal' AND day_of_week_submitted = 5 AND hour_submitted >= 16
      AND first_reply_time <= minutes_before_day_end + 2880 + (480 - minutes_before_day_end)
      THEN 'Met'
  -- Logic for normal priority tickets submitted over the weekend. Minutes elapsed over the weekend + allotted SLA minutes
  WHEN ticket_priority = 'normal' AND day_of_week_submitted = 6 OR day_of_week_submitted = 0 AND first_reply_time <= 2880 + 480
      THEN 'Met'
  -- Logic for low priority tickets with a 24/5 SLA of 24 hours or 1440 minutes
  WHEN first_reply_time <= 1440 AND ticket_priority = 'low' THEN 'Met'
  -- Logic for low priority tickets submitted on a Friday after 12am. Minutes remaining in day + minutes elapsed over the weekend (2880) + unused SLA minutes
  WHEN ticket_priority = 'low' AND day_of_week_submitted = 5 AND hour_submitted > 0
      AND first_reply_time <= minutes_before_day_end + 2880 + (1440 - minutes_before_day_end)
      THEN 'Met'
  -- Logic for low priority tickets submitted over the weekend. Minutes elapsed over the weekend (2880) + allotted SLA minutes
  WHEN ticket_priority = 'low' AND day_of_week_submitted = 6 OR day_of_week_submitted = 0 AND first_reply_time <= 2880 + 1440
      THEN 'Met'
  ELSE NULL
  END    
