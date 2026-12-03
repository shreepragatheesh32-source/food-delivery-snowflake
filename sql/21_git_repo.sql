-- let snowflake read the sql files straight from github (public repo, so no secret)
use role accountadmin;

create api integration if not exists github_api
api_provider = git_https_api
api_allowed_prefixes = ('https://github.com/shreepragatheesh32-source')
enabled = true;

create git repository if not exists food_delivery_db.public.project_repo
api_integration = github_api
origin = 'https://github.com/shreepragatheesh32-source/food-delivery-snowflake.git';

grant usage on schema food_delivery_db.public to role transformer_role;
grant read, write on git repository food_delivery_db.public.project_repo to role transformer_role;

alter git repository food_delivery_db.public.project_repo fetch;

ls @food_delivery_db.public.project_repo/branches/main/sql;
