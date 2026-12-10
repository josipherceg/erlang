%%% Jedan proces po TCP konekciji. Čita retke od korisnika i šalje mu poruke.
%%% Stanje: #{socket => Socket, nadimak => undefined | binary()}.
-module(chat_klijent).
-behaviour(gen_server).

-export([start_link/1, kreni/1, isporuci/2]).
-export([init/1, handle_call/3, handle_cast/2, handle_info/2]).

%%% ===== API =====

start_link(Socket) ->
    gen_server:start_link(?MODULE, Socket, []).        % bez imena: klijenata je mnogo

%% Slušač je predao socket, klijent smije početi čitati.
kreni(Pid) ->
    gen_server:cast(Pid, kreni).

%% Soba šalje poruku korisniku.
isporuci(Pid, Poruka) ->
    gen_server:cast(Pid, {isporuci, Poruka}).

%%% ===== Callbackovi =====

init(Socket) ->
    {ok, #{socket => Socket, nadimak => undefined}}.

handle_cast(kreni, S = #{socket := Socket}) ->
    posalji(Socket, <<"Dobrodosli u Erlang chat! Unesi nadimak:\r\n">>),
    sljedeci_redak(Socket),
    {noreply, S};
handle_cast({isporuci, Poruka}, S = #{socket := Socket}) ->
    posalji(Socket, Poruka),
    {noreply, S}.

handle_call(_Zahtjev, _Od, S) ->
    {reply, ok, S}.

%% Stigao je redak teksta s mreže.
handle_info({tcp, Socket, Redak}, S) ->
    Tekst = string:trim(Redak),                         % makni \r\n i razmake
    case obradi(Tekst, S) of
        {nastavi, NoviS} ->
            sljedeci_redak(Socket),
            {noreply, NoviS};
        izlaz ->
            gen_tcp:close(Socket),
            {stop, normal, S}
    end;
handle_info({tcp_closed, _Socket}, S) ->
    {stop, normal, S};                                  % korisnik je zatvorio konekciju
handle_info({tcp_error, _Socket, _Razlog}, S) ->
    {stop, normal, S}.

%%% ===== Interno =====

%% Još nema nadimak: prvi redak je nadimak.
obradi(<<>>, S = #{nadimak := undefined, socket := Socket}) ->
    posalji(Socket, <<"Nadimak ne smije biti prazan. Unesi nadimak:\r\n">>),
    {nastavi, S};
obradi(Nadimak, S = #{nadimak := undefined, socket := Socket}) ->
    case chat_soba:pridruzi(Nadimak) of
        ok ->
            posalji(Socket, [<<"Bok ">>, Nadimak,
                             <<"! Naredbe: /tko, /izlaz\r\n">>]),
            {nastavi, S#{nadimak := Nadimak}};
        {error, zauzet} ->
            posalji(Socket, <<"Nadimak je zauzet. Probaj drugi:\r\n">>),
            {nastavi, S}
    end;
%% Prijavljen korisnik: naredbe ili obična poruka.
obradi(<<"/izlaz">>, _S) ->
    izlaz;
obradi(<<"/tko">>, S = #{socket := Socket}) ->
    Imena = lists:join(<<", ">>, chat_soba:tko()),
    posalji(Socket, [<<"U sobi: ">>, Imena, <<"\r\n">>]),
    {nastavi, S};
obradi(<<"/", _/binary>>, S = #{socket := Socket}) ->
    posalji(Socket, <<"Nepoznata naredba. Naredbe: /tko, /izlaz\r\n">>),
    {nastavi, S};
obradi(<<>>, S) ->
    {nastavi, S};                                       % prazan redak: ignoriraj
obradi(Tekst, S) ->
    chat_soba:posalji(Tekst),
    {nastavi, S}.

posalji(Socket, Podaci) ->
    gen_tcp:send(Socket, Podaci).

%% {active, once}: isporuči SAMO JEDAN sljedeći redak kao poruku {tcp, ...}.
sljedeci_redak(Socket) ->
    inet:setopts(Socket, [{active, once}]).
