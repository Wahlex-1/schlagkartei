"""Field boundaries for steering systems (ADR-090)."""

import io
import struct
import xml.etree.ElementTree as ET
import zipfile
from decimal import Decimal
from typing import Any

import pytest
from httpx import AsyncClient
from shapely.geometry import Polygon, box
from shapely.geometry.polygon import LinearRing

from app.guidance import shapefile
from app.guidance.formats import Field, GuidanceFormat, build_zip, safe_name
from tests.cadastre_data import square
from tests.conftest import AdminLogin
from tests.test_plots import create_plot, parcel_ref

EXPORT = "/api/v1/admin/guidance/export"


async def _boundaries(client: AsyncClient, admin: AdminLogin) -> dict[str, dict[str, Any]]:
    response = await client.get("/api/v1/admin/guidance/plots", headers=admin.headers)
    assert response.status_code == 200, response.text
    return {b["name"]: b for b in response.json()}


async def _export(
    client: AsyncClient, admin: AdminLogin, fmt: str, *plot_ids: str, part: tuple[str, ...] = ()
) -> Any:
    params: list[tuple[str, str]] = [("format", fmt)]
    params += [("plot_ids", p) for p in plot_ids]
    params += [("part_plot_ids", p) for p in part]
    return await client.get(EXPORT, params=params, headers=admin.headers)


def _files(response: Any) -> dict[str, bytes]:
    assert response.status_code == 200, response.text
    assert response.headers["content-type"] == "application/zip"
    with zipfile.ZipFile(io.BytesIO(response.content)) as archive:
        return {name: archive.read(name) for name in archive.namelist()}


def _taskdata_area(files: dict[str, bytes]) -> list[int]:
    root = ET.fromstring(files["TASKDATA/TASKDATA.XML"])  # noqa: S314 - our own output
    return [int(p.get("D", "0")) for p in root.iter("PFD")]


@pytest.mark.usefixtures("cadastre")
async def test_boundary_is_the_union_of_whole_parcels(
    client: AsyncClient, admin: AdminLogin
) -> None:
    # Outline drawn smaller than the two parcels: the export still uses the parcels.
    drawn = square(0, cols=2)
    drawn["coordinates"][0][1][0] -= 0.0005
    drawn["coordinates"][0][2][0] -= 0.0005
    plot = await create_plot(client, admin, "100", "101", name="Am Weg", geometry=drawn)

    boundary = (await _boundaries(client, admin))["Am Weg"]
    assert boundary["problem"] is None
    assert boundary["partial"] is False
    # the two neighbouring squares become one polygon without the line between them
    assert boundary["geometry"]["type"] == "MultiPolygon"
    assert len(boundary["geometry"]["coordinates"]) == 1
    assert boundary["area_m2"] == pytest.approx(16_220, rel=0.01)

    files = _files(await _export(client, admin, "isoxml", plot["id"]))
    root = ET.fromstring(files["TASKDATA/TASKDATA.XML"])  # noqa: S314
    assert root.get("VersionMajor") == "4"
    pfd = root.find("PFD")
    assert pfd is not None
    assert pfd.get("C") == "Am Weg"
    assert int(pfd.get("D", "0")) == pytest.approx(16_220, rel=0.01)
    plns = pfd.findall("PLN")
    assert [p.get("A") for p in plns] == ["1"]
    points = plns[0].findall("LSG/PNT")
    assert points[0].attrib == points[-1].attrib
    assert 49.1 < float(points[0].get("C", "0")) < 49.2  # north first
    assert 8.0 < float(points[0].get("D", "0")) < 8.1


