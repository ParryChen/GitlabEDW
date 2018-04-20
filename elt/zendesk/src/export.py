import os
import requests
import json
import functools
import csv
import asyncio

from tempfile import NamedTemporaryFile
from datetime import datetime
from requests.auth import HTTPBasicAuth
from elt.utils import compose, db_open
from elt.schema import DBType, Schema, ExceptionAggregator, AggregateException
from elt.process import write_to_db_from_csv, upsert_to_db_from_csv
import schema.ticket as ticket


USER = "{}/token".format(os.getenv("ZENDESK_EMAIL"))
TOKEN = os.getenv("ZENDESK_API_TOKEN")
ENDPOINT = os.getenv("ZENDESK_ENDPOINT")
PAGE_SIZE = 1000


def get_auth():
    return HTTPBasicAuth(USER, TOKEN)


def extract(args):
    exporter = export_file(args,
                           args.start_time,
                           args.end_time)
    importer = import_file(args, exporter)

    loop = asyncio.get_event_loop()
    loop.run_until_complete(importer)
    loop.close()


@asyncio.coroutine
async def import_file(args, exporter):
    try:
        for csv_file in exporter:
            with db_open(**vars(args)) as db:
                upsert_to_db_from_csv(db, csv_file,
                                      primary_key=ticket.PRIMARY_KEY,
                                      table_name=ticket.table_name(args),
                                      table_schema=args.schema)
    except GeneratorExit:
        print("Import finished.")


def export_file(args, start_time, end_time):
    envelope = None

    def get_tickets(envelope):
        if envelope is None:
            tickets_url = "{}/incremental/tickets.json".format(ENDPOINT)
            payload = {
                "start_time": start_time,
            }

            return requests.get(tickets_url,
                                 auth=get_auth(),
                                 params=payload)
        else:
            return requests.get(envelope['next_page'],
                                auth=get_auth())

    def finished(envelope):
        if envelope is None: return False

        return envelope['count'] < PAGE_SIZE and \
          envelope['end_time'] <= end_time

    while not finished(envelope):
        envelope = get_tickets(envelope).json();

        with NamedTemporaryFile(mode="w", delete=not args.nodelete) as f:
            f.write(json.dumps(envelope))
            print("Wrote response at {}".format(f.name))

        print("Found {} tickets.".format(envelope['count']))
        try:
            yield flatten_csv(args, envelope['tickets'])
        except AggregateException as e:
            [print(ex) for ex in e.exceptions]


def flatten_csv(args, entries):
    schema = ticket.describe_schema(args)
    table_name = ticket.table_name(args)
    output_file = args.output_file or "tickets-{}.csv".format(datetime.utcnow().timestamp())
    flatten_entry = functools.partial(flatten, schema, table_name)

    header = entries[0]
    with open(output_file, 'w') as csv_file:
        writer = csv.DictWriter(csv_file, fieldnames=header.keys())
        writer.writeheader()
        [writer.writerow(flatten_entry(entry)) for entry in entries]

    return output_file


def flatten(schema: Schema, table_name, entry):
    flat = {}

    results = ExceptionAggregator(errors=[KeyError])

    for k, v in entry.items():
        column_key = (table_name, k)
        db_type = results.call(schema.columns.__getitem__, column_key).data_type
        flat[k] = flatten_value(db_type, v)
        # print("{} -[{}]-> {}".format(v, db_type, flat[k]))

    results.raise_aggregate()

    return flat


def flatten_value(db_type: DBType, value):
    null = lambda x: x if x is not None else 'null'
    noop = lambda x: x
    # X -> 'wx(q|w)'
    around = lambda w, x, q=None: ''.join((str(w), str(x), str(q or w)))
    quote = functools.partial(around, "'")
    array = compose(functools.partial(around, "{", q="}"),
                    ",".join,
                    functools.partial(map, str))

    strategies = {
        DBType.JSON: json.dumps,
        # [x0, ..., xN] -> '{x0, ..., xN}'
        DBType.ArrayOfInteger: array,
        DBType.ArrayOfLong: array,
        # [x0, ..., xN] -> '{'x0', ..., 'xN'}'
        DBType.ArrayOfString: compose(array,
                                      functools.partial(map, quote)),
    }

    strategy = strategies.get(db_type, null)
    print("Strategy: {}".format(strategy))

    return compose(null, strategy)(value)
