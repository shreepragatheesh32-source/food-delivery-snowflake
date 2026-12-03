-- three roles: one loads files, one builds the tables, one can only read the results
use role accountadmin;

create role if not exists loader_role;
create role if not exists transformer_role;
create role if not exists reporter_role;

-- custom roles should sit under sysadmin
grant role loader_role to role sysadmin;
grant role transformer_role to role sysadmin;
grant role reporter_role to role sysadmin;

grant usage on warehouse food_delivery_wh to role loader_role;
grant usage on warehouse food_delivery_wh to role transformer_role;
grant usage on warehouse food_delivery_wh to role reporter_role;

grant usage on database food_delivery_db to role loader_role;
grant usage on database food_delivery_db to role transformer_role;
grant usage on database food_delivery_db to role reporter_role;

-- loader owns the bronze objects and nothing else
grant usage on schema food_delivery_db.bronze to role loader_role;
grant ownership on table food_delivery_db.bronze.raw_deliveries to role loader_role copy current grants;
grant ownership on stage food_delivery_db.bronze.landing to role loader_role copy current grants;
grant ownership on file format food_delivery_db.bronze.csv_format to role loader_role copy current grants;

-- transformer reads bronze and owns everything in silver and gold
grant usage, create stream on schema food_delivery_db.bronze to role transformer_role;
grant select on table food_delivery_db.bronze.raw_deliveries to role transformer_role;
grant usage, create table on schema food_delivery_db.silver to role transformer_role;
grant usage, create table, create task on schema food_delivery_db.gold to role transformer_role;
grant ownership on all tables in schema food_delivery_db.silver to role transformer_role copy current grants;
grant ownership on all tables in schema food_delivery_db.gold to role transformer_role copy current grants;
-- revoke first, otherwise this fails the second time the file is run
revoke ownership on future tables in schema food_delivery_db.silver from role transformer_role;
revoke ownership on future tables in schema food_delivery_db.gold from role transformer_role;
grant ownership on future tables in schema food_delivery_db.silver to role transformer_role;
grant ownership on future tables in schema food_delivery_db.gold to role transformer_role;
grant execute task on account to role transformer_role;

-- reporter can only read gold
grant usage on schema food_delivery_db.gold to role reporter_role;
grant select on all tables in schema food_delivery_db.gold to role reporter_role;
grant select on future tables in schema food_delivery_db.gold to role reporter_role;

-- masking policies need enterprise edition, this account is standard, so no masking on driver names.
-- the names are already DRV_01 style labels from the anonymize script anyway.

-- test as the reporter: gold works, silver should say it doesn't exist or isn't authorised
-- (secondary roles off, or my admin role would still count)
-- afterwards switch back with: use role accountadmin; use secondary roles all;
use role reporter_role;
use secondary roles none;
select count(*) as fact_rows from food_delivery_db.gold.fact_deliveries;
