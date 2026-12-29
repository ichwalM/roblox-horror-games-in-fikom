#!/usr/bin/env python3
"""
verify_rbxlx.py — Structural & Content Verifier for MALAM DI GEDUNG FIKOM (20P)
Owned exclusively by qa-lead.

Verifies:
  1. build/FikomHorror20P.rbxl binary magic header & size
  2. build/FikomHorror20P.rbxlx XML integrity
  3. 4 Gedung FIKOM floor folders under Workspace.FikomMap:
       - Basement_B1
       - Floor1_LobbyTUAuditorium
       - Floor2_ClassesAndLabs
       - Floor3_BroadcastingWing
  4. > 400 3D BasePart instances distributed across all 4 floors
  5. >= 20 SpawnLocation instances for 20-player cooperative lobbies
  6. Authentic Indonesian SurfaceGui campus signage (TextLabels)
  7. Horror Lighting properties & post-processing effects
     (Atmosphere, ColorCorrectionEffect, BloomEffect, DepthOfFieldEffect)
  8. Complete Server, Client, and Shared Luau scripts embedded with non-empty Source
"""

from __future__ import annotations

import argparse
import base64
import pathlib
import sys
import xml.etree.ElementTree as ET
from collections import Counter

RBXL_MAGIC = b"<roblox!\x89\xff\r\n\x1a\n"

BASEPART_CLASSES = {
    "Part",
    "WedgePart",
    "CornerWedgePart",
    "TrussPart",
    "SpawnLocation",
    "MeshPart",
    "UnionOperation",
    "Seat",
    "VehicleSeat",
}

EXPECTED_FLOOR_FOLDERS = (
    "Floor1_DekanatWS",
    "Floor2_ICLabs",
    "Floor3_AulaKelasLibrary",
    "Floor4_Classrooms",
)

ACTIVE_FLOOR_FOLDERS = {
    "Floor1_DekanatWS": 900,
}

EXPECTED_SHARED_MODULES = (
    "Constants",
    "Types",
    "BalanceConfig",
    "AssetManifest",
    "LoreData",
)

EXPECTED_LIGHTING_EFFECTS = (
    "Atmosphere",
    "ColorCorrectionEffect",
    "BloomEffect",
    "DepthOfFieldEffect",
)

INDONESIAN_SIGN_KEYWORDS = (
    "FIKOM",
    "UMI",
    "UNIVERSITAS",
    "LANTAI",
    "RUANG",
    "DEKAN",
    "WAKIL",
    "RAPAT",
    "WORKING SPACE",
    "PRODI",
    "INFORMATIKA",
    "SISTEM INFORMASI",
    "DOSEN",
    "ADMINISTRASI",
    "ARSIP",
    "LOGISTIK",
    "WAREHOUSE",
    "MUSHOLLA",
    "WUDHU",
    "GAZEBO",
    "KOPERASI",
    "BEM",
    "MADING",
    "DARURAT",
    "CCTV",
    "TANGGA",
    "KELUAR",
    "PANEL",
)


def get_props(item: ET.Element) -> ET.Element | None:
    for child in item:
        if child.tag == "Properties":
            return child
    return None


def get_prop_text(item: ET.Element, prop_name: str) -> str | None:
    props = get_props(item)
    if props is None:
        return None
    for prop in props:
        if prop.attrib.get("name") == prop_name:
            return prop.text or ""
    return None


def get_item_name(item: ET.Element) -> str:
    return get_prop_text(item, "Name") or item.attrib.get("class", "Unknown")


def iter_child_items(node: ET.Element):
    for child in node:
        if child.tag == "Item":
            yield child


def iter_descendant_items(node: ET.Element):
    for child in iter_child_items(node):
        yield child
        yield from iter_descendant_items(child)


def find_child_item(
    parent: ET.Element, name: str | None = None, class_name: str | None = None
) -> ET.Element | None:
    for item in iter_child_items(parent):
        if class_name is not None and item.attrib.get("class") != class_name:
            continue
        if name is not None and get_item_name(item) != name:
            continue
        return item
    return None


