#!/usr/bin/env python3
"""Validate the material snapshot without third-party dependencies."""

import datetime
import json
import math
import re
import sys
from pathlib import Path
from urllib.parse import urlparse


ROOT = Path(__file__).resolve().parents[1]
ID = re.compile(r"^[a-z0-9]+(?:-[a-z0-9]+)*$")
VERSION = re.compile(r"^[0-9]+\.[0-9]+\.[0-9]+$")


def fail(message):
    raise ValueError(message)


def unique_object(pairs):
    result = {}
    for key, value in pairs:
        if key in result:
            fail(f"duplicate JSON key: {key}")
        result[key] = value
    return result


def text(obj, key, context):
    value = obj.get(key)
    if not isinstance(value, str) or not value.strip():
        fail(f"{context}: {key} must be a nonempty string")
    return value


def identifier(obj, context):
    value = text(obj, "id", context)
    if not ID.fullmatch(value):
        fail(f"{context}: invalid id {value!r}")
    return value


def validate(path):
    with path.open(encoding="utf-8") as file:
        data = json.load(file, object_pairs_hook=unique_object)
    if not isinstance(data, dict):
        fail("catalog must be an object")
    if type(data.get("schema_version")) is not int or data["schema_version"] != 1:
        fail("unsupported schema_version")
    if not VERSION.fullmatch(text(data, "catalog_version", "catalog")):
        fail("catalog_version must be major.minor.patch")
    if data.get("conductivity_unit") != "W/(m K)":
        fail("conductivity_unit must be W/(m K)")
    sources = data.get("sources")
    materials = data.get("materials")
    if not isinstance(sources, list) or not sources:
        fail("sources must be a nonempty array")
    if not isinstance(materials, list) or not materials:
        fail("materials must be a nonempty array")

    source_ids = set()
    for source in sources:
        if not isinstance(source, dict):
            fail("source must be an object")
        source_id = identifier(source, "source")
        if source_id in source_ids:
            fail(f"duplicate source id: {source_id}")
        source_ids.add(source_id)
        for key in ("citation", "revision", "license"):
            text(source, key, source_id)
        for key in ("url", "license_url"):
            value = text(source, key, source_id)
            parsed = urlparse(value)
            if parsed.scheme != "https" or not parsed.netloc:
                fail(f"{source_id}: {key} must be an HTTPS URL")
        date = text(source, "accessed", source_id)
        try:
            if datetime.date.fromisoformat(date).isoformat() != date:
                fail(f"{source_id}: accessed must be YYYY-MM-DD")
        except ValueError:
            fail(f"{source_id}: accessed must be YYYY-MM-DD")

    material_ids = set()
    for material in materials:
        if not isinstance(material, dict):
            fail("material must be an object")
        material_id = identifier(material, "material")
        if material_id in material_ids:
            fail(f"duplicate material id: {material_id}")
        material_ids.add(material_id)
        for key in ("name", "category", "status", "conditions", "limitations", "source_record"):
            text(material, key, material_id)
        if text(material, "source_id", material_id) not in source_ids:
            fail(f"{material_id}: unknown source_id")
        value = material.get("conductivity")
        if type(value) not in (int, float) or not math.isfinite(value) or value <= 0:
            fail(f"{material_id}: conductivity must be finite and positive")
    print(f"Valid catalog: {len(materials)} materials, {len(sources)} sources")


if __name__ == "__main__":
    try:
        if len(sys.argv) > 2:
            fail("usage: validate_materials.py [catalog.json]")
        validate(Path(sys.argv[1]) if len(sys.argv) == 2 else ROOT / "assets/materials.json")
    except (OSError, ValueError, json.JSONDecodeError) as error:
        print(f"Invalid catalog: {error}", file=sys.stderr)
        sys.exit(1)
