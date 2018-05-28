import argparse
import logging

from soap_api.netsuite_soap_client import NetsuiteClient
from soap_api.account import Account
from soap_api.test import test_client
from soap_api.utils.extract_transaction_type import extract_transaction_type
from soap_api.utils.transaction_backlog import transaction_backlog

from elt.cli import parser_db_conn, parser_date_window, parser_output, parser_logging
from elt.utils import setup_logging, setup_db
from elt.db import db_open
from elt.schema import schema_apply
from elt.error import with_error_exit_code
from export import extract
from enum import Enum


def action_export(args, only_transactions=False):
    extract(args, only_transactions)


def action_schema_apply(args):
    supported_entity_classes = NetsuiteClient.supported_entity_classes()

    with db_open() as db:
        for entity in supported_entity_classes:
            schema = entity.schema.describe_schema(args)
            schema_apply(db, schema)


def action_test(args):
    test_client(args)


def action_extract_type(args):
    extract_transaction_type(args)


def action_backlog(args):
    """
    Go back in time and fetch transactions not already fetched.
    """

    # Set the backlog range
    date_range = transaction_backlog(args)

    if date_range is not None:
        args.days = None
        args.start = date_range[0].isoformat()
        args.end  = date_range[1].isoformat()

        # Run the export script ONLY for Transactions
        action_export(args, only_transactions=True)

        # Run the extract type script
        action_extract_type(args)

        logging.info("Transaction BackLog completed Successfully")


class Action(Enum):
    EXPORT = ('export', action_export)
    APPLY_SCHEMA = ('apply_schema', action_schema_apply)
    TEST = ('test', action_test)
    EXTRACT_TYPE = ('extract_type', action_extract_type)
    BACKLOG = ('backlog', action_backlog)

    @classmethod
    def from_str(cls, name):
        return cls[name.upper()]

    def __str__(self):
        return self.value[0]

    def __call__(self, args):
        return self.value[1](args)


def parse():
    parser = argparse.ArgumentParser(
        description="Use the NetSuite API to retrieve account data.")

    parser_db_conn(parser)
    parser_date_window(parser)
    parser_output(parser)
    parser_logging(parser)

    parser.add_argument('action',
                        type=Action.from_str,
                        choices=list(Action),
                        default=Action.EXPORT,
                        help=("export: bulk export data into the output.\n"
                              "apply_schema: export the schema into a schema file.\n"
                              "test: test the netsuite client.\n"
                              "extract_type: extract the type for fetched Transactions.\n"
                              "backlog: fetch transactions not already fetched (requires --days arg)."))

    return parser.parse_args()

@with_error_exit_code
def execute(args):
    args.action(args)

def main():
    args = parse()
    setup_logging(args)
    setup_db(args)
    execute(args)

main()
