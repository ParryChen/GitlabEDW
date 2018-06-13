#!/usr/bin/env python3
import os
import psycopg2
import psycopg2.sql

from psycopg2.sql import SQL
from enum import Enum


class Roles(str, Enum):
    CLOUDSQLSUPERUSER = 'cloudsqlsuperuser'
    ANALYTICS = 'analytics'
    READONLY = 'readonly'
    LOOKER = 'looker'
    DBT = 'dbt'
    GITLAB = 'gitlab'


class User:
    @classmethod
    def create(self, _tuple):
        return self(*_tuple)

    def __init__(self, name, login, memberof=[]):
        self.name = name
        self.login = login
        self.memberof = set(memberof)

    def member_of(self, role):
        return role in self.memberof

    def __str__(self):
        return self.name


def set_role(cursor, user: User):
    """
    Apply the login to the user
    """
    result = 'OK'

    try:
        cursor.execute(
            psycopg2.sql.SQL("SET ROLE {}").format(
                psycopg2.sql.Identifier(Roles.DBT.value)
            )
        )

    except psycopg2.Error as e:
        result = e.pgerror

    return (user, result)


def db_config():
    return {
        'host': os.getenv('PG_ADDRESS'),
        'port': os.getenv('PG_PORT'),
        'database': os.getenv('PG_DATABASE'),
        'user': os.getenv('PG_USERNAME'),
        'password': os.getenv('PG_PASSWORD'),
    }


def main():

    with psycopg2.connect(**db_config()) as db:
        with db.cursor() as cursor:
            applied_roles = set_role(cursor, Roles.GITLAB)

            for role, result in applied_roles:
                print("Changed role to dbt for {} → {}.".format(role, result))


if __name__ == "__main__":
    main()
