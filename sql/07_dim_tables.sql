-- dimension tables
use schema food_delivery_db.gold;

create or replace table dim_driver as
select row_number() over (order by driver) as driver_key, driver
from (select distinct driver from food_delivery_db.silver.deliveries);

create or replace table dim_fleet as
select row_number() over (order by fleet) as fleet_key, fleet
from (select distinct fleet from food_delivery_db.silver.deliveries);

create or replace table dim_date as
select distinct assigned_at::date as full_date, dayname(full_date) as day_name, dayofweekiso(full_date) as day_number,
day_number >= 6 as is_weekend
from food_delivery_db.silver.deliveries;

select (select count(*) from dim_driver) as drivers, (select count(*) from dim_fleet) as fleets, (select count(*) from dim_date) as dates;
