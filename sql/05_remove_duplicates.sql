-- keep one row per delivery and remember how many copies there were
use schema food_delivery_db.silver;

create or replace table unique_deliveries as
select * exclude created_at, count(*) as copies
from food_delivery_db.bronze.raw_deliveries
group by all;

-- copies should add back up to 8926
select count(*) as deliveries, sum(copies) as raw_rows, min(copies) as min_copies, max(copies) as max_copies
from unique_deliveries;
