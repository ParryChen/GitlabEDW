with date_spine as (

	{{ dbt_utils.date_spine(
	    datepart="day",
	    start_date="to_date('11/01/2009', 'mm/dd/yyyy')",
	    end_date="dateadd(year, 40, current_date)"
	   )
	}}

)

SELECT date_day,
		dayname(date_day) as day_name,
        DATE_PART(month, date_day) as month_actual,
        DATE_PART(year, date_day) as year_actual,
        DATE_PART(quarter, date_day) as quarter_actual,
       (DATE_PART(dayofweek, date_day)+1) as day_of_week,
        DATE_PART(day, date_day) as day_of_month,
        DATE_PART(dayofyear, date_day) as day_of_year,
        row_number() OVER (PARTITION BY year_actual, quarter_actual ORDER BY date_day) as day_of_quarter,
        row_number() OVER (PARTITION BY year_actual ORDER BY date_day) as day_of_year,
        CASE WHEN month_actual < 2
              THEN year_actual
             ELSE (year_actual+1) END as fiscal_year,
       CASE WHEN month_actual < 2
            THEN '1'
            WHEN month_actual < 5
            THEN '2'
            WHEN month_actual < 8
            THEN '3'
            WHEN month_actual < 11
            THEN '4'
            ELSE '1' END as fiscal_quarter,
         row_number() OVER (PARTITION BY fiscal_year, fiscal_quarter ORDER BY date_day) as day_of_fiscal_quarter,
        row_number() OVER (PARTITION BY fiscal_year ORDER BY date_day) as day_of_fiscal_year
FROM date_spine

	


