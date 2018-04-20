import os
import requests
import json
import functools
import csv

from tempfile import NamedTemporaryFile
from datetime import datetime
from requests.auth import HTTPBasicAuth
from elt.utils import compose
from elt.schema import DBType, Schema, ExceptionAggregator, AggregateException
from schema.ticket import describe_schema, table_name as ticket_table_name


USER = "{}/token".format(os.getenv("ZENDESK_EMAIL"))
TOKEN = os.getenv("ZENDESK_API_TOKEN")
ENDPOINT = os.getenv("ZENDESK_ENDPOINT")


def get_auth():
    return HTTPBasicAuth(USER, TOKEN)


def export(args):
    tickets_url = "{}/incremental/tickets.json".format(ENDPOINT)
    payload = {
        "start_time": datetime.utcnow().timestamp() - 60*60*60
    }

    response = requests.get(tickets_url,
                           auth=get_auth(),
                           params=payload)

    envelope = response.json();

    with NamedTemporaryFile(mode="w", delete=not args.nodelete) as f:
        f.write(json.dumps(envelope))
        print("Wrote response at {}".format(f.name))

    print("Found {} tickets.".format(envelope['count']))
    try:
        flatten_csv(args, envelope['tickets'])
    except AggregateException as e:
        [print(ex) for ex in e.exceptions]


def flatten_csv(args, entries):
    schema = describe_schema(args)
    table_name = ticket_table_name(args)
    output_file = args.output_file or "tickets-{}.csv".format(datetime.utcnow().timestamp())
    flatten_entry = functools.partial(flatten, schema, table_name)

    header = entries[0]
    with open(output_file, 'w') as csv_file:
        writer = csv.DictWriter(csv_file, fieldnames=header.keys())
        writer.writeheader()
        [writer.writerow(flatten_entry(entry)) for entry in entries]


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
    noop = lambda x: x

    # X -> 'wx(q|w)'
    around = lambda w, x, q=None: ''.join((str(w), str(x), str(q or w)))
    quote = functools.partial(around, "'")
    array = functools.partial(around, "{", q="}")

    strategies = {
        DBType.JSON: json.dumps,
        # [x0, ..., xN] -> '{x0, ..., xN}'
        DBType.ArrayOfID: compose(quote,
                                  array,
                                  ",".join,
                                  functools.partial(map, str)),
        # [x0, ..., xN] -> '{'x0', ..., 'xN'}'
        DBType.ArrayOfString: compose(quote,
                                      array,
                                      ",".join,
                                      functools.partial(map, quote)),
    }

    strategy = strategies.get(db_type, noop)
    print("Strategy: {}".format(strategy))

    return strategy(value)
