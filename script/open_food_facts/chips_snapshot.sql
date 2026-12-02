-- Builds db/data/open_food_facts/chips.json from the Open Food Facts Parquet export.
-- Run through script/open_food_facts/chips_snapshot, which sets the variables
-- parquet_url (signed CDN URL of food.parquet) and taxonomy_path (countries.json).

SET enable_progress_bar = false;
-- The signed CDN URL contains "filename*=", which DuckDB would read as a glob.
SET allow_asterisks_in_http_paths = true;

-- OFF country tag -> ISO 3166-1 alpha-2, from the OFF countries taxonomy.
CREATE TEMP TABLE country_codes AS
WITH taxonomy AS (SELECT json FROM read_json_objects(getvariable('taxonomy_path'))),
tags AS (SELECT unnest(json_keys(json)) AS tag, json FROM taxonomy)
SELECT tag, upper(json_extract_string(json, '$."' || tag || '".country_code_2.en')) AS cc
FROM tags;

-- Fixes on top of the taxonomy: the UK is "UK" there, and the French overseas
-- departments belong to France (our countries keep their overseas territories).
CREATE TEMP TABLE iso_fixes (cc VARCHAR, iso VARCHAR);
INSERT INTO iso_fixes VALUES ('UK', 'GB'), ('RE', 'FR'), ('GP', 'FR'), ('MQ', 'FR');

-- One read of the remote file: only the needed columns and the en:crisps rows.
CREATE TEMP TABLE crisps AS
SELECT code, lang, product_name, brands, images, countries_tags, last_modified_t
FROM read_parquet(getvariable('parquet_url'))
WHERE list_contains(categories_tags, 'en:crisps');

CREATE TEMP TABLE products AS
WITH unique_codes AS (
  -- The export can repeat a code: keep its latest version.
  SELECT * FROM crisps
  QUALIFY row_number() OVER (PARTITION BY code ORDER BY last_modified_t DESC) = 1
),
fields AS (
  SELECT
    code,
    lang,
    -- "main" is the name in the product's own language (lang).
    trim(list_filter(product_name, lambda n: n.lang = 'main')[1].text) AS name,
    -- brands is free text, "Tostitos, Frito-Lay": keep the first one.
    trim(split_part(brands, ',', 1)) AS brand,
    -- Front photo in the product's language, else the first other front photo.
    list_sort(
      [ i.key || '.' || i.rev FOR i IN images IF i.key LIKE 'front\_%' ESCAPE '\' AND i.sizes."400" IS NOT NULL ],
      'ASC'
    ) AS fronts,
    countries_tags
  FROM unique_codes
),
with_front AS (
  SELECT *,
    coalesce(
      list_filter(fronts, lambda f: split_part(f, '.', 1) = 'front_' || lang)[1],
      fronts[1]
    ) AS front
  FROM fields
),
isos AS (
  SELECT f.code,
    list_sort(list_distinct(list(coalesce(x.iso, c.cc)))) AS iso_codes
  FROM (SELECT code, unnest(countries_tags) AS tag FROM fields) f
  JOIN country_codes c USING (tag)
  LEFT JOIN iso_fixes x ON x.cc = c.cc
  WHERE regexp_matches(c.cc, '^[A-Z]{2}$')
  GROUP BY f.code
)
SELECT
  code,
  name,
  lang,
  brand,
  -- Image folder: the code padded to 13 digits, split 3/3/3/rest.
  'https://images.openfoodfacts.org/images/products/'
    || regexp_replace(lpad(code, greatest(length(code), 13)::INTEGER, '0'), '^(...)(...)(...)(.*)$', '\1/\2/\3/\4')
    || '/' || front || '.400.jpg' AS image_url,
  iso_codes
FROM with_front JOIN isos USING (code)
WHERE coalesce(name, '') <> '' AND coalesce(brand, '') <> '' AND front IS NOT NULL;

COPY (SELECT * FROM products ORDER BY code) TO 'db/data/open_food_facts/chips.json' (FORMAT json, ARRAY true);

SELECT count(*) AS products FROM products;