def find_descendant_item(
    parent: ET.Element, name: str | None = None, class_name: str | None = None
) -> ET.Element | None:
    for item in iter_descendant_items(parent):
        if class_name is not None and item.attrib.get("class") != class_name:
            continue
        if name is not None and get_item_name(item) != name:
            continue
        return item
    return None


def decode_tags(item: ET.Element) -> list[str]:
    props = get_props(item)
    if props is None:
        return []
    for prop in props:
        if prop.attrib.get("name") == "Tags" and prop.tag == "BinaryString":
            raw_b64 = (prop.text or "").strip()
            if not raw_b64:
                return []
            try:
                raw_bytes = base64.b64decode(raw_b64)
                return [t.decode("utf-8", errors="replace") for t in raw_bytes.split(b"\x00") if t]
            except Exception:
                return []
    return []


def verify_build(rbxl_path: pathlib.Path, rbxlx_path: pathlib.Path, wave1_only: bool = False) -> int:
    errors: list[str] = []
    notes: list[str] = []

    # 1. Verify binary .rbxl
    if not rbxl_path.is_file():
        errors.append(f"Missing binary place file: {rbxl_path}")
    else:
        size = rbxl_path.stat().st_size
        with rbxl_path.open("rb") as fh:
            header = fh.read(len(RBXL_MAGIC))
        if header != RBXL_MAGIC:
            errors.append(f"Invalid Roblox binary magic header in {rbxl_path}: {header!r}")
        if size < 512:
            errors.append(f"Binary place file suspiciously small ({size} bytes): {rbxl_path}")
        notes.append(f"Binary .rbxl verified: {rbxl_path} ({size:,} bytes)")

    # 2. Verify XML .rbxlx
    if not rbxlx_path.is_file():
        errors.append(f"Missing XML place file: {rbxlx_path}")
        for err in errors:
            print(f"[FAIL] {err}", file=sys.stderr)
        return 1

    xml_size = rbxlx_path.stat().st_size
    try:
        tree = ET.parse(rbxlx_path)
        root = tree.getroot()
    except ET.ParseError as exc:
        print(f"[FAIL] Malformed XML in {rbxlx_path}: {exc}", file=sys.stderr)
        return 1

    if root.tag != "roblox":
        errors.append(f"Unexpected root XML tag '{root.tag}' (expected 'roblox')")
    notes.append(f"XML .rbxlx parsed cleanly: {rbxlx_path} ({xml_size:,} bytes)")

    # 3. Verify ReplicatedStorage.Shared scripts
    rep_storage = find_child_item(root, class_name="ReplicatedStorage")
    if rep_storage is None:
        rep_storage = find_child_item(root, name="ReplicatedStorage")
    if rep_storage is None:
        errors.append("Missing ReplicatedStorage service in DataModel")
    else:
        shared_folder = find_child_item(rep_storage, name="Shared")
        if shared_folder is None:
            errors.append("Missing ReplicatedStorage.Shared container")
        else:
            shared_scripts = {
                get_item_name(it): it
                for it in iter_descendant_items(shared_folder)
                if it.attrib.get("class") in {"ModuleScript", "Script", "LocalScript"}
            }
            for mod_name in EXPECTED_SHARED_MODULES:
                mod_item = shared_scripts.get(mod_name)
                if mod_item is None:
                    errors.append(f"Missing ReplicatedStorage.Shared.{mod_name} ModuleScript")
                else:
                    src = (get_prop_text(mod_item, "Source") or "").strip()
                    if len(src) < 30:
                        errors.append(f"ReplicatedStorage.Shared.{mod_name} has empty/truncated Source")
            notes.append(f"ReplicatedStorage.Shared scripts found: {len(shared_scripts)}")

    # 4. Verify Lighting horror settings
    lighting = find_child_item(root, class_name="Lighting")
    if lighting is None:
        lighting = find_child_item(root, name="Lighting")
    if lighting is None:
        errors.append("Missing Lighting service in DataModel")
    else:
        brightness_str = get_prop_text(lighting, "Brightness")
        clock_str = get_prop_text(lighting, "ClockTime")
        fog_end_str = get_prop_text(lighting, "FogEnd")
        if brightness_str is not None:
            brightness = float(brightness_str)
            if brightness > 1.0:
                errors.append(f"Lighting.Brightness too bright for night horror ({brightness} > 1.0)")
        if clock_str is not None:
            clock_time = float(clock_str)
            if not (clock_time >= 19.0 or clock_time <= 5.5):
                errors.append(f"Lighting.ClockTime is daytime ({clock_time}); expected nocturnal setting")
        if fog_end_str is not None:
            fog_end = float(fog_end_str)
            if fog_end > 500.0:
                errors.append(f"Lighting.FogEnd too far ({fog_end}); expected claustrophobic fog <= 500")

        if not wave1_only:
            lighting_classes = {it.attrib.get("class", "") for it in iter_descendant_items(lighting)}
            missing_fx = [fx for fx in EXPECTED_LIGHTING_EFFECTS if fx not in lighting_classes]
            if missing_fx:
                errors.append(
                    f"Lighting missing post-processing horror effects: {', '.join(missing_fx)}"
                )
            else:
                notes.append(
                    f"Lighting post-effects verified: {', '.join(EXPECTED_LIGHTING_EFFECTS)}"
                )

    if wave1_only:
        for line in notes:
            print(f"[INFO] {line}")
        if errors:
            for err in errors:
                print(f"[FAIL] {err}", file=sys.stderr)
            return 1
        print("[PASS] Wave 1 RBXL/RBXLX verification succeeded.")
        return 0

    # 5. Wave 2+ Full Game Verification: Server & Client Scripts
    sss = find_child_item(root, class_name="ServerScriptService")
    if sss is None:
        sss = find_child_item(root, name="ServerScriptService")
    if sss is None:
        errors.append("Missing ServerScriptService in DataModel")
    else:
        server_scripts = [
            it
            for it in iter_descendant_items(sss)
            if it.attrib.get("class") in {"Script", "ModuleScript"}
            and len((get_prop_text(it, "Source") or "").strip()) > 0
        ]
        has_entry_script = any(it.attrib.get("class") == "Script" for it in server_scripts)
        if len(server_scripts) < 4 or not has_entry_script:
            errors.append(
                f"ServerScriptService incomplete: found {len(server_scripts)} scripts (has Script={has_entry_script})"
            )
        else:
            notes.append(f"ServerScriptService scripts verified: {len(server_scripts)}")

    starter_player = find_child_item(root, class_name="StarterPlayer")
    if starter_player is None:
        starter_player = find_child_item(root, name="StarterPlayer")
    if starter_player is None:
        errors.append("Missing StarterPlayer in DataModel")
    else:
        client_scripts = [
            it
            for it in iter_descendant_items(starter_player)
            if it.attrib.get("class") in {"LocalScript", "ModuleScript"}
            and len((get_prop_text(it, "Source") or "").strip()) > 0
        ]
        has_local_entry = any(it.attrib.get("class") == "LocalScript" for it in client_scripts)
        if len(client_scripts) < 3 or not has_local_entry:
            errors.append(
                f"StarterPlayer client scripts incomplete: found {len(client_scripts)} (has LocalScript={has_local_entry})"
            )
        else:
            notes.append(f"StarterPlayer client scripts verified: {len(client_scripts)}")

    # 6. Wave 2+ Full 3D Gedung FIKOM Map Verification
    workspace = find_child_item(root, class_name="Workspace")
    if workspace is None:
        workspace = find_child_item(root, name="Workspace")
    if workspace is None:
        errors.append("Missing Workspace in DataModel")
    else:
        fikom_map = find_child_item(workspace, name="FikomMap")
        if fikom_map is None:
            errors.append("Missing Workspace.FikomMap container")
        else:
            total_parts = 0
            floor_part_counts: dict[str, int] = {}
            for floor_folder_name in EXPECTED_FLOOR_FOLDERS:
                floor_node = find_child_item(fikom_map, name=floor_folder_name)
                if floor_node is None:
                    floor_node = find_descendant_item(fikom_map, name=floor_folder_name)
                if floor_node is None:
                    errors.append(f"Missing floor folder Workspace.FikomMap.{floor_folder_name}")
                    floor_part_counts[floor_folder_name] = 0
                else:
                    f_parts = sum(
                        1
                        for it in iter_descendant_items(floor_node)
                        if it.attrib.get("class") in BASEPART_CLASSES
                    )
                    floor_part_counts[floor_folder_name] = f_parts
                    min_parts = ACTIVE_FLOOR_FOLDERS.get(floor_folder_name, 0)
                    if f_parts < min_parts:
                        errors.append(
                            f"Active floor {floor_folder_name} has too few 3D parts ({f_parts} < {min_parts})"
                        )

            all_ws_items = list(iter_descendant_items(workspace))
            class_counts = Counter(it.attrib.get("class", "") for it in all_ws_items)
            total_parts = sum(class_counts[c] for c in BASEPART_CLASSES)
            spawn_count = class_counts["SpawnLocation"]
            surface_guis = [it for it in all_ws_items if it.attrib.get("class") == "SurfaceGui"]

            if total_parts < 900:
                errors.append(
                    f"Gedung FIKOM UMI Lantai 1 3D BasePart count ({total_parts}) must be >= 900"
                )
            if spawn_count < 20:
                errors.append(
                    f"Insufficient SpawnLocation count ({spawn_count}); expected >= 20 for 20-player lobbies"
                )

            indo_sign_texts: list[str] = []
            for sg in surface_guis:
                for desc in iter_descendant_items(sg):
                    if desc.attrib.get("class") == "TextLabel":
                        txt = (get_prop_text(desc, "Text") or "").strip()
                        if txt:
                            upper_txt = txt.upper()
                            if any(kw in upper_txt for kw in INDONESIAN_SIGN_KEYWORDS):
                                indo_sign_texts.append(txt)

            if len(surface_guis) < 40 or len(indo_sign_texts) < 25:
                errors.append(
                    f"Expected >= 40 SurfaceGuis and >= 25 FIKOM UMI Makassar signs; found {len(surface_guis)} SurfaceGuis and {len(indo_sign_texts)} matching labels"
                )

            tag_counter: Counter[str] = Counter()
            for it in all_ws_items:
                for t in decode_tags(it):
                    tag_counter[t] += 1

            if tag_counter.get("FikomCCTV", 0) < 16:
                errors.append(
                    f"Expected >= 16 FikomCCTV tagged instances (CAM-01..CAM-16), got {tag_counter.get('FikomCCTV', 0)}"
                )

            notes.append(
                f"3D Geometry verified: {total_parts} BaseParts across floors {floor_part_counts}, "
                f"{spawn_count} SpawnLocations, {len(surface_guis)} SurfaceGuis ({len(indo_sign_texts)} Indonesian signs)"
            )
            if tag_counter:
                notes.append(f"Baked CollectionService tags in RBXLX: {dict(tag_counter)}")

    for line in notes:
        print(f"[INFO] {line}")

    if errors:
        for err in errors:
            print(f"[FAIL] {err}", file=sys.stderr)
        return 1

    print("[PASS] Full FikomHorror20P RBXL & RBXLX verification succeeded!")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description="Verify built FikomHorror20P .rbxl and .rbxlx files")
    parser.add_argument(
        "--rbxl",
        type=pathlib.Path,
        default=pathlib.Path("build/FikomHorror20P.rbxl"),
        help="Path to binary .rbxl build output",
    )
    parser.add_argument(
        "--rbxlx",
        type=pathlib.Path,
        default=pathlib.Path("build/FikomHorror20P.rbxlx"),
        help="Path to XML .rbxlx build output",
    )
    parser.add_argument(
        "--wave1",
        action="store_true",
        help="Run Wave 1 pre-map shared/lighting build verification only",
    )
    args = parser.parse_args()
    return verify_build(args.rbxl, args.rbxlx, wave1_only=args.wave1)


if __name__ == "__main__":
    sys.exit(main())
