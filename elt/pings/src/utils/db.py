import psycopg2
import os
import contextlib
import logging

from sqlalchemy import create_engine, MetaData
from sqlalchemy.orm import sessionmaker, scoped_session
from sqlalchemy.ext.declarative import declarative_base

class DB:
    # db_config dictionary with {'host', 'port', 'user', 'password', 'database'}
    def __init__(self, db_config):
        self.db_config = db_config

        self._connection = None
        self._connection = self.connect()
        self._engine = create_engine(self.engine_uri(), creator=self.connect)

        SystemModel = declarative_base(metadata=MetaData(schema='meltano'))
        Model = declarative_base()

        session_factory = sessionmaker()
        self.Session = scoped_session(session_factory)

        self.Session.configure(bind=self._engine)

    def connect(self):
        if self._connection is not None:
            return self._connection

        conn = psycopg2.connect(**self.db_config)
        return conn

    def engine(self):
        return self._engine

    def close(self):
        if self.engine is not None:
            self._engine.dispose()

    def engine_uri(self):
        return "postgresql://{user}:{password}@{host}:{port}/{database}".format(**self.db_config)

    @contextlib.contextmanager
    def open(self):
        """Provide a raw connection in a transaction."""
        connection = self.connect()

        try:
            yield connection
            connection.commit()
        except:
            logging.info("DB.open(): Exception was raised. Rolling back the transaction")
            connection.rollback()
            raise

    @contextlib.contextmanager
    def session(self):
        """Provide a transactional scope around a series of operations."""
        session = self.Session()
        try:
            yield session
            session.commit()
        except:
            logging.info("DB.session(): Exception was raised. Rolling back the transaction")
            session.rollback()
            raise
