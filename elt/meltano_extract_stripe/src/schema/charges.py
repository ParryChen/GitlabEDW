from sqlalchemy import Column
from sqlalchemy.sql.sqltypes import String, Boolean, JSON, Integer
from schema import Base


class Charge(Base):
    __tablename__ = 'charges'
    id = Column(String, primary_key=True)
    amount = Column(Integer)
    amount_refunded = Column(Integer)
    application = Column(String)
    application_fee = Column(String)
    balance_transaction = Column(String)
    captured = Column(Boolean)
    created = Column(Integer)
    currency = Column(String)
    customer = Column(String)
    description = Column(String)
    destination = Column(String)
    dispute = Column(String)
    failure_code = Column(String)
    failure_message = Column(String)
    invoice = Column(String)
    charge_metadata = Column(JSON)
    on_behalf_of = Column(String)
    order = Column(String)
    outcome = Column(JSON)
    paid = Column(Boolean)
    receipt_number = Column(String)
    refunded = Column(Boolean)
    refunds = Column(JSON)
    review = Column(String)
    statement_descriptor = Column(String)
    status = Column(String)
    transfer = Column(String)
    transfer_group = Column(String)

    # TODO: these methods could be used with the map file to identify input/output data field names
    @classmethod
    def get_data_fields(cls):
        return [attr for attr in cls.__dict__ if not attr.startswith('_')]

    @staticmethod
    def get_substitution_map():
        return {
            'metadata': 'charge_metadata',
        }
