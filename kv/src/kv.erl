%%% Public API of the store. NOT a process: the functions work directly on the
%%% ETS table, in the caller's process, so thousands of clients read and write
%%% in parallel.
%%%
%%% Record in the table: {Key, Value, ExpiresAt}
%%%   ExpiresAt = monotonic time in ms, or the atom 'infinity' (never expires).
%%%   Trick: in Erlang EVERY number is smaller than EVERY atom, so 'infinity'
%%%   is greater than any number. That's why ExpiresAt > Now works.
-module(kv).

-export([set/2, set/3, find/1, delete/1, ttl/1, keys/0, delete_expired/0]).

-define(TABLE, kv).

%% Set a key that never expires.
set(Key, Value) ->
    ets:insert(?TABLE, {Key, Value, infinity}),
    ok.

%% Set a key that expires after TtlMs milliseconds.
set(Key, Value, TtlMs) when is_integer(TtlMs), TtlMs > 0 ->
    ets:insert(?TABLE, {Key, Value, now_ms() + TtlMs}),
    ok.

%% {ok, Value} or not_found. An expired key behaves as if it doesn't exist,
%% even if the cleaner hasn't deleted it yet ("lazy" expiry).
find(Key) ->
    Now = now_ms(),
    case ets:lookup(?TABLE, Key) of
        [{_, Value, ExpiresAt}] when ExpiresAt > Now -> {ok, Value};
        _                                            -> not_found
    end.

%% true if the key existed.
delete(Key) ->
    Existed = find(Key) =/= not_found,
    ets:delete(?TABLE, Key),
    Existed.

%% Remaining time in ms, 'infinity' or not_found.
ttl(Key) ->
    Now = now_ms(),
    case ets:lookup(?TABLE, Key) of
        [{_, _, infinity}]                       -> infinity;
        [{_, _, ExpiresAt}] when ExpiresAt > Now -> ExpiresAt - Now;
        _                                        -> not_found
    end.

%% All keys that haven't expired.
keys() ->
    Now = now_ms(),
    %% Match spec: for records {K, _, E} where E > Now, return K.
    ets:select(?TABLE, [{{'$1', '_', '$2'}, [{'>', '$2', Now}], ['$1']}]).

%% Delete all expired records. Returns how many were deleted. Called by kv_cleaner.
delete_expired() ->
    Now = now_ms(),
    ets:select_delete(?TABLE, [{{'_', '_', '$1'}, [{'=<', '$1', Now}], [true]}]).

now_ms() ->
    erlang:monotonic_time(millisecond).   % doesn't jump when the system clock changes
