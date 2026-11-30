-- main numbers to compare with the dashboard
use schema food_delivery_db.gold;

select round(avg(door_min), 2) as avg_min, median(door_min) as median_min,
percentile_cont(0.9) within group (order by door_min) as p90_min,
round(100 * count_if(run_size > 1) / count(*), 2) as batched_pct,
round(avg(active_orders), 2) as avg_active, count(distinct driver_key) as drivers,
count_if(min_vs_promise between -5 and 0) as at_risk
from fact_deliveries
where is_valid;
