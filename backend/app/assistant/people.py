"""Names of people never go to the provider (ADR-095).

Everyone is "Person N" towards the model; N follows the order the people were
created in (UUIDv7), so it stays the same across the requests of one chat. Names in
the person's own text are replaced before sending and put back into the answer.
"""

import re
import uuid
from collections import Counter

from app.models import User


class People:
    def __init__(self, users: list[User], me: uuid.UUID) -> None:
        ordered = sorted(users, key=lambda u: u.id)
        self.me = me
        self.users = {u.id: u for u in ordered}
        self.names = {u.id: u.display_name for u in ordered}
        self.ref_of = {u.id: f"Person {i}" for i, u in enumerate(ordered, start=1)}
        self.id_of = {ref: uid for uid, ref in self.ref_of.items()}
        self._names = self._name_patterns(ordered)
        self._refs = sorted(self.ref_of.items(), key=lambda kv: -len(kv[1]))

    def _name_patterns(self, users: list[User]) -> list[tuple[re.Pattern[str], str]]:
        """Full names first, then single name parts that only one person has."""
        parts = Counter(
            p.casefold() for u in users for p in set(u.display_name.split()) if len(p) >= 3
        )
        patterns: list[tuple[str, str]] = []
        for u in users:
            ref = self.ref_of[u.id]
            names = {u.display_name.strip()}
            names |= {p for p in u.display_name.split() if len(p) >= 3 and parts[p.casefold()] == 1}
            if u.username and len(u.username) >= 3:
                names.add(u.username)
            patterns += [(n, ref) for n in names if n]
        patterns.sort(key=lambda p: -len(p[0]))
        return [
            (re.compile(rf"(?<!\w){re.escape(name)}(?!\w)", re.IGNORECASE), ref)
            for name, ref in patterns
        ]

    def hide(self, text: str) -> str:
        for pattern, ref in self._names:
            text = pattern.sub(ref, text)
        return text

    def reveal(self, text: str) -> str:
        for uid, ref in self._refs:
            text = re.sub(rf"\b{re.escape(ref)}\b", self.names[uid], text)
        return text

    def ref(self, user_id: uuid.UUID | None) -> str | None:
        return None if user_id is None else self.ref_of.get(user_id)

    def resolve(self, ref: str) -> uuid.UUID | None:
        return self.id_of.get(ref.strip())
