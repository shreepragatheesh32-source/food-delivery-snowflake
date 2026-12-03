-- a small warehouse just for this project, so it can't run up a bill
use role accountadmin;

create warehouse if not exists food_delivery_wh
warehouse_size = xsmall
auto_suspend = 60
auto_resume = true
initially_suspended = true;

-- 5 credits a month: email at 75%, stop new queries at 100%, stop everything at 110%
create resource monitor if not exists food_delivery_monitor
with credit_quota = 5
frequency = monthly
start_timestamp = immediately
triggers on 75 percent do notify
on 100 percent do suspend
on 110 percent do suspend_immediate;

alter warehouse food_delivery_wh set resource_monitor = food_delivery_monitor;

show warehouses like 'food_delivery_wh';
