-- The two grants from docs/BACKEND_SETUP.md, with the stand-in role name.
grant execute on function public.register_score_attempt(uuid) to test_server;
grant execute on function public.record_verified_score(uuid, uuid, text, text, integer, integer, integer, jsonb, integer)
  to test_server;
grant execute on function public.record_ranked_score(uuid, uuid, text, text, integer, integer, integer, jsonb, integer, integer)
  to test_server;
grant execute on function public.record_purchase(uuid, text, text, text) to test_server;
