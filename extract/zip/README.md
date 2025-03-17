```sql
use role loader;
use database RAW;

create schema zip;

CREATE STAGE RAW.zip.zip_load_stage
FILE_FORMAT = (TYPE = 'JSON');

create or replace table RAW.zip.requests  (
  jsontext variant,
  uploaded_at timestamp_ntz(9) default CAST(CURRENT_TIMESTAMP() AS TIMESTAMP_NTZ(9))
);
create or replace table RAW.zip.agreements  (
  jsontext variant,
  uploaded_at timestamp_ntz(9) default CAST(CURRENT_TIMESTAMP() AS TIMESTAMP_NTZ(9))
);
create or replace table RAW.zip.vendors  (
  jsontext variant,
  uploaded_at timestamp_ntz(9) default CAST(CURRENT_TIMESTAMP() AS TIMESTAMP_NTZ(9))
);
```