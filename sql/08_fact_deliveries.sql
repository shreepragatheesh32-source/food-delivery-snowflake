-- one row per delivery
use schema food_delivery_db.gold;

create or replace table fact_deliveries as
with base as (
select *, order_id || '-' || coalesce(run_id, 'no run') as delivery_key
from food_delivery_db.silver.deliveries
),
-- how many other orders were still out when this one was assigned
busy as (
select a.delivery_key, count(b.delivery_key) as active_orders
from base a
left join base b on b.is_valid and b.delivery_key <> a.delivery_key
and b.assigned_at <= a.assigned_at and b.customer_in > a.assigned_at
group by a.delivery_key
)
select b.delivery_key, b.order_id, b.run_id, b.assigned_at::date as full_date, d.driver_key, f.fleet_key, b.order_type,
hour(b.assigned_at) as assigned_hour,
iff(b.run_id is null, 1, count(*) over (partition by b.run_id)) as run_size,
busy.active_orders, b.assigned_at, b.customer_in, b.door_min, b.dwell_min,
datediff(minute, b.promise_start, b.promise_end) as promise_window,
datediff(minute, b.scheduled_for, b.customer_in) as eta_error,
datediff(minute, b.promise_end, b.customer_in) as min_vs_promise,
case when b.customer_in < b.promise_start then 'Early' when b.customer_in > b.promise_end then 'Late' else 'In Window' end as outcome,
b.is_late, b.rating, b.is_valid
from base b
join busy on busy.delivery_key = b.delivery_key
join dim_driver d on d.driver = b.driver
join dim_fleet f on f.fleet = b.fleet;

select count(*) as total, count(distinct delivery_key) as unique_keys, count_if(run_size > 1) as batched,
count_if(is_valid and outcome = 'Early') as early, count_if(is_valid and outcome = 'In Window') as in_window,
count_if(is_valid and outcome = 'Late') as late, round(avg(iff(is_valid, door_min, null)), 2) as avg_min,
round(avg(iff(is_valid, active_orders, null)), 2) as avg_active
from fact_deliveries;
