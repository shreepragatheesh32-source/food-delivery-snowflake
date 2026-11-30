-- do bigger trips take longer?
use schema food_delivery_db.gold;

create or replace table trip_size_kpi as
select run_size, count(*) as deliveries, round(avg(door_min), 2) as avg_min, count_if(is_late) as late
from fact_deliveries
where is_valid
group by run_size;

select * from trip_size_kpi order by run_size;
