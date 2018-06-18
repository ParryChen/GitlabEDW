import os
import requests
import json

from elt.db import DB
from elt.utils import get_basic_auth
from sqlalchemy.orm import sessionmaker
from schema.charges import Charge

PAGE_SIZE = 100
API_ROOT = 'https://api.stripe.com/v1'

DB.setup()
engine = DB.engine()
Session = sessionmaker(bind=engine)
session = Session()
auth = get_basic_auth(os.getenv("STRIPE_API_KEY"), '')


class Extractor:
    def __init__(self, args, start_time: int, end_time: int):
        """
        :param args: cli args
        :param start_time: epoch int timestamp
        :param end_time: epoch int timestamp
        """
        self.args = args
        self.start_time = start_time
        self.end_time = end_time
        self.limit = PAGE_SIZE

    def get_charges(self):
        payload = {
            'limit': self.limit,
            'created[gt]': self.start_time,
            'created[lt]': self.end_time,
        }

        r = requests.get(
            API_ROOT + '/charges',
            params=payload,
            auth=auth,
        )
        # TODO: add pagination to collect all charges
        return r.json()['data']

    def get_customers(self):
        pass

    def get_products(self):
        pass

    @staticmethod
    def transform(item: dict, model) -> dict:
        """
        Main data transformation is happening here,
        1) Transforms item to the format expected by the DB
        2) Dictionary values are stored as JSON in the DB
        :param model: Model object that is being transformed - it must implement get_substitution_map()
        TODO: Better name item?
        :param item: instance of the dict to be transformed
        :return: items that are ready to be inserted to the DB
        """
        substitutions = model.get_substitution_map()
        if substitutions:
            for old_key, new_key in substitutions.items():
                item[new_key] = item.pop(old_key)
        charge_fields = model.get_data_fields()
        transformed_dict = {}
        for key, val in item.items():
            if key in charge_fields:
                transformed_dict[key] = val
                if type(val) == dict:
                    transformed_dict[key] = json.dumps(val)
        return transformed_dict

    def load(self):
        # Extracted from the Model, could be extracted from other sources (e.g. map file)
        for charge in self.get_charges():
            transformed_charge = self.transform(charge, Charge)
            session.add(
                Charge(**transformed_charge)
            )
        session.commit()
