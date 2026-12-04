-- DEC-112 — Les époques sont regroupées en périodes : catalogue ouvert, lisible
-- par tous, écrit par l'équipe ; une époque référence au plus une période.
begin;
select plan(6);

select has_table('public', 'periode', 'la table periode existe');
select has_column('public', 'epoque', 'periode_id', 'une époque référence sa période');
select fk_ok('public', 'epoque', 'periode_id', 'public', 'periode', 'id');

select lives_ok(
    $$ insert into periode (id, slug, libelle, ordre) values ('00000000-0000-0000-0000-0000000000a1', 'test-periode', 'Période de test', 1) $$,
    'une nouvelle Période peut être ajoutée à tout moment (I7)'
);

select lives_ok(
    $$ insert into epoque (slug, libelle, borne_debut, borne_fin, ordre, periode_id) values ('test-epoque-periode', 'Époque de test', 1800, 1900, 1, '00000000-0000-0000-0000-0000000000a1') $$,
    'une époque se range dans une période'
);

set local role anon;
select isnt_empty(
    $$ select 1 from periode where slug = 'test-periode' $$,
    'les périodes sont lisibles sans compte'
);
reset role;

select * from finish();
rollback;
