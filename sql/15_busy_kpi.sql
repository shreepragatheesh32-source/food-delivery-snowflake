-- does a busy store slow things down?
use schema food_delivery_db.gold;

create or replace table busy_kpi as
select active_orders, count(*) as deliveries, round(avg(door_min), 2) as avg_min, count_if(is_late) as late
from fact_deliveries
where is_valid
group by active_orders;

select * from busy_kpi order by active_orders;
