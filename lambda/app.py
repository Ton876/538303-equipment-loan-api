import json
import os
import uuid
from datetime import datetime, timezone

import boto3
from botocore.exceptions import ClientError

TABLE_NAME = os.environ.get("TABLE_NAME", "Equipment")
# DYNAMODB_ENDPOINT is only set when running against DynamoDB Local
ENDPOINT = os.environ.get("DYNAMODB_ENDPOINT") or None
table = boto3.resource("dynamodb", endpoint_url=ENDPOINT).Table(TABLE_NAME)

ALLOWED_STATUS = {"available", "borrowed"}


def respond(code, body):
    return {
        "statusCode": code,
        "headers": {"Content-Type": "application/json"},
        "body": json.dumps(body),
    }


def now():
    return datetime.now(timezone.utc).isoformat()


def parse_body(event):
    raw = event.get("body")
    if not raw:
        return {}
    try:
        data = json.loads(raw)
    except json.JSONDecodeError:
        return None
    return data if isinstance(data, dict) else None


def check_status(data):
    status = data.get("status")
    return status is None or status in ALLOWED_STATUS


def create_item(event):
    data = parse_body(event)
    if data is None:
        return respond(400, {"message": "body must be a JSON object"})
    name = data.get("name")
    if not isinstance(name, str) or not name.strip():
        return respond(400, {"message": "name is required"})
    if not check_status(data):
        return respond(400, {"message": "status must be available or borrowed"})

    item = {
        "id": str(uuid.uuid4()),
        "name": name.strip(),
        "category": data.get("category", ""),
        "status": data.get("status", "available"),
        "borrower": data.get("borrower", ""),
        "updatedAt": now(),
    }
    table.put_item(Item=item)
    return respond(201, item)


def get_item(item_id):
    result = table.get_item(Key={"id": item_id})
    item = result.get("Item")
    if not item:
        return respond(404, {"message": "equipment not found"})
    return respond(200, item)


def update_item(item_id, event):
    data = parse_body(event)
    if data is None:
        return respond(400, {"message": "body must be a JSON object"})
    if not check_status(data):
        return respond(400, {"message": "status must be available or borrowed"})

    # name and status are reserved words in DynamoDB, so use placeholders
    fields = {k: data[k] for k in ("name", "category", "status", "borrower") if k in data}
    if not fields:
        return respond(400, {"message": "nothing to update"})
    fields["updatedAt"] = now()

    names = {"#" + k: k for k in fields}
    values = {":" + k: v for k, v in fields.items()}
    expression = "SET " + ", ".join("#{0} = :{0}".format(k) for k in fields)

    try:
        result = table.update_item(
            Key={"id": item_id},
            UpdateExpression=expression,
            ExpressionAttributeNames=names,
            ExpressionAttributeValues=values,
            ConditionExpression="attribute_exists(id)",
            ReturnValues="ALL_NEW",
        )
    except ClientError as err:
        if err.response["Error"]["Code"] == "ConditionalCheckFailedException":
            return respond(404, {"message": "equipment not found"})
        raise
    return respond(200, result["Attributes"])


def delete_item(item_id):
    try:
        table.delete_item(
            Key={"id": item_id},
            ConditionExpression="attribute_exists(id)",
        )
    except ClientError as err:
        if err.response["Error"]["Code"] == "ConditionalCheckFailedException":
            return respond(404, {"message": "equipment not found"})
        raise
    return respond(200, {"message": "deleted", "id": item_id})


def handler(event, context):
    method = event["requestContext"]["http"]["method"]
    item_id = (event.get("pathParameters") or {}).get("id")

    if method == "POST" and not item_id:
        return create_item(event)
    if method == "GET" and item_id:
        return get_item(item_id)
    if method == "PUT" and item_id:
        return update_item(item_id, event)
    if method == "DELETE" and item_id:
        return delete_item(item_id)
    return respond(404, {"message": "route not found"})
