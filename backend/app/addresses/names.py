"""Rules for the names farms pick, e.g. weingut-mueller.open-schlagkartei.de (ADR-101)."""

import re
from enum import StrEnum

NAME = re.compile(r"^[a-z0-9](?:[a-z0-9-]{1,38}[a-z0-9])$")

# Names of the project itself and words that would make a name look official or like
# someone else's login page.
RESERVED = frozenset(
    {
        "admin", "adressen", "android", "api", "app", "apps", "assets", "auth", "autoconfig",
        "autodiscover", "beta", "blog", "cdn", "dashboard", "demo", "dev", "dns", "doc", "docs",
        "download", "downloads", "email", "forschung", "ftp", "git", "help", "hilfe", "imap",
        "info", "ios", "kontakt", "login", "mail", "mx", "news", "ns", "ns1", "ns2", "pop",
        "pop3", "research", "root", "schlagkartei", "open-schlagkartei", "secure", "server",
        "shop", "smtp", "staging", "static", "status", "support", "test", "update", "updates",
        "web", "webmail", "wiki", "www",
    }
)  # fmt: skip
BLOCKED_PARTS = (
    "amazon", "apple", "bank", "basf", "bayer", "bvl", "datev", "ebay", "facebook", "google",
    "icloud", "microsoft", "netflix", "outlook", "passwort", "password", "paypal", "raiffeisen",
    "sparkasse", "volksbank", "whatsapp", "xn--",
)  # fmt: skip


class Refusal(StrEnum):
    invalid = "invalid"
    reserved = "reserved"
    taken = "taken"


def normalise(raw: str) -> str:
    """Lower case, umlauts spelt out, spaces and underscores as hyphens."""
    name = raw.strip().lower()
    for a, b in (("ä", "ae"), ("ö", "oe"), ("ü", "ue"), ("ß", "ss"), (" ", "-"), ("_", "-")):
        name = name.replace(a, b)
    return name


def key(name: str) -> str:
    """What makes two names the same: weingut-mueller and weingutmueller are one."""
    return name.replace("-", "")


def check(name: str) -> Refusal | None:
    """Why a normalised name cannot be had at all, regardless of who has it."""
    if not NAME.match(name) or "--" in name:
        return Refusal.invalid
    if name in RESERVED or key(name) in {key(r) for r in RESERVED}:
        return Refusal.reserved
    if any(part in name for part in BLOCKED_PARTS):
        return Refusal.reserved
    return None
