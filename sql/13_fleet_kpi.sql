-- compare the fleets
use schema food_delivery_db.gold;

create or replace table fleet_kpi as
select d.fleet, count(*) as deliveries, round(avg(f.door_min), 2) as avg_min, count_if(f.is_late) as late,
round(100 * (1 - late / deliveries), 2) as on_time_pct
from fact_deliveries f
join dim_fleet d on d.fleet_key = f.fleet_key
where f.is_valid
group by d.fleet;

select * from fleet_kpi order by fleet;
