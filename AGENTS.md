# Countries gem codebase guide for AI coding agents

## What this is

`countries` is a Ruby gem (`ISO3166` namespace) providing data for every country in ISO 3166: country info (3166-1), subdivisions/states (3166-2), currency (ISO 4217), and phone routing (E.164). It's a data-first library — the bulk of the value lives in YAML data files, not code.

## Commands

```bash
bundle install
bundle exec rake spec            # run the full suite
bundle exec rspec spec/country_spec.rb            # single file
bundle exec rspec spec/country_spec.rb:42         # single example by line
bin/console                      # IRB with the gem loaded
```

Requires Ruby >= 3.2. `money` and `tzinfo` are optional integrations but are in the dev Gemfile so specs can exercise them.

## Data flow — read this before touching anything in `lib/countries/data` or `cache`

Source of truth is YAML, runtime reads JSON:

- **Edit** `lib/countries/data/countries/<ALPHA2>.yaml`, `lib/countries/data/subdivisions/<ALPHA2>.yaml`, or `lib/countries/data/translations/countries-<locale>.yaml`.
- **Never hand-edit `lib/countries/cache/**/*`** (`countries.json` + `locales/<locale>.json`). These are generated.
- Run `bundle exec rake update_cache` to regenerate the JSON cache from YAML. This is what the runtime actually loads.
- **PRs that change country or translation YAML must include the regenerated cache**, or specs for the new data fail in CI. If the cache conflicts with `master`, merge `master` and run the task again instead of resolving it by hand.

So the contract is: YAML is human-edited → `update_cache` → JSON cache → loaded at runtime. The 249 country YAMLs and ~200 subdivision YAMLs are the actual content of this project.

Subdivisions are the exception to that contract: they are read from YAML at runtime (`data/subdivision_methods.rb:16-19`) and are **not** present in `cache/countries.json`. Editing `data/subdivisions/*.yaml` needs no `rake update_cache` — the cache rule above applies to country and translation data only.

## Subdivision geo data

### Point convention

A subdivision's `geo.latitude`/`geo.longitude` is a **polygon-derived representative point** — a point guaranteed to lie inside the subdivision's own boundary. It is *not* the administrative centre: the point for `NZ-AUK` represents the Auckland region, not Auckland city.

Source: **Natural Earth 10m admin-1** (`ne_10m_admin_1_states_provinces`, v5.1.1, public domain), matched on its `iso_3166_2` attribute, using that record's own `latitude`/`longitude` fields.

Do **not** compute area centroids yourself. Measured over the 4494 non-antimeridian-spanning NE polygons:

| Method | Points falling outside their own polygon |
|---|---|
| Computed area centroid | 201 (4.5%) — open sea for archipelagos (`ID-MA`), concave regions (`RU-KAM`) |
| NE's own label point | 42 (0.9%) |

`geo.min_latitude`/`max_latitude`/`min_longitude`/`max_longitude`, where present, should be the bounding box of that same NE polygon, so point and bounds stay mutually consistent.

### Status: decided, not yet applied

The existing data predates this decision and does not follow it. It came from a one-off geocoder pass and mixes conventions — some records are administrative centres, some centroids, and 10 still carry their own parent country's centroid (two of them legitimately). Migrating the dataset is separate, unstarted work. Known gaps:

- NE covers 3937 of 5059 subdivision codes (77.8%). The remaining 1122 have no NE polygon and need a fallback decision. Wikidata (`P300` → `P625`) reaches 96.8%, but mixes centroid and admin-centre semantics itself, so adopting it wholesale would reintroduce the inconsistency.
- 42 NE label points fall outside their own polygon and need individual review.
- Geo corrections landed before the migration use administrative centres. They are a deliberate improvement over demonstrably wrong data, not an endorsement of that convention.

## Architecture

**`ISO3166::Country`** (`lib/countries/country.rb`) is the public object. It's deliberately thin — most attribute accessors are metaprogrammed from `ISO3166::DEFAULT_COUNTRY_HASH` in `lib/countries/structure.rb` (and nested `geo` keys). To add a new country attribute, add the key to `DEFAULT_COUNTRY_HASH`, the data to the YAMLs, and regenerate the cache — accessors appear automatically. `structure.rb` also defines `DEFAULT_SUBDIVISION_HASH`.

Class/finder/conversion behavior is split into mixins under `lib/countries/country/` and `extend`ed/`include`d in `country.rb`:
- `class_methods.rb` — `.new`, `.all`, `.codes`, plus the top-level `ISO3166.Country()` coercion helper.
- `finder_methods.rb` — dynamic `find_(all_)?(country|countries)_by_<attr>` via `method_missing` (regex `FIND_BY_REGEX`), `find_all_by`, `.search`/`[]`. Searches are case- and accent-insensitive (uses `unaccent`).
- `conversion_methods.rb`, `emoji.rb`, `country_subdivision_methods.rb`, `currency_methods.rb` (only loaded when `enable_currency_extension!` is called — prepends a module).

**`ISO3166::Data`** (`lib/countries/data.rb`) is the in-memory store and the trickiest part:
- Lazy-loads `cache/countries.json` into `@cache` on first access, merges any `register`ed custom data.
- Translations are loaded **selectively per locale** to save memory (`sync_translations!`, `load_translations`). The set of locales comes from `ISO3166.configuration.locales` (defaults to `I18n.available_locales` if I18n is present, else `[:en]`). `data/locales_methods.rb` and `data/subdivision_methods.rb` are mixed in.
- Loading the cache, loading and unloading translations, `register`, `unregister` and `reset` go through a `Mutex` (`synchronized`) — this gem is used in threaded servers and `thread_safety_spec.rb` guards it. Preserve the locking when editing. The memoized subdivisions do **not** take the lock.
- After changing `configuration.locales` at runtime, callers must `ISO3166::Data.reset`.

**Custom data**: `ISO3166::Data.register(...)` / `.unregister` lets users add or override countries at runtime. Override is a shallow merge, not deep — overriding a country requires supplying all desired data.

**Load order** is centralized in `lib/countries/iso3166.rb` (required by `lib/countries.rb`). Mongoid support (`mongoid.rb`) auto-requires only if `Mongoid` is defined. `require 'countries/global'` exposes a top-level `Country` constant (conflicts with any existing `Country`).
