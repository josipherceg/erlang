%%% Jedna TCP konekcija. Tekstualni protokol nalik Redisu, jedna naredba po retku:
%%%
%%%   SET kljuc vrijednost          -> OK
%%%   SET kljuc vrijednost EX 10    -> OK     (ističe za 10 sekundi)
%%%   GET kljuc                     -> vrijednost | (nil)
%%%   DEL kljuc                     -> 1 | 0
%%%   TTL kljuc                     -> sekunde | -1 (bez isteka) | -2 (ne postoji)
%%%   KEYS                          -> popis ključeva
%%%   QUIT
-module(kv_veza).
-behaviour(gen_server).

-export([start_link/1, kreni/1]).
-export([init/1, handle_call/3, handle_cast/2, handle_info/2]).

start_link(Socket) ->
    gen_server:start_link(?MODULE, Socket, []).

kreni(Pid) ->
    gen_server:cast(Pid, kreni).

init(Socket) ->
    {ok, Socket}.

handle_cast(kreni, Socket) ->
    inet:setopts(Socket, [{active, once}]),
    {noreply, Socket}.

handle_call(_Zahtjev, _Od, Socket) ->
    {reply, ok, Socket}.

handle_info({tcp, Socket, Redak}, Socket) ->
    Rijeci = string:lexemes(string:trim(Redak), " "),
    case izvrsi(Rijeci) of
        quit ->
            gen_tcp:send(Socket, <<"BYE\r\n">>),
            gen_tcp:close(Socket),
            {stop, normal, Socket};
        Odgovor ->
            gen_tcp:send(Socket, [Odgovor, <<"\r\n">>]),
            inet:setopts(Socket, [{active, once}]),
            {noreply, Socket}
    end;
handle_info({tcp_closed, _}, Socket) ->
    {stop, normal, Socket};
handle_info({tcp_error, _, _}, Socket) ->
    {stop, normal, Socket}.

%%% ===== Naredbe =====
%%% Pattern matching nad listom riječi. Naredbe su neosjetljive na velika/mala slova.

izvrsi([Naredba | Argumenti]) ->
    izvrsi(string:uppercase(Naredba), Argumenti);
izvrsi([]) ->
    <<"ERR prazna naredba">>.

izvrsi(<<"SET">>, [K, V]) ->
    kv:postavi(K, V),
    <<"OK">>;
izvrsi(<<"SET">>, [K, V, Ex, Sekunde]) ->
    case {string:uppercase(Ex), string:to_integer(Sekunde)} of
        {<<"EX">>, {S, <<>>}} when S > 0 ->
            kv:postavi(K, V, S * 1000),
            <<"OK">>;
        _ ->
            <<"ERR sintaksa: SET kljuc vrijednost EX sekunde">>
    end;
izvrsi(<<"GET">>, [K]) ->
    case kv:dohvati(K) of
        {ok, V}        -> V;
        nije_pronadjen -> <<"(nil)">>
    end;
izvrsi(<<"DEL">>, [K]) ->
    case kv:obrisi(K) of
        true  -> <<"1">>;
        false -> <<"0">>
    end;
izvrsi(<<"TTL">>, [K]) ->
    case kv:ttl(K) of
        infinity       -> <<"-1">>;
        nije_pronadjen -> <<"-2">>;
        Ms             -> integer_to_binary((Ms + 999) div 1000)   % zaokruži prema gore
    end;
izvrsi(<<"KEYS">>, []) ->
    case kv:kljucevi() of
        []        -> <<"(prazno)">>;
        Kljucevi  -> lists:join(<<" ">>, lists:sort(Kljucevi))
    end;
izvrsi(<<"QUIT">>, []) ->
    quit;
izvrsi(Naredba, _) ->
    [<<"ERR nepoznata naredba ili krivi argumenti: ">>, Naredba].
