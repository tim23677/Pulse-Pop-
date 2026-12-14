-- Older projects: new objects in public are granted to the API roles automatically.
alter default privileges in schema public grant all on tables to anon, authenticated, test_server;
alter default privileges in schema public grant all on functions to anon, authenticated, test_server;
alter default privileges in schema public grant all on sequences to anon, authenticated, test_server;
