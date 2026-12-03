# Food delivery data project in Snowflake

Delivery data from a quick-service restaurant, loaded into Snowflake and turned into a small star schema and a set of KPI tables. It's all plain SQL. New raw rows are picked up by a stream and an hourly task, and every push to `main` redeploys the SQL through GitHub Actions.

The raw file has 8,926 rows, but only 937 of them are real deliveries. The rest are copies of the same records with a different `Created At`, so most of the early work is finding that out and cleaning it up.

The first version of this project is on Databricks ([food-delivery-lakehouse](https://github.com/shreepragatheesh32-source/food-delivery-lakehouse)). This is a simpler rebuild. The data was anonymized before it was uploaded, using the Python script in that repo.

## How it fits together

```
deliveries_anonymized.csv
   |  internal stage + COPY INTO
bronze   raw_deliveries          8,926 rows, everything as text
   |  group by all
   |  stream raw_changes -> hourly task (MERGE on a row hash)
silver   unique_deliveries       937 rows, with a count of copies
         deliveries              proper types, durations, bad-row flags
   |
gold     dim_driver, dim_fleet, dim_date
         fact_deliveries         one row per delivery
         8 KPI tables
         checks                  14 checks
```

## The SQL files

Run them in order. They are in [`sql/`](sql/).

| File | What it does |
|---|---|
| `01_setup` | Database and the three schemas |
| `02_load_raw` | File format, stage and raw table |
| `03_copy_raw` | Loads the CSV |
| `04_check_duplicates` | Works out how many rows are real |
| `05_remove_duplicates` | One row per delivery |
| `06_clean_deliveries` | Fixes types, works out times, flags bad rows |
| `07_dim_tables` | Driver, fleet and date tables |
| `08_fact_deliveries` | The fact table |
| `09` to `16` | One KPI table each: daily, hourly, promise, driver, fleet, trip size, busy, ETA |
| `17_checks` | Row counts that should match, saved as a table |
| `18_final_numbers` | Headline numbers to compare with the dashboard |
| `19_warehouse` | A small warehouse for this project and a resource monitor |
| `20_roles` | Loader, transformer and reporter roles and their grants |
| `21_git_repo` | Lets Snowflake read this repo's SQL files |
| `22_stream_task` | Stream on the raw table and the hourly task |
| `23_deploy_user` | Service user for GitHub Actions, key pair only |

`07_dim_tables` adds new drivers and fleets instead of rebuilding the tables, so their keys don't change between runs.

## Cleaning

Two kinds of rows get flagged and left out of the KPIs. They stay in the tables.

- 13 have timestamps in the wrong order, such as arriving at the customer before leaving the store.
- 3 have extreme times: over 90 minutes to the door, or over 30 minutes at the customer.

One row has both problems, so 15 are left out and 922 are used.

## What the data says

- On-time delivery went from 89.44% with a 15-minute promise to over 99% with 35 and 45 minutes. Average delivery time was about 20 minutes the whole way through (20.13, 20.11 and 19.39), so a longer promise explains it better than faster delivery does.
- 32 of the 36 late orders were on the 15-minute promise.
- 69% of deliveries are assigned between 5 and 8 PM. So are 29 of the 36 late ones.
- Single-order trips average 17.1 minutes. Trips with two orders average 19.6, and trips with three average 24.3.
- With no other order out, delivery takes 17.5 minutes on average. With five out, it's 23.5. Above that there are too few deliveries to say much.
- Only 43% of deliveries arrive within 5 minutes of the scheduled time.

The average is 19.66 minutes, the median is 18.5, and 90% of deliveries take 31 minutes or less. These match the Power BI dashboard from the Databricks version.

## New data

The first load is a full build from the CSV. After that, a stream (`raw_changes`) records new rows in the raw table, and the task `refresh_from_raw` checks it every hour. The check doesn't start the warehouse, so a quiet hour costs nothing.

When there are new rows, the task:

1. Merges them into `unique_deliveries` on a hash of every column except `created_at`. A new copy of a delivery adds to its `copies` count. A new delivery gets its own row.
2. Pulls the latest SQL from GitHub and runs files `06` to `17` from there, so the task and the repo can't drift apart.

Silver is incremental, but Gold is still rebuilt. `run_size` and `active_orders` depend on the other deliveries, so a new order can change rows that already exist. At this size, a rebuild is quicker than working out which rows changed.

It was tested with two rows: an extra copy of an existing delivery and a made-up new one. After one run there were 938 deliveries, `copies` added up to 8,928 raw rows, and all 14 checks passed. The two rows were then removed and everything rebuilt.

## Roles

| Role | Can do |
|---|---|
| `loader_role` | Owns the raw table, stage and file format in bronze |
| `transformer_role` | Reads bronze, owns everything in silver and gold, owns the stream and task |
| `reporter_role` | Read-only on gold, can't see silver or bronze |

All three sit under `SYSADMIN`. The task and the GitHub deploy run as `transformer_role`, not as an admin. `reporter_role` can query `fact_deliveries`, and gets "does not exist or not authorized" on silver.

Driver names aren't masked. Masking policies need Enterprise edition and this account is Standard. The names are already labels like `DRV_13` after anonymizing.

## Cost

- The project uses its own X-Small warehouse, `food_delivery_wh`. It suspends after 60 seconds idle and resumes when a query comes in.
- The resource monitor `food_delivery_monitor` allows 5 credits a month. It emails at 75%, stops new queries at 100% and cancels running ones at 110%.
- One task run, merge and rebuild included, took about 45 seconds.

## Deploying from GitHub

[`.github/workflows/deploy.yml`](.github/workflows/deploy.yml) runs on every push to `main` that changes `sql/`. It:

1. installs the Snowflake CLI
2. tells Snowflake to fetch the new commit
3. runs files `06` to `17` as `github_deployer`, which signs in with a key pair
4. fails the run if any row in `checks` doesn't match

It needs two repository secrets: `SNOWFLAKE_ACCOUNT` and `SNOWFLAKE_PRIVATE_KEY`.

The setup files (`01` to `05`, `19` to `23`) aren't part of the deploy. They create users, roles and integrations, so they're run once by an admin.

## Run it yourself

1. Make the anonymized CSV with `scripts/anonymize.py` from the Databricks repo. There's no data in this repo.
2. Run `01_setup` and `02_load_raw`.
3. In Snowsight, upload `deliveries_anonymized.csv` to the stage `FOOD_DELIVERY_DB.BRONZE.LANDING`.
4. Run `03` to `18` in number order. `17_checks` should show `PASS` and 14.
5. Run `19` to `22`. `21_git_repo` needs the repo to be public, or a secret for a private one.
6. For the GitHub deploy, create a key pair, put the public key in `23_deploy_user` and run it, then add the two secrets.

## What's missing

- Gold is rebuilt on every refresh, not merged.
- Deleted or changed raw rows aren't handled. The stream only records inserts.
- There are 8 KPI tables instead of 10, and 14 checks instead of 24. A failed check fails the GitHub deploy, but the hourly task still finishes.
- `dim_date` only has days with at least one delivery.
- There's no dashboard on top of this version. The Power BI report reads from Databricks.
