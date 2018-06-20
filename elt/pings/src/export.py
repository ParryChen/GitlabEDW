import logging

from pings_client import PingsClient

def main():
    logging.basicConfig(format='%(asctime)s %(message)s',
                        datefmt='%m/%d/%Y %I:%M:%S %p',
                        level=logging.DEBUG)

    client = PingsClient(10)

    client.schema_apply()

    client.export()


if __name__ == '__main__':
    main()
