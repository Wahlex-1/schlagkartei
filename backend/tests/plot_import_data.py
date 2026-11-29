"""Synthetic pages of an FNN and a Weinbaukartei extract, as `pdftotext -bbox` reads them.

The column positions follow the real forms of Rhineland-Palatinate; all names, numbers
and areas are made up.
"""

from app.plots.importer.pdf import Page, Word, group_lines


def words(y: float, *cells: tuple[float, str]) -> list[Word]:
    """Words of one line; a cell's text is split into words a few points apart."""
    out = []
    for x, text in cells:
        at = x
        for part in text.split():
            out.append(Word(at, y, at + 5 * len(part), part))
            at += 5 * len(part) + 4
    return out


def page(*lines: list[Word]) -> Page:
    return group_lines([w for line in lines for w in line])


_FNN_PARCEL_HEADER = (
    (42, "Flurstücknummer"), (152, "Lage"), (262, "FS-Größe"), (322, "beantragte BF-Fläche"),
    (446, "KTA-Fläche"), (726, "NB"), (756, "FLIK"), (866, "Besitz"),
)  # fmt: skip


def fnn_parcel(
    y: float, key: str, site: str | None, size: str, claimed: str, holding: str
) -> list[Word]:
    cells = [(41, key), (290, size), (414, claimed), (474, claimed), (725, "Nein")]
    cells += [(755, "DEXXLI1110000001"), (865, holding), (954, "0.0000")]
    if site:
        cells.append((151, site))
    return words(y, *cells)


def fnn_pages(district: str) -> list[Page]:
    k = f"0107-{district}-000-"
    return [
        page(
            words(31, (20, "Flächen- und Nutzungsnachweis 2026")),
            words(58, (20, "Musterweingut GbR")),
            words(107, (22, "Schlag-"), (72, "Kulturart"), (122, "Code"), (152, "Kulturart")),
            # Arable plot 1: maize after winter wheat, two parcels.
            words(
                143,
                (21, "1"),
                (71, "115"),
                (121, "171"),
                (151, "Mais (ohne Silomais NC 411)"),
                (395, "1.4000"),
                (447, "0.0000"),
                (825, "2"),
            ),
            words(155, *_FNN_PARCEL_HEADER),
            fnn_parcel(167, k + "00106/000", "Am Test", "0.8100", "0.8100", "Pacht"),
            # A long Lage wraps above and below its parcel line.
            words(177, (151, "Im langen Gewann auf dem")),
            fnn_parcel(179, k + "00107/000", None, "0.8100", "0.5900", "Eigentum"),
            words(183, (151, "Berg")),
            # Plot 2: farmyard, not a plot.
            words(
                203,
                (21, "2"),
                (71, "981"),
                (121, "981"),
                (151, "Hof-, Wege- und Gebäudefläche"),
                (395, "0.0100"),
            ),
            words(215, *_FNN_PARCEL_HEADER),
            fnn_parcel(227, k + "00109/000", "Hof", "0.0100", "0.0100", "Eigentum"),
            # Plot 3: vineyard, its parcels come from the Weinbaukartei.
            words(
                247,
                (21, "3"),
                (71, "843"),
                (121, "843"),
                (151, "bestockte Rebfläche"),
                (395, "0.8100"),
                (447, "0.0000"),
            ),
            words(259, *_FNN_PARCEL_HEADER),
            fnn_parcel(271, k + "00100/000", "Am Hang", "0.8100", "0.8100", "Eigentum"),
        )
    ]


_WIP_HEAD = (
    words(26, (34, "EU-Weinbaukartei - Rebflächenverzeichnis")),
    words(49, (34, "2026")),
    words(
        103,
        (37, "■"),
        (53, "Gemarkung (Nr.)"),
        (166, "Flurstück"),
        (245, "Lage"),
        (392, "Größe"),
        (501, "WBK-Summe"),
    ),
    words(
        114,
        (53, "Rebsorte"),
        (166, "Unterlage"),
        (245, "Rodungsdatum"),
        (313, "Pflanzdatum"),
        (406, "m²"),
        (453, "EZG/GEN"),
        (501, "VM"),
        (522, "Q-Typ"),
        (551, "*"),
    ),
)


def wip_parcel(y: float, district: str, number: str, site: str, size: int) -> list[Word]:
    return words(
        y, (37, "■"), (53, "Testdorf"), (114, f"({district})"), (166, f"0-{number}"),
        (245, site), (380, str(size)), (404, "m²"), (522, str(size)), (547, "m²"),
    )  # fmt: skip


def wip_vine(y: float, variety: str, rootstock: str, planted: str, area: int) -> list[Word]:
    return words(
        y, (53, variety), (166, rootstock), (245, "R:-"), (311, "P:"), (323, planted),
        (379, str(area)), (404, "m²"), (522, "PFA"),
    )  # fmt: skip


def wip_pages(district: str) -> list[Page]:
    return [
        page(
            *_WIP_HEAD,
            # 100 and 101 are neighbours with the same planting: one plot.
            wip_parcel(143, district, "100/0", "Sonnenberg", 8100),
            wip_vine(155, "Weißer Riesling", "SO 4", "04/2015", 8100),
            wip_parcel(179, district, "101/0", "Sonnenberg", 8100),
            wip_vine(192, "Weißer Riesling", "SO 4", "04/2015", 8100),
            # 102/1: neighbour, but planted a year later.
            wip_parcel(215, district, "102/1", "Sonnenberg", 8100),
            wip_vine(228, "Weißer Riesling", "SO 4", "04/2016", 8100),
            # 103 carries two varieties; it continues on the next page.
            wip_parcel(251, district, "103/0", "Sonnenberg", 8100),
            wip_vine(264, "Blauer Spätburgunder", "SO 4", "04/2012", 3000),
        ),
        page(
            *_WIP_HEAD,
            wip_parcel(143, district, "103/0", "Sonnenberg", 8100),
            wip_vine(155, "Cabernet Blanc", "Binova", "05/2020", 5100),
            # 108 is far away: same planting as 100, but a plot of its own.
            wip_parcel(179, district, "108/0", "Sonnenberg", 8100),
            wip_vine(192, "Riesling", "SO 4", "04/2015", 8100),
        ),
    ]
