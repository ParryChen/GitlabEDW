# import brand
# import group as group
# import group_membership as group_membership
# import organization as organization
# import organization_membership as organization_membership
# import tag as tag # doesn't work
# import ticket as ticket
# import ticket_event as ticket_event # doesn't work
# import ticket_field as ticket_field # doesn't work
# import user as user

from elt.schema import Schema
from elt.schema.serializers import MeltanoSerializer
from config import manifest_file_path

PG_SCHEMA = "zendesk"
INCREMENTAL_ENTITIES = ("tickets",)

def describe_schema(args) -> Schema:
    serializer = MeltanoSerializer(args.schema or PG_SCHEMA)

    with open(manifest_file_path(args), 'r') as reader:
        serializer.load(reader)

    return serializer.schema


def entity_url(endpoint, entity_name):
    if is_entity_incremental(entity_name):
        return "/".join([endpoint, "incremental", "{}.json".format(entity_name.lower())])

    return "/".join([endpoint, "{}.json".format(entity_name.lower())])


def is_entity_incremental(entity_name):
    return entity_name in INCREMENTAL_ENTITIES
