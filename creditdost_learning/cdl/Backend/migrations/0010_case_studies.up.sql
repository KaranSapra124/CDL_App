-- Case studies: credit report examples the admin uploads. Students see the published ones.
create table case_studies (
    id            bigserial   primary key,
    code          text        not null unique,
    issue         text        not null,
    title         text        not null,
    bureau        text        not null,
    score_before  integer     not null check (score_before between 300 and 900),
    score_after   integer     not null check (score_after between 300 and 900),
    report_date   date        not null,
    found         text        not null default '',
    result        text        not null default '',
    rows          jsonb       not null default '[]'::jsonb,
    steps         jsonb       not null default '[]'::jsonb,
    published     boolean     not null default true,
    created_at    timestamptz not null default now(),
    updated_at    timestamptz not null default now()
);
