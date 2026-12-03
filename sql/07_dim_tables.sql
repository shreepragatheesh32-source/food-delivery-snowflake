-- dimension tables
use schema food_delivery_db.gold;

-- drivers and fleets keep their key between runs, new ones get the next number
create table if not exists dim_driver (driver_key int autoincrement start 1 increment 1 order, driver string);

insert into dim_driver (driver)
select distinct driver from food_delivery_db.silver.deliveries
where driver not in (select driver from dim_driver);

create table if not exists dim_fleet (fleet_key int autoincrement start 1 increment 1 order, fleet string);

insert into dim_fleet (fleet)
select distinct fleet from food_delivery_db.silver.deliveries
where fleet not in (select fleet from dim_fleet);

create or replace table dim_date as
select distinct assigned_at::date as full_date, dayname(full_date) as day_name, dayofweekiso(full_date) as day_number,
day_number >= 6 as is_weekend
from food_delivery_db.silver.deliveries;

select (select count(*) from dim_driver) as drivers, (select count(*) from dim_fleet) as fleets, (select count(*) from dim_date) as dates;
