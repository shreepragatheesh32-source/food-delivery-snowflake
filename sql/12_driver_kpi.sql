-- how much does each driver do
use schema food_delivery_db.gold;

create or replace table driver_kpi as
select d.driver, count(*) as deliveries, round(avg(f.door_min), 2) as avg_min, count_if(f.is_late) as late,
round(100 * (1 - late / deliveries), 2) as on_time_pct
from fact_deliveries f
join dim_driver d on d.driver_key = f.driver_key
where f.is_valid
group by d.driver;

select * from driver_kpi order by deliveries desc;
