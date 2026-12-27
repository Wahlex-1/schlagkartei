"""JSON written by PostgreSQL instead of Python (ADR-123).

Long lists (a first sync, all work entries, the cadastre map) used to become ORM
objects, then response models, then JSON; most of the time went into objects nobody
looked at. Here the database writes each row as JSON and the text goes out as it is.

Only for plain reading: the response model still names the fields, so the schema has
one source, but nothing is computed in Python. Numbers go out as JSON numbers, times
in UTC (`create_engine` fixes the time zone of the connection).
"""

from collections.abc import Iterable, Mapping
from typing import Any

from fastapi import Response
from geoalchemy2 import Geometry
from pydantic import BaseModel
from sqlalchemy import JSON, ColumnElement, Select, Text, cast, func, literal_column, select
from sqlalchemy.dialects.postgresql import aggregate_order_by
from sqlalchemy.ext.asyncio import AsyncSession

# Digits after the point of a degree: far below a millimetre, as exact as the stored value.
COORDINATE_DIGITS = 15


def json_object(columns: Mapping[str, Any]) -> ColumnElement[Any]:
    """One row as a JSON object; geometries as GeoJSON. Names come from the code, never
    from a request (they are written into the statement)."""
    parts: list[Any] = []
    for name, column in columns.items():
        if not name.isidentifier():
            raise ValueError(f"not a field name: {name}")
        parts.append(literal_column(f"'{name}'"))
        if isinstance(getattr(column, "type", None), Geometry):
            column = cast(func.ST_AsGeoJSON(column, COORDINATE_DIGITS), JSON)
        parts.append(column)
    return func.json_build_object(*parts, type_=JSON)


def model_object(out: type[BaseModel], source: Any, **replaced: Any) -> ColumnElement[Any]:
    """The fields of a response model, read from the columns of the same name."""
    return json_object(
        {
            name: replaced[name] if name in replaced else getattr(source, name)
            for name in out.model_fields
        }
    )


def children(out: type[BaseModel], source: Any, parent_id: Any) -> Any:
    """Sub-rows as one JSON array per parent, to be joined on `parent_id`."""
    return (
        select(
            parent_id.label("parent_id"),
            func.json_agg(
                aggregate_order_by(model_object(out, source), source.id), type_=JSON
            ).label("rows"),
        )
        .group_by(parent_id)
        .subquery()
    )


def or_empty(array: Any) -> ColumnElement[Any]:
    return func.coalesce(array, literal_column("'[]'::json"), type_=JSON)


def as_text(value: ColumnElement[Any]) -> ColumnElement[str]:
    """The JSON as text, so the driver does not parse it."""
    return cast(value, Text)


def json_array(rows: Iterable[str]) -> str:
    return f"[{','.join(rows)}]"


def json_response(body: str) -> Response:
    return Response(body, media_type="application/json")


async def json_list(session: AsyncSession, query: Select[Any]) -> Response:
    """`query` selects one `as_text` column."""
    return json_response(json_array(await session.scalars(query)))
