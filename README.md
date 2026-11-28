# attio-pipedrive-load-plan

A small Crystal command-line tool for the comparison
[Attio vs Pipedrive](https://www.onegtmlab.dev/tool-directory/compare/attio-vs-pipedrive) in the OneGTMLab tool directory.
Give it a number of records and seats. It prints, for every plan on the page, the monthly cost, the API calls a load takes and how long they take at the published limits.
The page was verified on 25 Oct 2026 and read again on 28 Nov 2026; where it is silent the tool prints "not stated".

What the page says, and what the tool does with it:

- **Attio:** per user a month: Free $0 (up to 3 seats, 50,000 records, 3 objects), Plus $44 monthly or $35 annual (up to 10 seats, 250,000 records, 5 objects), Pro $99 or $79 (unlimited seats, 1,000,000 records, 12 objects). The API allows 100 reads and 25 writes a second and has no batch endpoint, so a 10,000-record load takes about 7 minutes at best. Companies are unique on domain and people on email, and a PUT upsert with `matching_attribute` updates the existing record, so the tool counts one call a record. The tool flags seats or records above a plan's limit.
- **Pipedrive:** per seat a month, from its global US$ price book: Lite $24 monthly or $14 annual, Growth $49 or $39, Premium $79 or $59, Ultimate $99 or $79. There is no unique key on domain or email and no batch create, so the tool counts two calls a record (search, then create or update). Search allows 10 requests per 2 seconds on every plan, and the burst limit per token is 20, 40, 100 and 120 requests per 2 seconds on Lite, Growth, Premium and Ultimate.
- **Pipedrive daily budget:** each company gets 30,000 tokens x a plan multiplier (Lite 1, Growth 2, Premium 5, Ultimate 7) x seats a day, shared by every user and integration, reset at midnight server time. The page does not say how many tokens one call costs, so the tool prints "not stated" for days unless you pass `--tokens-per-call`.

```bash
crystal run src/cli.cr -- --records 10000 --seats 2
crystal run src/cli.cr -- --records 80000 --seats 5 --annual --tokens-per-call 10
```

Prices change; re-read the page before you rely on a figure. Crystal 1.10 or later, standard library only.

## Install

Add to `shard.yml`:

```yaml
dependencies:
  attio-pipedrive-load-plan:
    github: jaizendra-netizen/attio-pipedrive-load-plan
```

## Test

```bash
crystal spec
```

The record counts and tokens per call in `examples/` are made up for illustration. MIT licensed.
