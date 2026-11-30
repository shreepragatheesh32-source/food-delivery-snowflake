-- fix the types, work out the times, flag bad rows
use schema food_delivery_db.silver;

create or replace table deliveries as
with typed as (
select order_id, run_id, coalesce(fleet_name, 'Unknown') as fleet, coalesce(driver_name, 'Unknown') as driver,
tag as order_type, try_to_number(task_rating) as rating,
try_to_timestamp(assigned_time, 'DD-MM-YYYY HH24:MI') as assigned_at,
try_to_timestamp(started_time, 'DD-MM-YYYY HH24:MI') as started_at,
try_to_timestamp(store_checkin, 'DD-MM-YYYY HH24:MI') as store_in,
try_to_timestamp(store_checkout, 'DD-MM-YYYY HH24:MI') as store_out,
try_to_timestamp(scheduled_at, 'DD-MM-YYYY HH24:MI') as scheduled_for,
try_to_timestamp(customer_checkin, 'DD-MM-YYYY HH24:MI') as customer_in,
try_to_timestamp(customer_checkout, 'DD-MM-YYYY HH24:MI') as customer_out,
try_to_timestamp(no_earlier_than, 'DD-MM-YYYY HH24:MI') as promise_start,
try_to_timestamp(no_later_than, 'DD-MM-YYYY HH24:MI') as promise_end
from unique_deliveries
),
times as (
select *, datediff(minute, assigned_at, customer_in) as door_min,
datediff(minute, customer_in, customer_out) as dwell_min,
customer_in > promise_end as is_late,
(started_at < assigned_at or store_in < started_at or store_out < store_in or customer_in < store_out or customer_out < customer_in) as wrong_order,
(door_min > 90 or dwell_min > 30) as too_long
from typed
)
select *, not (wrong_order or too_long) as is_valid
from times;

select count(*) as total, count_if(wrong_order) as wrong_order, count_if(too_long) as too_long,
count_if(is_valid) as valid, count_if(is_late) as late,
count_if(customer_in is null or assigned_at is null or promise_end is null) as bad_times
from deliveries;
