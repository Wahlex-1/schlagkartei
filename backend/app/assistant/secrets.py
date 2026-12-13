"""Encryption of the provider's API key at rest (ADR-095).

The Fernet key is derived from JWT_SECRET, which every installation has in its .env
already; a restore from the backup needs that .env anyway. Changing JWT_SECRET makes
the stored key unreadable: the farm manager enters it again.
"""

import base64

from cryptography.fernet import Fernet, InvalidToken
from cryptography.hazmat.primitives import hashes
from cryptography.hazmat.primitives.kdf.hkdf import HKDF

_INFO = b"schlagkartei assistant api key v1"


def _fernet(jwt_secret: str) -> Fernet:
    key = HKDF(algorithm=hashes.SHA256(), length=32, salt=None, info=_INFO).derive(
        jwt_secret.encode()
    )
    return Fernet(base64.urlsafe_b64encode(key))


def encrypt_key(api_key: str, jwt_secret: str) -> str:
    return _fernet(jwt_secret).encrypt(api_key.encode()).decode()


def decrypt_key(token: str, jwt_secret: str) -> str | None:
    """The key, or None if it was encrypted under another JWT_SECRET."""
    try:
        return _fernet(jwt_secret).decrypt(token.encode()).decode()
    except InvalidToken:
        return None


def key_hint(api_key: str) -> str:
    return "…" + api_key[-4:]
