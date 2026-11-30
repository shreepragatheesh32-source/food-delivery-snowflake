-- do all the tables agree with each other?
use schema food_delivery_db.gold;

create or replace table checks as
with v as (select count(*) as n from fact_deliveries where is_valid)
select 'raw rows = copies' as check_name, (select count(*) from food_delivery_db.bronze.raw_deliveries) as actual, (select sum(copies) from food_delivery_db.silver.unique_deliveries) as expected
union all select 'silver = deduped', (select count(*) from food_delivery_db.silver.deliveries), (select count(*) from food_delivery_db.silver.unique_deliveries)
union all select 'fact = silver', (select count(*) from fact_deliveries), (select count(*) from food_delivery_db.silver.deliveries)
union all select 'keys are unique', (select count(distinct delivery_key) from fact_deliveries), (select count(*) from fact_deliveries)
union all select 'no missing dates', (select count(*) from fact_deliveries f join dim_date d on d.full_date = f.full_date), (select count(*) from fact_deliveries)
union all select 'valid door time is 1 to 90', (select count(*) from fact_deliveries where is_valid and door_min between 1 and 90), n from v
union all select 'daily_kpi', (select sum(deliveries) from daily_kpi), n from v
union all select 'hourly_kpi', (select sum(deliveries) from hourly_kpi), n from v
union all select 'promise_kpi', (select sum(deliveries) from promise_kpi), n from v
union all select 'driver_kpi', (select sum(deliveries) from driver_kpi), n from v
union all select 'fleet_kpi', (select sum(deliveries) from fleet_kpi), n from v
union all select 'trip_size_kpi', (select sum(deliveries) from trip_size_kpi), n from v
union all select 'busy_kpi', (select sum(deliveries) from busy_kpi), n from v
union all select 'eta_kpi', (select sum(deliveries) from eta_kpi), n from v;

select iff(actual = expected, 'PASS', 'FAIL') as result, count(*) as checks from checks group by result;
