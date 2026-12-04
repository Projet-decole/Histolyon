-- DEC-112 de produit/ : les époques sont regroupées en périodes, qui donnent
-- l'apparence de la carte et le titre du slider (#108).

-- =============================================================================
-- periode : catalogue ouvert (I7), comme epoque
-- =============================================================================
create table periode (
    id uuid primary key default gen_random_uuid(),
    slug text not null unique,
    libelle text not null check (libelle <> ''),
    ordre integer not null,
    created_at timestamptz not null default now()
);

comment on table periode is 'Catalogue ouvert (I7). Regroupe des époques contiguës (DEC-112) ; ses bornes se déduisent de ses époques.';

-- Une époque appartient à une seule période. Nullable : une époque peut
-- exister avant d'être rangée ; le contenu éditorial exige la période.
alter table epoque add column periode_id uuid references periode (id);

create index epoque_periode_id_idx on epoque (periode_id);

alter table periode enable row level security;

create policy periode_lecture_publique on periode for select using (true);

create policy periode_ecriture_equipe on periode for all using (
    est_membre_equipe()
) with check (
    est_membre_equipe()
);
