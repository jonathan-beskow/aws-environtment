create table evento (
    id          bigserial primary key,
    nome        varchar(120) not null,
    artista     varchar(120) not null,
    local       varchar(120) not null,
    data_hora   timestamp    not null
);

create table setor (
    id          bigserial primary key,
    evento_id   bigint        not null references evento (id),
    nome        varchar(60)   not null,
    preco       numeric(10,2) not null,
    capacidade  int           not null,
    vendidos    int           not null default 0,
    version     bigint        not null default 0
);

create table pedido (
    id            bigserial primary key,
    setor_id      bigint        not null references setor (id),
    cliente_email varchar(160)  not null,
    quantidade    int           not null,
    valor_total   numeric(10,2) not null,
    status        varchar(20)   not null,
    criado_em     timestamp     not null
);
