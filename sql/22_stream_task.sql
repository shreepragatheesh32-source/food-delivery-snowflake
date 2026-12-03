-- only pick up rows that are new in bronze, instead of rebuilding from the whole file
use role loader_role;
alter table food_delivery_db.bronze.raw_deliveries set change_tracking = true;

use role transformer_role;

create stream if not exists food_delivery_db.bronze.raw_changes
on table food_delivery_db.bronze.raw_deliveries
append_only = true;

-- runs every hour, but only when new rows came in (that check doesn't start the warehouse)
create or replace task food_delivery_db.gold.refresh_from_raw
warehouse = food_delivery_wh
schedule = '60 minute'
when system$stream_has_data('food_delivery_db.bronze.raw_changes')
as
execute immediate
$$
begin
  -- a new copy of a delivery we already have adds to its count, a new delivery gets a row
  merge into food_delivery_db.silver.unique_deliveries t
  using (
    select * exclude (created_at, metadata$action, metadata$isupdate, metadata$row_id),
    hash(* exclude (created_at, metadata$action, metadata$isupdate, metadata$row_id)) as row_hash,
    count(*) as copies
    from food_delivery_db.bronze.raw_changes
    group by all
  ) s
  on t.row_hash = s.row_hash
  when matched then update set t.copies = t.copies + s.copies
  when not matched then insert all by name;

  -- the rest is rebuilt, because run_size and active_orders depend on the other rows.
  -- fetch first so it runs the latest sql from github
  alter git repository food_delivery_db.public.project_repo fetch;
  execute immediate from @food_delivery_db.public.project_repo/branches/main/sql/06_clean_deliveries.sql;
  execute immediate from @food_delivery_db.public.project_repo/branches/main/sql/07_dim_tables.sql;
  execute immediate from @food_delivery_db.public.project_repo/branches/main/sql/08_fact_deliveries.sql;
  execute immediate from @food_delivery_db.public.project_repo/branches/main/sql/09_daily_kpi.sql;
  execute immediate from @food_delivery_db.public.project_repo/branches/main/sql/10_hourly_kpi.sql;
  execute immediate from @food_delivery_db.public.project_repo/branches/main/sql/11_promise_kpi.sql;
  execute immediate from @food_delivery_db.public.project_repo/branches/main/sql/12_driver_kpi.sql;
  execute immediate from @food_delivery_db.public.project_repo/branches/main/sql/13_fleet_kpi.sql;
  execute immediate from @food_delivery_db.public.project_repo/branches/main/sql/14_trip_size_kpi.sql;
  execute immediate from @food_delivery_db.public.project_repo/branches/main/sql/15_busy_kpi.sql;
  execute immediate from @food_delivery_db.public.project_repo/branches/main/sql/16_eta_kpi.sql;
  execute immediate from @food_delivery_db.public.project_repo/branches/main/sql/17_checks.sql;
end;
$$;

alter task food_delivery_db.gold.refresh_from_raw resume;

show tasks in schema food_delivery_db.gold;
