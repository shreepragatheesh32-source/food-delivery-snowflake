-- food delivery project setup
create database if not exists food_delivery_db;

create schema if not exists food_delivery_db.bronze;
create schema if not exists food_delivery_db.silver;
create schema if not exists food_delivery_db.gold;

show schemas in database food_delivery_db;
