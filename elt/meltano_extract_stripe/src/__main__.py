import argparse
from datetime import datetime

from elt.cli import parser_db_conn, parser_date_window, parser_output, parser_logging, DateWindow
from elt.utils import setup_logging, setup_db
from elt.error import with_error_exit_code

from export import Extractor, engine
from schema import Base


def action_schema_apply():
    Base.metadata.create_all(engine)


def extract():
    date_window = DateWindow(args, formatter=datetime.timestamp)
    start_date, end_date = date_window.formatted_range()
    Extractor(args, int(start_date), int(end_date)).load()


ACTIONS = {
    'export':       extract,
    'apply_schema': action_schema_apply,
}


def parse():
    parser = argparse.ArgumentParser(
        description="Use the Stripe API to retrieve payment, data.")
    parser_db_conn(parser)
    parser_date_window(parser)
    parser_output(parser)
    parser_logging(parser)

    parser.add_argument(
        'action',
        type=str,
        choices=ACTIONS,
        default='export',
        help=("export: bulk export data into the output.\n"
              "apply_schema: export the schema into a schema file.")
    )

    return parser.parse_args()


args = parse()


def main():
    setup_logging(args)
    setup_db(args)
    action = ACTIONS.get(args.action)
    with_error_exit_code(
        action()
    )


main()
