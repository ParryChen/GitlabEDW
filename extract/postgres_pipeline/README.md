## Postgres_Pipeline (pgp) - Postgres Extractor

Data can be loaded from `postgres` into our data warehouse using `postgres_pipeline`.
All tables uploaded using `pgp` will contain a metadata column called `_uploaded_at` so that it can be determined when the data was loaded.
Going by the manifest file, 

Loading an SCD (Slowly-Changing Dimension) table:

Slowly-Changing dimensions are handled pretty simply. Each time the code is run, it will create a full copy of that table in the data warehouse.

* run `pgp` for SCD tables by invoking `python postgres_pipeline/main.py tap <manifest_path> scd`
* This command will tell `pgp` to only extract and load tables that are considered slowly-changing dimensions, it will skip all other tables
* A table is programmtically determined to be an SCD table if there is no `WHERE` clause in the raw query

Loading an Incremental table:



Fully syncing (backfilling) a table:


Validating a table (data quality check):


#### What a table manifest should look like:

There are `n` sections that a table manifest should have, with an additional section that is optional.


