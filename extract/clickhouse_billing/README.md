## SQL code for objects creating

### RAW layer

```sql
CREATE SCHEMA raw.clickhouse_billing;

CREATE TABLE raw.clickhouse_billing.usage_cost (
	JSONTEXT    VARIANT,
	UPLOADED_AT TIMESTAMP_NTZ(9) DEFAULT CURRENT_TIMESTAMP()
);

CREATE STAGE raw.clickhouse_billing.clickhouse_billing_stage;

```
