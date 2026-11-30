-- which hours are the busiest
use schema food_delivery_db.gold;

create or replace table hourly_kpi as
select assigned_hour, iff(assigned_hour between 17 and 19, 'Dinner', 'Other') as day_part, count(*) as deliveries,
round(avg(door_min), 2) as avg_min, count_if(is_late) as late
from fact_deliveries
where is_valid
group by assigned_hour;

select day_part, sum(deliveries) as deliveries, round(100 * sum(deliveries) / sum(sum(deliveries)) over (), 2) as share_pct, sum(late) as late
from hourly_kpi
group by day_part;
