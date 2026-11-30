-- 8926 rows, but how many real deliveries?
use schema food_delivery_db.bronze;

-- same order shows up many times, only created_at changes
select order_id, count(*) as copies, count(distinct created_at) as created_times
from raw_deliveries
group by order_id
order by copies desc
limit 10;

-- ignore created_at and count again
select count(*) as real_deliveries
from (select distinct * exclude created_at from raw_deliveries);
