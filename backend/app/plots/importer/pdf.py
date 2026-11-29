"""Words of a PDF with their position, read with `pdftotext -bbox` (poppler-utils).

The forms of the agricultural administration are tables. Their columns are found by
the position of each word, which is more reliable than the spacing of a text export:
"Blauer Spätburgunder SO 4" is variety and rootstock in two columns.
"""

import html
import re
import subprocess
import tempfile
from dataclasses import dataclass
from pathlib import Path

from fastapi import status

from app.errors import ApiError

MAX_PDF_BYTES = 30 * 1024 * 1024
_TIMEOUT_S = 60
_PAGE = re.compile(r"<page\b[^>]*>(.*?)</page>", re.S)
_WORD = re.compile(
    r'<word xMin="([\d.]+)" yMin="([\d.]+)" xMax="([\d.]+)" yMax="[\d.]+">([^<]*)</word>'
)


@dataclass(frozen=True)
class Word:
    x: float
    y: float
    x_end: float
    text: str


@dataclass(frozen=True)
class Line:
    y: float
    words: tuple[Word, ...]

    @property
    def text(self) -> str:
        return " ".join(w.text for w in self.words)

    def between(self, left: float, right: float) -> list[Word]:
        """Words starting in the column from [left] to just before [right]."""
        return [w for w in self.words if left <= w.x < right]


Page = list[Line]


def parse_bbox(document: str) -> list[Page]:
    """The pages of a `pdftotext -bbox` export as lines of words from left to right."""
    pages = []
    for page in _PAGE.findall(document):
        words = [
            Word(float(x), float(y), float(x_end), html.unescape(text))
            for x, y, x_end, text in _WORD.findall(page)
        ]
        pages.append(group_lines(words))
    return pages


def group_lines(words: list[Word], tolerance: float = 3.0) -> Page:
    """Words a few points apart in height belong to one line."""
    lines: list[list[Word]] = []
    for word in sorted(words, key=lambda w: (w.y, w.x)):
        if lines and abs(lines[-1][0].y - word.y) <= tolerance:
            lines[-1].append(word)
        else:
            lines.append([word])
    return [Line(ws[0].y, tuple(sorted(ws, key=lambda w: w.x))) for ws in lines]


def read_pdf(data: bytes) -> list[Page]:
    if len(data) > MAX_PDF_BYTES:
        raise ApiError(status.HTTP_413_CONTENT_TOO_LARGE, "pdf_too_large")
    if not data.startswith(b"%PDF"):
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "pdf_unreadable")
    with tempfile.TemporaryDirectory() as tmp:
        source = Path(tmp) / "in.pdf"
        source.write_bytes(data)
        try:
            result = subprocess.run(  # noqa: S603 - fixed program, own temp file
                ["pdftotext", "-bbox", "-enc", "UTF-8", str(source), "-"],  # noqa: S607
                capture_output=True,
                timeout=_TIMEOUT_S,
                check=False,
            )
        except (OSError, subprocess.TimeoutExpired) as e:
            raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "pdf_unreadable") from e
    if result.returncode != 0:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "pdf_unreadable")
    return parse_bbox(result.stdout.decode("utf-8", errors="replace"))