@pytest.mark.usefixtures("cadastre")
async def test_partial_parcel_goes_out_whole_unless_asked(
    client: AsyncClient, admin: AdminLogin
) -> None:
    west_half = square(3)
    west_half["coordinates"][0][1][0] -= 0.0005
    west_half["coordinates"][0][2][0] -= 0.0005
    plot = await create_plot(
        client,
        admin,
        name="Halb",
        parcels=[parcel_ref("103", share_m2=4000)],
        geometry=west_half,
    )

    boundary = (await _boundaries(client, admin))["Halb"]
    assert boundary["partial"] is True
    assert boundary["parcels"][0]["partial"] is True
    assert boundary["part_area_m2"] == pytest.approx(boundary["area_m2"] / 2, rel=0.02)

    whole = _taskdata_area(_files(await _export(client, admin, "isoxml", plot["id"])))
    part = _taskdata_area(
        _files(await _export(client, admin, "isoxml", plot["id"], part=(plot["id"],)))
    )
    assert part[0] == pytest.approx(whole[0] / 2, rel=0.02)


@pytest.mark.usefixtures("cadastre")
async def test_plot_without_parcels_stops_the_export(
    client: AsyncClient, admin: AdminLogin
) -> None:
    good = await create_plot(client, admin, "100", name="Gut")
    drawn = await create_plot(client, admin, name="Nur gezeichnet", parcels=[], geometry=square(5))

    listed = (await _boundaries(client, admin))["Nur gezeichnet"]
    assert listed["problem"] == "no_parcels"
    assert listed["geometry"] is None
    assert listed["outline"]["type"] == "MultiPolygon"
    response = await _export(client, admin, "shapefile", good["id"], drawn["id"])
    assert response.status_code == 422
    assert response.json() == {"code": "guidance_no_parcels", "message": "Nur gezeichnet"}


@pytest.mark.usefixtures("cadastre")
async def test_every_format_packs_its_folders(client: AsyncClient, admin: AdminLogin) -> None:
    a = await create_plot(client, admin, "100", name="Süd/Hang")
    b = await create_plot(client, admin, "102/1", name="Süd/Hang")
    ids = (a["id"], b["id"])

    trimble = _files(await _export(client, admin, "trimble", *ids))
    assert "AgGPS/Data/Betrieb/Betrieb/Sued_Hang/Boundary.shp" in trimble
    assert "AgGPS/Data/Betrieb/Betrieb/Sued_Hang_2/Boundary.dbf" in trimble
    cnh = _files(await _export(client, admin, "cnh", *ids))
    assert {n for n in cnh if n.endswith(".shp")} == {
        "Shapefile/Sued_Hang.shp",
        "Shapefile/Sued_Hang_2.shp",
    }
    kml = _files(await _export(client, admin, "kml", *ids))
    (name,) = kml
    assert name.endswith(".kml")
    assert kml[name].count(b"<Placemark>") == 2


@pytest.mark.usefixtures("cadastre")
async def test_fendt_writes_one_field_zip_like_the_terminal(
    client: AsyncClient, admin: AdminLogin
) -> None:
    a = await create_plot(client, admin, "100", "101", name="Süd/Hang")
    b = await create_plot(client, admin, "102/1", name="Süd/Hang")

    outer = _files(await _export(client, admin, "fendt", a["id"], b["id"]))
    assert set(outer) == {"Field_Sued_Hang.zip", "Field_Sued_Hang_2.zip"}
    with zipfile.ZipFile(io.BytesIO(outer["Field_Sued_Hang_2.zip"])) as archive:
        inner = {name: archive.read(name) for name in archive.namelist()}
    assert set(inner) == {
        "Field_Sued_Hang_2.ini",
        "TASKDATA/TASKDATA.XML",
        "TASKDATA/LINKLIST.XML",
    }

    ini = dict(
        line.split("=", 1) for line in inner["Field_Sued_Hang_2.ini"].decode().splitlines()[1:]
    )
    assert ini["ExportFormat"] == "Iso"
    assert ini["NAME"] == "Süd/Hang"
    assert ini["TYPE"] == "12"
    links = ET.fromstring(inner["TASKDATA/LINKLIST.XML"])  # noqa: S314 - our own output
    by_id = {lnk.get("A"): lnk.get("B") for lnk in links.iter("LNK")}
    assert by_id["PFD1"] == ini["UUID"]
    assert ini["UUID"][0] + ini["UUID"][-1] == "{}"

    task = ET.fromstring(inner["TASKDATA/TASKDATA.XML"])  # noqa: S314 - our own output
    assert task.find("CTR") is None
    (pfd,) = task.iter("PFD")
    assert pfd.get("C") == "Süd/Hang"
    (pln,) = pfd.iter("PLN")
    assert (pln.get("A"), pln.get("E")) == ("1", "PLN1")
    assert "PLN1" in by_id
    ring = [(float(p.get("D", 0)), float(p.get("C", 0))) for p in pln.iter("PNT")]
    assert _ring_is_clockwise(ring)
    (afe,) = task.iter("AFE")
    assert (afe.get("A"), afe.get("D")) == ("LINKLIST.XML", "1")

    # The same plot keeps its UUID, so the terminal sees the same field again.
    again = _files(await _export(client, admin, "fendt", b["id"]))
    with zipfile.ZipFile(io.BytesIO(again["Field_Sued_Hang.zip"])) as archive:
        assert f"UUID={ini['UUID']}".encode() in archive.read("Field_Sued_Hang.ini")


