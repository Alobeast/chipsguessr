# Open Food Facts: chips exploration

Findings from the exploration of Open Food Facts (OFF) before the "Chips" brick.
Snapshot: OFF Parquet export (`openfoodfacts/product-database` on Hugging Face), read on 2026-12-02.

## Access

- The search API (`/api/v2/search`, 10 requests/min/IP) answered `503 Page temporarily unavailable`
  to anonymous requests and pointed bots to the data exports. Don't rely on it for bulk reads.
- OFF asks every client to send a custom User-Agent: `AppName/Version (contact email)`.
- Bulk data: https://world.openfoodfacts.org/data (CSV, JSONL, MongoDB dump, 14 days of deltas,
  Parquet on Hugging Face).

## Categories

Category ids use British English: `crisps` are chips, `chips` are fries.

| Category | Products |
|---|---|
| `en:chips-and-fries` (includes fries) | 24,650 |
| **`en:crisps`** (all chips) | **22,910** |
| `en:potato-crisps` | 10,932 |
| `en:corn-chips` (includes tortilla chips) | 4,376 |
| `en:stacked-extruded-potato-crisps` | 928 |
| `en:cassava-crisps` | 331 |
| others (lentil, sweet potato, chickpea, quinoa, banana...) | < 150 each |

- Use `en:crisps`. It covers every kind of chips and excludes fries (only 63 products are in both).
- There is no `tortilla-chips` category: tortillas are in `en:corn-chips`.
- 48% of `en:crisps` products have no more specific sub-category. No product is `obsolete`.

## Fields (22,909 products in `en:crisps`)

| Field | Share | Source |
|---|---|---|
| Name | 97.6% | `product_name`, a list of `{lang, text}` |
| Brand | 85.2% | `brands` (free text), `brands_tags` |
| Front photo | 93.4% | `images`, entry with key `front_<lang>` |
| Countries of sale | 99.4% | `countries_tags`, once mapped to ISO |
| **All four** | **78.3% (17,949)** | |

## Countries of sale

- `countries_tags` holds taxonomy tags such as `en:france`.
- The official mapping is the countries taxonomy,
  https://static.openfoodfacts.org/data/taxonomies/countries.json (268 entries), with
  `country_code_2.en` (e.g. `"FR"`).
- Pitfalls:
  - The United Kingdom is `UK`, not `GB`. It is the only non-ISO code.
  - `en:world` has the code `"world"`. 696 products have it, and 24 of them have no other country.
  - A few tags are not in the taxonomy (e.g. `en:Scotland`, `fr:Québec`): 6 tags, one product each.
- Codes with no match in our `countries.iso_code` (Natural Earth `ISO_A2_EH`):
  - RE, GP and MQ (French overseas departments) should map to FR, since overseas territories stay in
    their country;
  - GI (Gibraltar) has no match.
  - Together they cover 33 products.
- In Natural Earth, `ISO_A2_EH` is not unique:
  - `AU` is used by Australia, Indian Ocean Ter. and Ashmore and Cartier Is.;
  - `-99` is used by Somaliland, N. Cyprus and Siachen Glacier.
- Countries of sale are really the countries where someone scanned the product. For example,
  `4903015560230`, Aerial by YBC (a Japanese snack), is "sold" in France only.
  - `Barcodes::Gs1Country` reads the country of the barcode's GS1 prefix from the official list,
    https://www.gs1.org/standards/id-keys/company-prefix.
  - The importer stores it in `products.gs1_iso_codes`.
  - Rule B (`Product.playable`): a product is playable only if that country is unknown, or is one
    of its countries of sale.

### Countries per product

| Countries | Products | Share |
|---|---|---|
| 0 | 144 | 0.6% |
| 1 | 20,360 | 88.9% |
| 2-3 | 2,232 | 9.7% |
| 4-10 | 160 | 0.7% |
| 11+ | 13 | 0.1% (max 17) |

### Geographic spread

There are chips in 162 countries.

The top 15 countries:
- FR 5,484, US 4,244, DE 1,958, GB 1,872 and ES 1,866;
- CA 1,140, BE 766, AU 710, IT 608 and CH 573;
- NL 520, NO 425, PL 423, IN 375 and RO 254.

| Continent (Natural Earth) | Products | Share | Countries |
|---|---|---|---|
| Europe | 14,668 | 64.4% | 47 |
| North America | 5,641 | 24.8% | 23 |
| Asia | 1,528 | 6.7% | 42 |
| Oceania | 506 | 2.2% | 8 |
| Africa | 480 | 2.1% | 24 |
| South America | 432 | 1.9% | 11 |

- No inhabited continent is missing. Antarctica has 2 products, and "Seven seas" (MV, MU) has 18.
- 67.8% of the products are sold in at least one country outside US, GB, CA, AU, NZ and IE.
- Africa, South America and Oceania each have about 350 to 430 products with all four fields.
  Drawing products at random would give about 2 rounds out of 3 in Europe.

## Photos

- Hosted at `https://images.openfoodfacts.org/images/products/`.
  - Folder: the barcode padded to 13 digits and split 3/3/3/rest (`343/566/076/8163/`).
  - File: `front_<lang>.<rev>.<size>.jpg`, where size is 100, 200 or 400 (height in px) or `full`.
  - `rev` and the available sizes come from the `images` field.
- OFF asks for bulk image downloads through their AWS dataset, and for small sizes over `full`.
- Licenses:
  - photos are under CC BY-SA 3.0, https://creativecommons.org/licenses/by-sa/3.0/deed.en;
  - the database is under ODbL 1.0, and its contents under DbCL 1.0.
  - A photo can still show third-party rights, such as the package design or logos.
- Attribution: name the license and Open Food Facts, with a link to https://openfoodfacts.org or
  the product page. For example:
  - next to the photo: "Photo: Open Food Facts contributors, CC BY-SA 3.0";
  - in the footer: "Contains data from Open Food Facts, available under the Open Database License".
- Sources:
  - https://world.openfoodfacts.org/terms-of-use
  - https://openfoodfacts.github.io/openfoodfacts-server/api/how-to-download-images/

## Snapshot

The snapshot is `db/data/open_food_facts/chips.json`, built by `script/open_food_facts/chips_snapshot`.
See `db/data/open_food_facts/README.md` for its fields, rules, licenses and how to regenerate it.

These were the options:

| Option | Requests | Time | Result |
|---|---|---|---|
| **A. Parquet + DuckDB (chosen)** | 1 URL resolution, then ranged reads on the CDN | ~1.5 min | 3.7 MB JSON, 17,507 products |
| B. Search API | ~230 pages of 100 | ≥ 23 min at 10/min, and anonymous search answered 503 | ~3 MB |
| C. Full CSV export | 1 | depends on the connection | 0.9 GB gzip, ~9 GB uncompressed |

Reading the Parquet export has three pitfalls:

- Hugging Face rate-limits its `resolve` URL (3,000 requests per 5 min, and every ranged read counts).
  Resolve the URL once with `curl -I` and give DuckDB the signed CDN URL from `Location`.
- On that signed URL:
  - call `read_parquet()` explicitly, because the URL doesn't end in `.parquet`;
  - set `SET allow_asterisks_in_http_paths = true`, because the URL contains `filename*=`.
- The export is updated often. Pin a revision with `resolve/<revision>/food.parquet` to rebuild the
  same snapshot.
- The image folder is the code padded to 13 digits, then split 3/3/3/rest. This also holds for
  8-digit codes (`00001422` gives `000/000/000/1422`) and for codes longer than 13 digits, which are
  not padded (`100/148/790/12826`). Both were checked.
