%%% EUnit tests. Run with: rebar3 eunit
%%% Every function whose name ends in _test is a test.
%%% ?assertEqual(Expected, Actual), ?assert(Condition), ?assertMatch(Pattern, Expr)...
-module(kv_tests).
-include_lib("eunit/include/eunit.hrl").

%% Fixture: start the application before all tests, stop it after them.
kv_test_() ->
    {setup,
     fun start/0,
     fun stop/1,
     [fun set_and_find/0,
      fun missing_key/0,
      fun overwrite/0,
      fun delete/0,
      fun key_expires/0,
      fun ttl_values/0,
      fun keys_without_expired/0,
      fun cleaner_deletes_expired/0,
      fun cleaner_crash_keeps_data/0,
      fun parallel_writes/0]}.

start() ->
    application:load(kv),
    application:set_env(kv, port, 16380),            % doesn't clash with a real server
    application:set_env(kv, cleanup_interval, 50),   % fast cleaner for the tests
    {ok, _} = application:ensure_all_started(kv),
    ok.

stop(_) ->
    application:stop(kv).

set_and_find() ->
    ok = kv:set(<<"city">>, <<"Zagreb">>),
    ?assertEqual({ok, <<"Zagreb">>}, kv:find(<<"city">>)).

missing_key() ->
    ?assertEqual(not_found, kv:find(<<"no_such_key">>)).

overwrite() ->
    kv:set(a, 1),
    kv:set(a, 2),
    ?assertEqual({ok, 2}, kv:find(a)).

delete() ->
    kv:set(b, 1),
    ?assert(kv:delete(b)),
    ?assertNot(kv:delete(b)),                        % the second time it no longer exists
    ?assertEqual(not_found, kv:find(b)).

key_expires() ->
    kv:set(temporary, x, 30),
    ?assertEqual({ok, x}, kv:find(temporary)),
    timer:sleep(40),
    ?assertEqual(not_found, kv:find(temporary)).

ttl_values() ->
    kv:set(permanent, 1),
    kv:set(short, 1, 10000),
    ?assertEqual(infinity, kv:ttl(permanent)),
    ?assert(kv:ttl(short) > 9000),
    ?assertEqual(not_found, kv:ttl(no_such_key)).

keys_without_expired() ->
    kv:set(k_alive, 1),
    kv:set(k_dead, 1, 10),
    timer:sleep(20),
    Keys = kv:keys(),
    ?assert(lists:member(k_alive, Keys)),
    ?assertNot(lists:member(k_dead, Keys)).

cleaner_deletes_expired() ->
    kv:set(to_clean, 1, 10),
    ?assertMatch([_], ets:lookup(kv, to_clean)),    % physically in the table
    timer:sleep(150),                                % the cleaner runs every 50 ms
    ?assertEqual([], ets:lookup(kv, to_clean)).      % physically deleted

cleaner_crash_keeps_data() ->
    kv:set(important, 42),
    Old = whereis(kv_cleaner),
    exit(Old, kill),
    timer:sleep(50),
    ?assertNotEqual(Old, whereis(kv_cleaner)),       % the supervisor restarted it
    ?assert(is_pid(whereis(kv_cleaner))),
    ?assertEqual({ok, 42}, kv:find(important)).      % rest_for_one: the table is intact

parallel_writes() ->
    Self = self(),
    N = 1000,
    [spawn(fun() -> kv:set({par, I}, I), Self ! done end) || I <- lists:seq(1, N)],
    [receive done -> ok end || _ <- lists:seq(1, N)],
    ?assertEqual({ok, 500}, kv:find({par, 500})),
    ?assertEqual(N, length([K || {par, _} = K <- kv:keys()])).
