"""Configure Ada Research v1.0 release export presets (Quest Android + Windows Desktop).

Applies locked v1.0 release identity & permissions to export_presets.cfg without
storing any keystore passwords in git:
  - App Name      : Ada Research
  - Package ID    : org.adaresearch.voidtower
  - Version       : 1.0.0-rc1 (code 25)
  - Icons         : Ada Research Omega-star suite (commons/branding/)
  - Permissions   : ZERO RECORD_AUDIO, ZERO MANAGE/READ/WRITE_EXTERNAL_STORAGE, ZERO INTERNET
  - Presets       : [preset.0] Android Quest + [preset.2] Windows Desktop (x86_64, desktop_default)
"""
import argparse
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]
PRESET_PATH = ROOT / "export_presets.cfg"

EXTRA_EXCLUDES = [
    "presentations/*", "presentations/**",
    "exports/*", "exports/**",
    "export/*", "export/**",
    "ada_the_research/*", "ada_the_research/**",
    "adaresearch/*", "adaresearch/**",
    "backups/*", "backups/**",
    "build/*", "build/**",
    "_archive/*", "_archive/**",
    "outputs/*", "outputs/**",
    "user_capture_test/*", "user_capture_test/**",
    "formal/*", "formal/**",
    "commons/maps/*/images/*", "commons/maps/*/images/**",
]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--version-code", type=int, default=None, help="Android version/code (default: keep current)")
    parser.add_argument("--version-name", type=str, default=None, help="Release version/name (default: keep current)")
    args = parser.parse_args()

    raw = PRESET_PATH.read_text(encoding="utf-8")
    p1_idx = raw.index("[preset.1]")
    p2_idx = raw.find("[preset.2]")
    p0 = raw[:p1_idx]
    p1 = raw[p1_idx:p2_idx] if p2_idx != -1 else raw[p1_idx:]

    cur_code = int(re.search(r'^version/code=(\d+)$', p0, re.M).group(1))
    cur_name = re.search(r'^version/name="([^"]+)"$', p0, re.M).group(1)
    ver_code = args.version_code if args.version_code is not None else cur_code
    ver_name = args.version_name if args.version_name is not None else cur_name

    # 1. Update [preset.0] (Android Quest)
    m_ex = re.search(r'^exclude_filter="(.*)"$', p0, re.M)
    assert m_ex, "Missing exclude_filter in [preset.0]"
    ex_list = sorted(set(filter(None, m_ex.group(1).split(","))) | set(EXTRA_EXCLUDES))
    p0 = re.sub(r'^exclude_filter=".*"$', 'exclude_filter="' + ",".join(ex_list) + '"', p0, flags=re.M)

    subs = [
        (r'^version/code=\d+$', f"version/code={ver_code}"),
        (r'^version/name=".*"$', f'version/name="{ver_name}"'),
        (r'^package/unique_name=".*"$', 'package/unique_name="org.adaresearch.voidtower"'),
        (r'^package/name=".*"$', 'package/name="Ada Research"'),
        (r'^launcher_icons/main_192x192=".*"$', 'launcher_icons/main_192x192="res://commons/branding/ada_icon_192.png"'),
        (r'^launcher_icons/adaptive_foreground_432x432=".*"$', 'launcher_icons/adaptive_foreground_432x432="res://commons/branding/ada_icon_adaptive_fg_432.png"'),
        (r'^launcher_icons/adaptive_background_432x432=".*"$', 'launcher_icons/adaptive_background_432x432="res://commons/branding/ada_icon_adaptive_bg_432.png"'),
        (r'^launcher_icons/adaptive_monochrome_432x432=".*"$', 'launcher_icons/adaptive_monochrome_432x432="res://commons/branding/ada_icon_adaptive_mono_432.png"'),
        (r'^permissions/custom_permissions=.*$', "permissions/custom_permissions=PackedStringArray()"),
        (r'^permissions/internet=.*$', "permissions/internet=false"),
        (r'^permissions/manage_external_storage=.*$', "permissions/manage_external_storage=false"),
        (r'^permissions/read_external_storage=.*$', "permissions/read_external_storage=false"),
        (r'^permissions/record_audio=.*$', "permissions/record_audio=false"),
        (r'^permissions/write_external_storage=.*$', "permissions/write_external_storage=false"),
    ]
    for pat, rep in subs:
        p0, n = re.subn(pat, rep, p0, flags=re.M)
        assert n == 1, f"Expected 1 match for {pat}, got {n}"

    # 2. Build [preset.2] (Windows Desktop x86_64) sharing the exact lean boundary + desktop_default
    win_excl = sorted(set(ex_list) | {"android/*", "android/**"})
    win_excl_str = ",".join(win_excl)
    p2 = (
        '\n[preset.2]\n\n'
        'name="AdaResearchWindows"\n'
        'platform="Windows Desktop"\n'
        'runnable=true\n'
        'advanced_options=false\n'
        'dedicated_server=false\n'
        'custom_features="quest_game,desktop_default"\n'
        'export_filter="all_resources"\n'
        'include_filter="*.md,*.json"\n'
        f'exclude_filter="{win_excl_str}"\n'
        'export_path="build/windows/AdaResearch.exe"\n'
        'patches=PackedStringArray()\n'
        'patch_delta_encoding=false\n'
        'patch_delta_compression_level_zstd=19\n'
        'patch_delta_min_reduction=0.1\n'
        'patch_delta_include_filters="*"\n'
        'patch_delta_exclude_filters=""\n'
        'encryption_include_filters=""\n'
        'encryption_exclude_filters=""\n'
        'seed=0\n'
        'encrypt_pck=false\n'
        'encrypt_directory=false\n'
        'script_export_mode=2\n\n'
        '[preset.2.options]\n\n'
        'custom_template/debug=""\n'
        'custom_template/release=""\n'
        'debug/export_console_wrapper=0\n'
        'binary_format/embed_pck=false\n'
        'texture_format/s3tc_bptc=true\n'
        'texture_format/etc2_astc=false\n'
        'shader_baker/enabled=false\n'
        'binary_format/architecture="x86_64"\n'
        'codesign/enable=false\n'
        'application/modify_resources=false\n'
        'application/icon="res://commons/branding/ada_research.ico"\n'
        'application/console_wrapper_icon=""\n'
        'application/icon_interpolation=4\n'
        'application/file_version="1.0.0.0"\n'
        'application/product_version="1.0.0.0"\n'
        'application/company_name="Ada Research"\n'
        'application/product_name="Ada Research"\n'
        'application/file_description="Ada Research — The Void Tower"\n'
        'application/copyright="Ada Research"\n'
        'application/trademarks=""\n'
        'application/export_angle=0\n'
        'application/export_d3d12=0\n'
        'application/d3d12_agility_sdk_multiarch=true\n'
        'ssh_remote_deploy/enabled=false\n'
    )

    PRESET_PATH.write_text(p0 + p1.rstrip() + "\n" + p2, encoding="utf-8")
    print(f"UPDATED export_presets.cfg OK! preset.0 exclusions={len(ex_list)}, preset.2 exclusions={len(win_excl)}")


if __name__ == "__main__":
    main()
