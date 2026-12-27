#!/usr/bin/env python3
"""Syntax/header audit for the UE5 C++ sources. Does not require Unreal Engine."""

from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1] / "Source"
ERRORS: list[str] = []


def audit_header(path: Path) -> None:
    text = path.read_text(encoding="utf-8")
    if "UCLASS" in text or "USTRUCT" in text or "UENUM" in text:
        if "GENERATED_BODY()" not in text and "GENERATED_USTRUCT_BODY()" not in text:
            ERRORS.append(f"{path}: reflected type missing GENERATED_BODY()")
        includes = re.findall(r'#include\s+"([^"]+)"', text)
        generated = [i for i in includes if i.endswith(".generated.h")]
        if not generated:
            ERRORS.append(f"{path}: reflected header missing .generated.h include")
        elif includes[-1] != generated[-1]:
            ERRORS.append(f"{path}: .generated.h must be the last include")
        if "UCLASS" in text and "HD2DTACTICAL_API" not in text:
            ERRORS.append(f"{path}: UCLASS missing HD2DTACTICAL_API")
    if re.search(r"\bUCLASS\b", text) and "GENERATED_BODY()" not in text:
        ERRORS.append(f"{path}: UCLASS without GENERATED_BODY()")
        if re.search(r"UCLASS\s*\(\s*\)\s*;", text):
            ERRORS.append(f"{path}: UCLASS() followed by stray semicolon")


def audit_cpp(path: Path) -> None:
    text = path.read_text(encoding="utf-8")
    header = path.with_suffix(".h")
    if header.exists() and f'#include "{header.name}"' not in text and path.name != "HD2DTactical.cpp":
        # Core .cpp files include their own headers; UE modules should too.
        if "Core" not in str(path):
            ERRORS.append(f"{path}: missing include of {header.name}")


def main() -> int:
    headers = list(ROOT.rglob("*.h"))
    cpps = list(ROOT.rglob("*.cpp"))
    if not headers or not cpps:
        print("No UE sources found", file=sys.stderr)
        return 1
    for header in headers:
        audit_header(header)
    for cpp in cpps:
        audit_cpp(cpp)
    required = [
        ROOT.parent / "HD2DTactical.uproject",
        ROOT / "HD2DTactical.Target.cs",
        ROOT / "HD2DTacticalEditor.Target.cs",
        ROOT / "HD2DTactical" / "HD2DTactical.Build.cs",
    ]
    for item in required:
        if not item.exists():
            ERRORS.append(f"missing {item}")

    uproject = ROOT.parent / "HD2DTactical.uproject"
    if uproject.exists() and '"EngineAssociation": "5.7"' not in uproject.read_text(encoding="utf-8"):
        ERRORS.append(f"{uproject}: EngineAssociation must be 5.7")

    for target in (ROOT / "HD2DTactical.Target.cs", ROOT / "HD2DTacticalEditor.Target.cs"):
        if not target.exists():
            continue
        text = target.read_text(encoding="utf-8")
        if "DefaultBuildSettings = BuildSettingsVersion.V6;" not in text:
            ERRORS.append(f"{target}: DefaultBuildSettings must be BuildSettingsVersion.V6")
        if "IncludeOrderVersion = EngineIncludeOrderVersion.Latest;" not in text and "IncludeOrderVersion = EngineIncludeOrderVersion.Unreal5_7;" not in text:
            ERRORS.append(f"{target}: IncludeOrderVersion must be Latest or Unreal5_7")
    if ERRORS:
        print("AUDIT FAILED")
        for err in ERRORS:
            print(" ", err)
        return 1
    print(f"AUDIT OK  headers={len(headers)} cpps={len(cpps)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
