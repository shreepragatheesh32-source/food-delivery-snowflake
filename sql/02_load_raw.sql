-- load the raw delivery file
use schema food_delivery_db.bronze;

create file format if not exists csv_format
type = csv
skip_header = 1
field_optionally_enclosed_by = '"'
empty_field_as_null = true;

create stage if not exists landing
file_format = (format_name = csv_format);

-- keep everything as text for now
create table if not exists raw_deliveries (created_at string, order_id string, run_id string, fleet_name string, team_name string, driver_name string,
assigned_time string, started_time string, store_checkin string, store_checkout string, scheduled_at string,
customer_checkin string, customer_checkout string, no_earlier_than string, no_later_than string,
first_promise_earliest string, first_promise_latest string, route_title string, service_plan string, tag string, status string,
reason_list string, other_text string, failed_attempts string, task_rating string, day_of_week string, duration_min string);

show tables;