async def test_staff_may_not_export(client: AsyncClient, admin: AdminLogin) -> None:
    response = await client.get("/api/v1/admin/guidance/plots")
    assert response.status_code == 401


def _ring_is_clockwise(coords: list[tuple[float, float]]) -> bool:
    return not LinearRing(coords).is_ccw


def test_shapefile_layout() -> None:
    outer = box(8.0, 49.0, 8.01, 49.01)
    with_hole = Polygon(outer.exterior.coords, [box(8.002, 49.002, 8.004, 49.004).exterior.coords])
    files = shapefile.write(
        [with_hole, outer],
        [shapefile.Column("NAME", "C", 20), shapefile.Column("HA", "N", 8, 2)],
        [["Kühäcker", Decimal("1.234")], ["B", None]],
    )
    shp, shx, dbf = files["shp"], files["shx"], files["dbf"]

    (code,) = struct.unpack(">i", shp[:4])
    (length,) = struct.unpack(">i", shp[24:28])
    version, kind = struct.unpack("<ii", shp[28:36])
    assert (code, version, kind) == (9994, 1000, 5)
    assert length * 2 == len(shp)
    assert struct.unpack(">i", shx[24:28])[0] * 2 == len(shx) == 100 + 2 * 8

    # first record: two rings, outer clockwise, hole counter-clockwise
    offset, _ = struct.unpack(">ii", shx[100:108])
    content = shp[offset * 2 + 8 :]
    parts, points = struct.unpack("<ii", content[36:44])
    assert (parts, points) == (2, 10)
    starts = struct.unpack("<2i", content[44:52])
    xy = [struct.unpack("<2d", content[52 + 16 * i : 68 + 16 * i]) for i in range(points)]
    assert _ring_is_clockwise(xy[starts[0] : starts[1]])
    assert not _ring_is_clockwise(xy[starts[1] :])

    records, header_length, record_length = struct.unpack("<IHH", dbf[4:12])
    assert (records, record_length) == (2, 1 + 20 + 8)
    first = dbf[header_length : header_length + record_length]
    assert first == b" " + "Kühäcker".encode("cp1252").ljust(20) + b"    1.23"
    assert dbf[-1:] == b"\x1a"
    assert files["prj"].startswith(b'GEOGCS["GCS_WGS_1984"')


def test_safe_names() -> None:
    assert safe_name("Große Äcker / Süd") == "Grosse Aecker _ Sued"
    assert safe_name("???") == "Feld"


def test_zip_of_each_format_opens() -> None:
    field = Field("A", None, "Testdorf 1", Decimal(100), box(8.0, 49.0, 8.001, 49.001))
    for fmt in GuidanceFormat:
        with zipfile.ZipFile(io.BytesIO(build_zip(fmt, [field], "Weingut"))) as archive:
            assert archive.testzip() is None
