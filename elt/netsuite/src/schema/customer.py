from elt.schema import Schema, Column, DBType

from schema.utils import columns_from_mappings

PG_SCHEMA = 'netsuite'
PG_TABLE = 'customers'
PRIMARY_KEY = 'internal_id' # TODO: confirm


def describe_schema(args) -> Schema:
    table_name = args.table_name or PG_TABLE
    table_schema = args.schema or PG_SCHEMA

    # curry the Column object
    def column(column_name, data_type, *,
               is_nullable=True,
               is_mapping_key=False):
        return Column(table_schema=table_schema,
                      table_name=table_name,
                      column_name=column_name,
                      data_type=data_type.value,
                      is_nullable=is_nullable,
                      is_mapping_key=is_mapping_key)

    return Schema(table_schema,
        [ column("internal_id", DBType.Long, is_mapping_key=True) ]  \
        + columns_from_mappings(column, COLUMN_MAPPINGS)  \
        + [ column("imported_at", DBType.Timestamp) ]
    )


def table_name(args):
    return args.table_name or PG_TABLE


COLUMN_MAPPINGS = [
    {'in': 'externalId',              'out': 'external_id', 'type':'String'},
    {'in': 'balance',              'out': 'balance', 'type':'Double'},
    {'in': 'billPay',              'out': 'bill_pay', 'type':'Boolean'},
    {'in': 'buyingReason',              'out': 'buying_reason', 'type':'RecordRef'},
    {'in': 'buyingTimeFrame',              'out': 'buying_time_frame', 'type':'RecordRef'},
    {'in': 'campaignCategory',              'out': 'campaign_category', 'type':'RecordRef'},
    {'in': 'category',              'out': 'category', 'type':'RecordRef'},
    {'in': 'clickStream',              'out': 'click_stream', 'type':'String'},
    {'in': 'comments',              'out': 'comments', 'type':'String'},
    {'in': 'companyName',              'out': 'company_name', 'type':'String'},
    {'in': 'consolAging',              'out': 'consol_aging', 'type':'Double'},
    {'in': 'consolAging',              'out': 'consol_aging', 'type':'Double'},
    {'in': 'consolBalance',              'out': 'consol_balance', 'type':'Double'},
]
