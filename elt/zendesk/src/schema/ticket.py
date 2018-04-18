from elt.schema import Schema, Column, DBType


PG_SCHEMA = 'zdsk'
PG_TABLE = 'tickets'
PRIMARY_KEY = 'id' # TODO: confirm


def describe_schema(args) -> Schema:
    table_name = args.table_name or PG_TABLE
    table_schema = args.schema or PG_SCHEMA

    # curry the Column object
    column = lambda column_name, data_type, is_nullable=True: Column(table_schema=args.schema,
                                                                     table_name=table_name,
                                                                     column_name=column_name,
                                                                     data_type=data_type.value,
                                                                     is_nullable=is_nullable)

    return Schema(table_schema, [
        column("id",                     DBType.Integer),
        column("url",                    DBType.String),
        column("external_id",            DBType.String),
        column("type",                   DBType.String),
        column("subject",                DBType.String),
        column("raw_subject",            DBType.String),
        column("description",            DBType.String),
        column("priority",               DBType.String),
        column("status",                 DBType.String),
        column("recipient",              DBType.String),
        column("requester_id",           DBType.Integer, is_nullable=False),
        column("submitter_id",           DBType.Integer),
        column("assignee_id",            DBType.Integer),
        column("organization_id",        DBType.Integer),
        column("group_id",               DBType.Integer),
        column("collaborator_ids",       DBType.ArrayOfID),
        column("collaborators",          DBType.ArrayOfString),
        column("follower_ids",           DBType.ArrayOfID),
        column("forum_topic_id",         DBType.Integer),
        column("problem_id",             DBType.Integer),
        column("has_incidents",          DBType.Boolean),
        column("due_at",                 DBType.Date),
        column("tags",                   DBType.ArrayOfString),
        column("via",                    DBType.JSON),
        column("custom_fields",          DBType.JSON),
        column("satisfaction_rating",    DBType.JSON),
        column("sharing_agreement_ids",  DBType.ArrayOfID),
        column("followup_ids",           DBType.ArrayOfID),
        column("via_followup_source_id", DBType.Integer),
        column("macro_ids",              DBType.ArrayOfID),
        column("ticket_form_id",         DBType.Integer),
        column("brand_id",               DBType.Integer),
        column("allow_channelback",      DBType.Boolean),
        column("is_public",              DBType.Boolean),
        column("created_at",             DBType.Date),
        column("updated_at",             DBType.Date),
    ])
