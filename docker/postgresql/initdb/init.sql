-- initdb/init.sql
CREATE DATABASE fn_evaluation2;
CREATE USER user WITH ENCRYPTED PASSWORD 'password';
GRANT ALL PRIVILEGES ON DATABASE fn_evaluation2 TO user;
