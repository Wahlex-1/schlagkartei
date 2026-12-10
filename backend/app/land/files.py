"""Scans and photos of agreements, stored once per SHA-256 (ADR-089)."""

import hashlib
import os
import uuid
from pathlib import Path

from fastapi import Request, status
from fastapi.responses import FileResponse

from app.errors import ApiError

MAX_BYTES = 40 * 1024 * 1024

# Recognised by their first bytes, not by what the client claims.
_SIGNATURES = (
    (b"%PDF-", "application/pdf"),
    (b"\xff\xd8\xff", "image/jpeg"),
    (b"\x89PNG\r\n\x1a\n", "image/png"),
)


def document_path(document_dir: str, sha256: str) -> Path:
    return Path(document_dir) / sha256[:2] / sha256


def content_type_of(body: bytes) -> str | None:
    for signature, kind in _SIGNATURES:
        if body.startswith(signature):
            return kind
    if body[4:12] in (b"ftypheic", b"ftypheix", b"ftypmif1"):
        return "image/heic"
    return None


async def read_body(request: Request) -> bytes:
    body = bytearray()
    async for part in request.stream():
        body += part
        if len(body) > MAX_BYTES:
            raise ApiError(status.HTTP_413_CONTENT_TOO_LARGE, "file_too_large")
    if not body:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "file_empty")
    return bytes(body)


def store(document_dir: str, body: bytes) -> str:
    """Writes the file unless it is there already; returns its SHA-256."""
    sha256 = hashlib.sha256(body).hexdigest()
    target = document_path(document_dir, sha256)
    if not target.is_file():
        target.parent.mkdir(parents=True, exist_ok=True)
        partial = target.with_suffix(f".{uuid.uuid4().hex}.part")
        partial.write_bytes(body)
        os.replace(partial, target)
    return sha256


def serve(document_dir: str, sha256: str, content_type: str, filename: str) -> FileResponse:
    path = document_path(document_dir, sha256)
    if not path.is_file():
        raise ApiError(status.HTTP_404_NOT_FOUND, "file_missing")
    return FileResponse(
        path,
        media_type=content_type,
        filename=filename,
        content_disposition_type="inline",
        headers={"Cache-Control": "private, max-age=31536000, immutable"},
    )
