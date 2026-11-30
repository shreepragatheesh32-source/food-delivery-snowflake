# Food delivery data project in Snowflake

Delivery data from a quick-service restaurant, loaded into Snowflake and turned into a small star schema and a set of KPI tables. It's all plain SQL, run from Snowsight worksheets.

The raw file has 8,926 rows, but only 937 of them are real deliveries. The rest are copies of the same records with a different `Created At`, so most of the early work is finding that out and cleaning it up.

The first version of this project is on Databricks ([food-delivery-lakehouse](https://github.com/shreepragatheesh32-source/food-delivery-lakehouse)). This is a simpler rebuild. The data was anonymized before it was uploaded, using the Python script in that repo.

## How it fits together

```
deliveries_anonymized.csv
   |  internal stage + COPY INTO
bronze   raw_deliveries          8,926 rows, everything as text
   |  group by all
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

## Run it yourself

1. Make the anonymized CSV with `scripts/anonymize.py` from the Databricks repo. There's no data in this repo.
2. Run `01_setup` and `02_load_raw`.
3. In Snowsight, upload `deliveries_anonymized.csv` to the stage `FOOD_DELIVERY_DB.BRONZE.LANDING`.
4. Run the rest in number order. `17_checks` should show `PASS` and 14.

An X-Small warehouse is enough.

## What's missing

- It's a full rebuild each time. The Databricks version has a `MERGE` refresh and a daily job.
- There are 8 KPI tables instead of 10, and 14 checks instead of 24. A failed check shows `FAIL` but doesn't stop anything.
- `dim_date` only has days with at least one delivery.
- There's no dashboard on top of this version. The Power BI report reads from Databricks.
