with date_spine as (

	{{ dbt_utils.date_spine(
	    start_date="to_date('11/01/2009', 'mm/dd/yyyy')",
	    datepart="day",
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
       date_trunc('week', date_day) as first_day_of_week,
        week(date_day) as week_of_year,
        DATE_PART(day, date_day) as day_of_month,
        row_number() OVER (PARTITION BY year_actual, quarter_actual ORDER BY date_day) as day_of_quarter,
        row_number() OVER (PARTITION BY year_actual ORDER BY date_day) as day_of_year,
        CASE WHEN month_actual < 2
              THEN year_actual
             ELSE (year_actual+1) END as fiscal_year,
       CASE WHEN month_actual < 2 THEN '1'
            WHEN month_actual < 5 THEN '2'
            WHEN month_actual < 8 THEN '3'
            WHEN month_actual < 11 THEN '4'
            ELSE '1' END as fiscal_quarter,
        row_number() OVER (PARTITION BY fiscal_year, fiscal_quarter ORDER BY date_day) as day_of_fiscal_quarter,
        row_number() OVER (PARTITION BY fiscal_year ORDER BY date_day) as day_of_fiscal_year,
		decode(extract('month',date_day),
		           1, 'January',
		           2, 'February',
		           3, 'March',
		           4, 'April',
		           5, 'May',
		           6, 'June',
		           7, 'July',
		           8, 'August',
		           9, 'September',
		           10, 'October',
		           11, 'November',
		           12, 'December') as month_name,
		FIRST_VALUE(date_day) OVER (PARTITION BY year_actual, month_actual ORDER BY date_day) AS first_day_of_month,
		LAST_VALUE(date_day) OVER (PARTITION BY year_actual, month_actual ORDER BY date_day) AS last_day_of_month,
		FIRST_VALUE(date_day) OVER (PARTITION BY year_actual ORDER BY date_day) AS first_day_of_year,
		LAST_VALUE(date_day) OVER (PARTITION BY year_actual ORDER BY date_day) AS last_day_of_year,
		FIRST_VALUE(date_day) OVER (PARTITION BY year_actual, quarter_actual ORDER BY date_day) AS first_day_of_quarter,
		LAST_VALUE(date_day) OVER (PARTITION BY year_actual, quarter_actual ORDER BY date_day) AS last_day_of_quarter,

		FIRST_VALUE(date_day) OVER (PARTITION BY fiscal_year, fiscal_quarter ORDER BY date_day) AS first_day_of_fiscal_quarter,
		LAST_VALUE(date_day) OVER (PARTITION BY fiscal_year, fiscal_quarter ORDER BY date_day) AS last_day_of_fiscal_quarter,
		FIRST_VALUE(date_day) OVER (PARTITION BY fiscal_year ORDER BY date_day) AS first_day_of_fiscal_year,
		LAST_VALUE(date_day) OVER (PARTITION BY fiscal_year ORDER BY date_day) AS last_day_of_fiscal_year,

		row_number() OVER (PARTITION BY fiscal_year, first_day_of_week ORDER BY date_day) AS  week_of_fiscal_year,
		row_number() OVER (PARTITION BY fiscal_year, month_actual ORDER BY date_day) AS  fy_month_number,

		LAST_VALUE(date_day) OVER (PARTITION BY fiscal_year, first_day_of_week ORDER BY date_day) AS last_day_of_week,

		decode(extract(quarter,date_day),
		           1, 'Q1',
		           2, 'Q2',
		           3, 'Q3',
		           4, 'Q4') as quarter_name,

		decode(fiscal_quarter,
		           1, 'Q1',
		           2, 'Q2',
		           3, 'Q3',
		           4, 'Q4') as fiscal_quarter_name
FROM date_spine

	


--week of month


