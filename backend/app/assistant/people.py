"""Names of people never go to the provider (ADR-095).

Everyone is "Person N" towards the model; N follows the order the people were
created in (UUIDv7, deactivated people included), so it stays the same across requests
and the app can list who is who (ADR-098). Names in the person's own text are replaced
before sending and put back into the answer. Over the connector (ADR-098) nothing is
put back: Claude or ChatGPT show the answer themselves, so names stay hidden there.
"""

import re
import uuid
from collections import Counter

from app.models import User


class People:
    def __init__(self, users: list[User], me: uuid.UUID, *, reveal_names: bool = True) -> None:
        ordered = sorted(users, key=lambda u: u.id)
        self.me = me
        self.reveal_names = reveal_names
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
        """Names back into text from the model; over the connector the opposite, since
        everything returned goes back to Claude or ChatGPT: names become references."""
        if not self.reveal_names:
            return self.hide(text)
        for uid, ref in self._refs:
            text = re.sub(rf"\b{re.escape(ref)}\b", self.names[uid], text)
        return text

    def shown(self, user_id: uuid.UUID) -> str:
        """Name in the app's own chat, the reference over the connector."""
        return self.names[user_id] if self.reveal_names else self.ref_of[user_id]

    def ref(self, user_id: uuid.UUID | None) -> str | None:
        return None if user_id is None else self.ref_of.get(user_id)

    def resolve(self, ref: str) -> uuid.UUID | None:
        return self.id_of.get(ref.strip())
