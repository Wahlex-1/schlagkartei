"""Photo files of alerts and defects, stored once per SHA-256 (ADR-038, ADR-039).

The description arrives by sync push; the raw JPEG follows by PUT and is
checked against it.
"""

import hashlib
import os
import uuid
from pathlib import Path
from typing import Any

from fastapi import Request, Response, status
from fastapi.responses import FileResponse

from app.auth.deps import Principal
from app.errors import ApiError
from app.models import UserRole
from app.sync.registry import PHOTO_MAX_BYTES


def photo_path(photo_dir: str, sha256: str) -> Path:
    return Path(photo_dir) / sha256[:2] / f"{sha256}.jpg"


async def store_photo(
    photo: Any, request: Request, principal: Principal, photo_dir: str
) -> Response:
    """Stores the file of a described photo; repeating it is harmless."""
    if photo is None:
        raise ApiError(status.HTTP_404_NOT_FOUND, "photo_unknown")
    if photo.created_by != principal.user.id and principal.user.role != UserRole.admin:
        raise ApiError(status.HTTP_403_FORBIDDEN, "forbidden")
    target = photo_path(photo_dir, photo.sha256)
    if target.is_file():
        return Response(status_code=status.HTTP_204_NO_CONTENT)
    body = bytearray()
    async for part in request.stream():
        body += part
        if len(body) > PHOTO_MAX_BYTES:
            raise ApiError(status.HTTP_413_CONTENT_TOO_LARGE, "photo_too_large")
    if len(body) != photo.size_bytes or hashlib.sha256(body).hexdigest() != photo.sha256:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "photo_mismatch")
    if not body.startswith(b"\xff\xd8\xff"):
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "photo_not_jpeg")
    target.parent.mkdir(parents=True, exist_ok=True)
    partial = target.with_suffix(f".{uuid.uuid4().hex}.part")
    partial.write_bytes(body)
    os.replace(partial, target)
    return Response(status_code=status.HTTP_204_NO_CONTENT)


def serve_photo(sha256: str, photo_dir: str) -> FileResponse:
    path = photo_path(photo_dir, sha256)
    if not path.is_file():
        # Described by sync, the file is still on its way from the device.
        raise ApiError(status.HTTP_404_NOT_FOUND, "photo_missing")
    return FileResponse(
        path,
        media_type="image/jpeg",
        headers={"Cache-Control": "private, max-age=31536000, immutable"},
    )
