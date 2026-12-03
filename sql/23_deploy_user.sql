-- a user for github actions: it signs in with a key pair, never a password
use role accountadmin;

create user if not exists github_deployer
type = service
default_role = transformer_role
default_warehouse = food_delivery_wh
comment = 'runs the github actions deploy';

grant role transformer_role to user github_deployer;

-- the public key goes here (the private key only lives in the github secret)
-- alter user github_deployer set rsa_public_key = '<public key>';

desc user github_deployer;
