-- did we get faster or was the promise just longer?
use schema food_delivery_db.gold;

create or replace table promise_kpi as
select promise_window, count(distinct full_date) as days, count(*) as deliveries, count_if(is_late) as late,
round(100 * (1 - late / deliveries), 2) as on_time_pct, round(avg(door_min), 2) as avg_min
from fact_deliveries
where is_valid
group by promise_window;

select * from promise_kpi order by promise_window;
