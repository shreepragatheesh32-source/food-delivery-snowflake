-- how close was the scheduled time (minus means early)
use schema food_delivery_db.gold;

create or replace table eta_kpi as
select promise_window, count(*) as deliveries, round(avg(eta_error), 2) as avg_error,
round(avg(abs(eta_error)), 2) as avg_abs_error, count_if(abs(eta_error) <= 5) as within_5_min
from fact_deliveries
where is_valid
group by promise_window;

select count(*) as deliveries, round(avg(eta_error), 2) as avg_error, round(avg(abs(eta_error)), 2) as avg_abs_error,
round(100 * count_if(abs(eta_error) <= 5) / count(*), 2) as within_5_pct
from fact_deliveries
where is_valid;
