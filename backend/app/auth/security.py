"""Password hashing, opaque tokens and access JWTs (docs/SPEC.md §6)."""

import hashlib
import hmac
import secrets
import uuid
from dataclasses import dataclass
from datetime import UTC, datetime, timedelta

import jwt
from argon2 import PasswordHasher
from argon2.exceptions import InvalidHashError, VerificationError

from app.models import UserRole

_password_hasher = PasswordHasher()  # argon2id with library defaults
# Verified against when the user does not exist, so timing does not reveal valid usernames.
_DUMMY_HASH = _password_hasher.hash(secrets.token_urlsafe(16))

JWT_ALGORITHM = "HS256"


def hash_password(password: str) -> str:
    return _password_hasher.hash(password)


def verify_password(password_hash: str | None, password: str) -> bool:
    try:
        return _password_hasher.verify(password_hash or _DUMMY_HASH, password) and bool(
            password_hash
        )
    except (VerificationError, InvalidHashError):
        return False


def hash_token(token: str) -> str:
    """Tokens are 32 random bytes, so a plain SHA-256 is sufficient for storage."""
    return hashlib.sha256(token.encode()).hexdigest()


def tokens_match(token_hash: str | None, candidate_hash: str) -> bool:
    return token_hash is not None and hmac.compare_digest(token_hash, candidate_hash)


def new_secret() -> str:
    return secrets.token_urlsafe(32)


def make_refresh_token(device_id: uuid.UUID) -> tuple[str, str]:
    """Return `(token, hash)`. The device id prefix lets the server find the device."""
    secret = new_secret()
    return f"{device_id}.{secret}", hash_token(secret)


def parse_refresh_token(token: str) -> tuple[uuid.UUID, str] | None:
    device_part, _, secret = token.partition(".")
    try:
        return uuid.UUID(device_part), hash_token(secret)
    except ValueError:
        return None


@dataclass(frozen=True)
class AccessClaims:
    user_id: uuid.UUID
    device_id: uuid.UUID
    role: UserRole


def create_access_token(
    claims: AccessClaims, secret: str, ttl_s: int, now: datetime | None = None
) -> str:
    now = now or datetime.now(UTC)
    payload = {
        "sub": str(claims.user_id),
        "did": str(claims.device_id),
        "role": claims.role.value,
        "typ": "access",
        "iat": now,
        "exp": now + timedelta(seconds=ttl_s),
    }
    return jwt.encode(payload, secret, algorithm=JWT_ALGORITHM)


class TokenExpiredError(Exception):
    pass


class TokenInvalidError(Exception):
    pass


def decode_access_token(token: str, secret: str) -> AccessClaims:
    try:
        payload = jwt.decode(
            token,
            secret,
            algorithms=[JWT_ALGORITHM],
            options={"require": ["sub", "did", "role", "exp", "typ"]},
        )
    except jwt.ExpiredSignatureError as exc:
        raise TokenExpiredError from exc
    except jwt.InvalidTokenError as exc:
        raise TokenInvalidError from exc
    if payload["typ"] != "access":
        raise TokenInvalidError
    try:
        return AccessClaims(
            user_id=uuid.UUID(payload["sub"]),
            device_id=uuid.UUID(payload["did"]),
            role=UserRole(payload["role"]),
        )
    except ValueError as exc:
        raise TokenInvalidError from exc
