# Open Food Facts: chips snapshot

- File: `chips.json`, 17,507 products (3.7 MB)
- Source: Open Food Facts Parquet export, `food.parquet` in the Hugging Face dataset
  https://huggingface.co/datasets/openfoodfacts/product-database
- Export revision: `425e6acc524462f5a422adccf22f3de5eaba5168` (2026-12-02 11:27:57 UTC)
- Country codes: OFF countries taxonomy, https://static.openfoodfacts.org/data/taxonomies/countries.json,
  read on 2026-12-02
- SHA-256: `ab300e42aa255e680bdbe4739a87dce6a78d99dcca8f79e150be735295ee7fcb`

## Content

The file holds a JSON array, sorted by `code`, with one product per line:

```json
{"code":"4514410179561","name":"プライドポテト　ぞっこん岩塩","lang":"ja","brand":"池田屋","image_url":"https://images.openfoodfacts.org/images/products/451/441/017/9561/front_ja.3.400.jpg","iso_codes":["JP"]}
```

- `code`: the barcode, which is the OFF product id.
- `name` and `lang`: the name in the product's own language, and that language's code.
- `brand`: the first brand of the OFF `brands` field.
- `image_url`: the front photo, 400 px high. It is in the product's language when there is one,
  otherwise it is the first other front photo.
- `iso_codes`: ISO 3166-1 alpha-2 codes of the countries of sale, sorted.

The rules applied by the script:

- Only products in the `en:crisps` category are kept, with no popularity limit.
- Each product must have a name, a brand, a front photo in 400 px and at least one country.
- Countries are converted with the OFF taxonomy:
  - `UK` becomes `GB`;
  - `RE`, `GP` and `MQ` become `FR`;
  - `world` and tags that are not in the taxonomy are dropped.
- Countries are not filtered on our `countries` table: the importer will do it. For example,
  `GI` (Gibraltar) is kept, though it is not in Natural Earth.
- If the export repeats a code, its latest version is kept.

## Licenses and attribution

- Data: Open Database License (ODbL) 1.0, https://opendatacommons.org/licenses/odbl/1.0/.
  Its contents are under the Database Contents License (DbCL) 1.0.
- Photos: Creative Commons Attribution-ShareAlike 3.0,
  https://creativecommons.org/licenses/by-sa/3.0/. The license covers the photo itself. Package
  designs and logos can still have their own rights.
- What to show in the game:
  - next to each photo: "Photo: Open Food Facts contributors, CC BY-SA 3.0", linked to the product
    page `https://world.openfoodfacts.org/product/<code>`;
  - in the footer: "Contains data from Open Food Facts, available under the Open Database License",
    linked to https://openfoodfacts.org.
- Terms: https://world.openfoodfacts.org/terms-of-use

## Regenerate

You need curl and DuckDB (`brew install duckdb`). Open Food Facts asks for a User-Agent with a
contact email.

```sh
# The same export as the committed file:
OFF_USER_AGENT="ChipsGuessr/0.1 (contact email)" script/open_food_facts/chips_snapshot 425e6acc524462f5a422adccf22f3de5eaba5168
# The latest export:
OFF_USER_AGENT="ChipsGuessr/0.1 (contact email)" script/open_food_facts/chips_snapshot
```

The script:
- resolves the Hugging Face URL once;
- reads only the needed columns of the 7.7 GB file through the signed CDN URL;
- prints the revision, the product count and the SHA-256.

It takes about 1.5 minutes. With the pinned revision, it rebuilds the same file, unless the
countries taxonomy, which it always reads live, has changed. After a refresh, update the revision,
the dates, the count and the SHA-256 above.
