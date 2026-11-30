-- copy the csv into the raw table
use schema food_delivery_db.bronze;

list @landing;

copy into raw_deliveries
from @landing/deliveries_anonymized.csv;

select count(*) as total_rows from raw_deliveries;
