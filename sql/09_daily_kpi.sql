-- deliveries and on time rate per day
use schema food_delivery_db.gold;

create or replace table daily_kpi as
select d.full_date, d.day_name, count(*) as deliveries, count(distinct f.driver_key) as drivers,
round(avg(f.door_min), 2) as avg_min, count_if(f.is_late) as late,
round(100 * (1 - late / deliveries), 2) as on_time_pct
from fact_deliveries f
join dim_date d on d.full_date = f.full_date
where f.is_valid
group by d.full_date, d.day_name;

select count(*) as days, sum(deliveries) as deliveries, sum(late) as late, max(deliveries) as busiest from daily_kpi;
