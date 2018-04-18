"""BizOps Zendesk Export
Usage:
  bizops-zendesk export [-S <SCHEMA>] [-T <TABLE_NAME>] [-d <DATABASE>] [-H <HOST>]
                        [-p <PORT>] [-u <USER>] [-W <PASSWORD>] [--days=<DAYS>]
                        [-b <START>] [-e <END>] -s (leads|activities)
                        [(-o db|[-o file] -F <OUTPUT_FILE>)]
                        [-t (created|updated)] [--nodelete] [-F OUTPUT_FILE]
  bizops-zendesk (-h|--help)


Use the Marketo Bulk Export to get Leads or Activities

Optional arguments:
  -h, --help            show this help message and exit
  -S SCHEMA, --schema SCHEMA
                        Database schema to use.
  -T TABLE_NAME, --table TABLE_NAME
                        Table to import the data to.
  -d DATABASE, --db DATABASE
                        Database to import the data to.
  -H HOST, --host HOST  Database host address.
  -p PORT, --port PORT  Database port.
  -u USER, --user USER  Specifies the user to connect to the database with.
  -W PASSWORD, --password PASSWORD
                        Specify password
  --days DAYS           Specify the number of preceding days from the current
                        time to get incremental records for. Only used for
                        lead records.
  -b START              The start date in the isoformat of 2018-01-01. This
                        will be formatted properly downstream.
  -e END                The end date in the isoformat of 2018-02-01. This will
                        be formatted properly downstream.
  -s {leads,activities}
                        Specifies either leads or activies records.
  -o {db,file}          Specifies the output store for the extracted data.
  -t {created,updated}  Specifies either created or updated. Use updated for
                        incremental pulls. Default is created.
  --nodelete            If argument is provided, the CSV file generated will
                        not be deleted.
  -F OUTPUT_FILE, --output-file OUTPUT_FILE
                        Specifies the output to write the output to. Implies
                        `-o file`.

"""
from elt.cli import OptionEnum


def main():
    print("Hello.")

main()
