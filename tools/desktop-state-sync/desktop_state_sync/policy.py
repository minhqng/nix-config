"""Default-deny schema-aware policy, asset classifier, and privacy sanitizer."""

from __future__ import annotations

import json
import re
import shutil
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any

from .paths import (
    NOCTALIA_ASSET_TOKEN,
    REPO_WALLPAPER_TOKEN,
    SYNCED_WALLPAPER_TOKEN,
    SyncPaths,
    discover_repo_wallpapers_root,
)

ALLOWED_WALLPAPER_EXTENSIONS = frozenset({".png", ".jpg", ".jpeg", ".webp", ".avif", ".gif", ".bmp", ".svg"})
MAX_SYNCED_WALLPAPER_BYTES = 25 * 1024 * 1024
MAX_CUSTOM_PALETTE_BYTES = 256 * 1024
SAFE_PALETTE_NAME_RE = re.compile(r"^[A-Za-z0-9._-]+$")
IMAGE_TOKEN_RE = re.compile(r"^@(?:REPO_WALLPAPERS|SYNCED_WALLPAPER|NOCTALIA_ASSET)@(?:/[A-Za-z0-9._-]+)+$")

SECRET_PATTERNS: tuple[tuple[str, re.Pattern[str]], ...] = (
    ("private_key_pem", re.compile(r"-----BEGIN (?:RSA |OPENSSH |EC |DSA |PGP )?PRIVATE KEY-----")),
    ("github_token", re.compile(r"\b(?:ghp|gho|ghu|ghs|ghr)_[A-Za-z0-9]{20,}\b")),
    ("github_fine_grained_token", re.compile(r"\bgithub_pat_[A-Za-z0-9_]{20,}\b")),
    ("gitlab_token", re.compile(r"\bglpat-[A-Za-z0-9_-]{20,}\b")),
    ("aws_access_key", re.compile(r"\b(?:AKIA|ASIA)[0-9A-Z]{16}\b")),
    ("slack_token", re.compile(r"\bxox[baprs]-[A-Za-z0-9-]{10,}\b")),
    ("google_api_key", re.compile(r"\bAIza[0-9A-Za-z_-]{35}\b")),
    ("openai_key", re.compile(r"\bsk-(?:proj|live|test)-[A-Za-z0-9_-]{20,}\b")),
    ("credential_url", re.compile(r"https?://[^\s/:@]+:[^\s/@]+@")),
    ("calendar_ics_url", re.compile(r"https?://[^\s]+\.ics(?:[?#]|$)", re.IGNORECASE)),
)

# Top-level sections that always remain Layer A / local private and are never exported.
NOCTALIA_DENIED_ROOTS: dict[str, tuple[str, str]] = {
    "hooks": ("DENY_EXECUTABLE_HOOK", "Shell hooks remain declarative/non-synced for security"),
    "storage": ("DENY_SYSTEM_SECURITY", "Storage/automount policy remains Layer A"),
    "keybinds": ("DENY_DECLARATIVE_BASELINE", "Global compositor/shell keybinds remain Layer A"),
    "plugins": ("DENY_UNTRUSTED_CODE", "Plugin sources and trust policy remain Layer A"),
    "plugin_settings": ("DENY_UNTRUSTED_PLUGIN_STATE", "Plugin settings may contain secrets/tokens"),
    "calendar": ("DENY_PRIVATE_DATA", "Calendar accounts and URLs remain local-only"),
    "idle": ("DENY_SYSTEM_SECURITY", "Idle lock/suspend timers remain Layer A security policy"),
    "include": ("DENY_EXECUTABLE_OR_PATH", "Arbitrary TOML includes are not portable"),
    "config": ("DENY_TEMPLATE_CONFIG", "Template color files are managed outside settings overrides"),
}

NOCTALIA_THEME_ALLOWED = frozenset(
    {
        "source",
        "builtin",
        "community_palette",
        "custom_palette",
        "wallpaper_scheme",
        "mode",
        "shell_mode",
        "pure_black_dark",
        "terminal_colors",
        "sync_color_scheme",
    }
)
NOCTALIA_THEME_TEMPLATES_ALLOWED = frozenset(
    {
        "enable_builtin_templates",
        "builtin_ids",
        "enable_community_templates",
        "community_ids",
    }
)

NOCTALIA_LOCKSCREEN_ALLOWED = frozenset(
    {
        "dnd",
        "blurred_desktop",
        "transition",
        "transition_duration",
        "edge_smoothness",
        "blur_intensity",
        "tint_intensity",
        "tint_color",
        "wallpaper",
        "monitors",
    }
)
NOCTALIA_LOCKSCREEN_DENIED = frozenset(
    {"enabled", "lock_before_suspend", "grace_period_seconds", "fingerprint", "allow_empty_password"}
)

NOCTALIA_SHELL_ALLOWED_SCALARS = frozenset(
    {
        "corner_radius_scale",
        "button_borders",
        "input_borders",
        "popup_borders",
        "popup_shadows",
        "card_borders",
        "show_close_buttons",
        "font_family",
        "lang",
        "panel_anchor_bar",
        "password_style",
        "app_icon_color",
        "time_format",
        "date_format",
        "readline_shortcuts",
        "settings_show_advanced",
        "settings_expand_all_groups",
        "settings_window_translucent",
        "show_location",
        "screen_time_enabled",
        "screen_time_colorize_icons",
        "shared_gl_context",
        "disable_mipmaps",
        "circular_avatar",
        "niri_overview_type_to_launch_enabled",
        "umbriel_overview_type_to_launch_enabled",
        "umbriel_audio_provider_enabled",
        "niri_overview_close_on_launch_enabled",
        "umbriel_overview_close_on_launch_enabled",
        "polkit_colorize_icons",
    }
)
NOCTALIA_SHELL_ALLOWED_TABLES: dict[str, frozenset[str] | None] = {
    "animation": frozenset({"enabled", "speed"}),
    "shadow": None,
    "panel": frozenset(
        {
            "transparency_mode",
            "borders",
            "border_color",
            "border_width",
            "shadow",
            "list_item_background",
            "wallpaper_show_names",
            "floating_layer",
            "launcher_placement",
            "clipboard_placement",
            "control_center_placement",
            "wallpaper_placement",
            "session_placement",
            "polkit_placement",
            "launcher_position",
            "clipboard_position",
            "control_center_position",
            "wallpaper_position",
            "session_position",
            "polkit_position",
            "floating_offset",
            "open_near_click_control_center",
            "open_near_click_launcher",
            "open_near_click_clipboard",
            "open_near_click_wallpaper",
            "open_near_click_session",
        }
    ),
    "launcher": frozenset(
        {
            "layout",
            "width",
            "search_position",
            "default_view",
            "auto_paste",
            "categories",
            "category_icons_only",
            "show_navigation_labels",
            "show_settings_button",
            "show_session_button",
            "show_icons",
            "colorize_icons",
            "show_app_origin_indicator",
            "compact",
            "app_grid",
            "show_app_actions",
            "track_usage",
            "sort_by_usage",
            "ignore_mouse",
            "pinned",
            "fetch_exchange_rates",
            "provider_prefix",
            "providers",
            "panels",
        }
    ),
    "window_switcher": frozenset(
        {
            "style",
            "mru",
            "show_caption",
            "show_count",
            "show_app_icon",
            "colorize_icons",
            "show_all_outputs",
            "current_workspace_only",
        }
    ),
    "screen_corners": frozenset({"enabled", "size"}),
    "keyboard_layout": frozenset({"custom_labels"}),
    "mpris": frozenset({"blacklist"}),
    "screenshot": frozenset(
        {
            "save_to_file",
            "copy_to_clipboard",
            "freeze_screen",
            "confirm_region",
            "remember_last_region",
            "region_modifier",
            "region_border_width",
            "region_dim_opacity",
            "show_region_hint",
            "show_region_dimensions",
            "show_cursor",
            "annotate",
            "skip_annotate_on_copy_save",
            "filename_pattern",
            "append_mode_suffix",
            "format",
            "quality",
        }
    ),
    "session": frozenset({"grid", "grid_columns", "show_shortcuts"}),
}
NOCTALIA_SHELL_DENIED_PREFIXES = (
    "polkit_agent",
    "greeter_sync",
    "offline_mode",
    "external_ip_enabled",
    "telemetry_enabled",
    "setup_wizard_enabled",
    "avatar_path",
    "clipboard_",
    "launch_apps_",
    "launcher.dmenu",
    "screenshot.pipe_to_command",
    "screenshot.pipe_command",
    "screenshot.directory",
    "session.power",
    "session.actions",
    "privacy",
)

NOCTALIA_WALLPAPER_ALLOWED_SCALARS = frozenset(
    {
        "enabled",
        "fill_mode",
        "fill_color",
        "transition",
        "transition_duration",
        "edge_smoothness",
        "transition_on_startup",
        "sync_transitions",
        "per_monitor_directories",
    }
)
NOCTALIA_WALLPAPER_FAVORITE_ALLOWED = frozenset(
    {
        "path",
        "theme_mode",
        "palette_source",
        "builtin_palette",
        "wallpaper_scheme",
        "community_palette",
        "custom_palette",
    }
)

NOCTALIA_LOCATION_ALLOWED = frozenset({"auto_locate", "custom_schedule", "sunset", "sunrise"})

NOCTALIA_BAR_FIELDS = frozenset(
    {
        "name",
        "position",
        "layer",
        "enabled",
        "auto_hide",
        "auto_hide_delay_ms",
        "smart_auto_hide",
        "show_on_workspace_switch",
        "reserve_space",
        "auto_hide_reserve_space",
        "thickness",
        "background_opacity",
        "compositor_blur",
        "border",
        "border_width",
        "radius",
        "radius_top_left",
        "radius_top_right",
        "radius_bottom_left",
        "radius_bottom_right",
        "concave_edge_corners",
        "margin_ends",
        "margin_edge",
        "margin_opposite_edge",
        "padding",
        "widget_spacing",
        "shadow",
        "contact_shadow",
        "panel_overlap",
        "capsule_thickness",
        "scale",
        "font_scale",
        "font_weight",
        "font_family",
        "start",
        "center",
        "end",
        "capsule",
        "capsule_fill",
        "capsule_foreground",
        "color",
        "icon_color",
        "capsule_padding",
        "capsule_radius",
        "capsule_opacity",
        "capsule_border",
        "capsule_border_width",
        "hover_highlight",
        "show_tooltip",
        "actions",
        "dead_zone",
        "capsule_group",
        "monitor",
        "match",
    }
)
NOCTALIA_BAR_CAPSULE_GROUP_FIELDS = frozenset(
    {
        "id",
        "enabled",
        "members",
        "fill",
        "border",
        "border_width",
        "foreground",
        "padding",
        "radius",
        "opacity",
        "accordion",
        "accordion_direction",
        "accordion_duration",
        "accordion_delay_ms",
        "widget_spacing",
    }
)

# Simple/cosmetic top-level sections allowed cleanly with deep key/command screening.
NOCTALIA_COSMETIC_SECTIONS = frozenset(
    {
        "accessibility",
        "backdrop",
        "osd",
        "notification",
        "weather",
        "audio",
        "brightness",
        "battery",
        "bluetooth",
        "nightlight",
        "control_center",
    }
)

DANGEROUS_LEAF_KEYS = frozenset(
    {
        "command",
        "pre_hook",
        "post_hook",
        "post_action",
        "pipe_command",
        "server_url",
        "password",
        "token",
        "secret",
        "api_key",
        "private_key",
    }
)

LUCIOLE_BROWSER_DENIED = frozenset({"terminal_command", "keybinds"})
LUCIOLE_BROWSER_ALLOWED = frozenset(
    {
        "activation_mode",
        "typing_mode",
        "drop_action",
        "always_show_full_path",
        "single_click_location_edit",
        "browse_archives",
        "confirm_permanent_deletion",
        "confirm_drive_removal",
        "show_permanent_deletion",
        "switch_to_new_tab",
        "restore_last_window",
        "single_window",
        "default_folder",
        "show_hidden",
        "show_backups",
        "always_show_tab_bar",
        "center_tabs",
        "always_show_status_bar",
        "compact_menus",
        "context_menu_icons",
        "show_close_buttons",
        "show_sidebar_button",
        "show_parent_button",
        "show_new_folder_button",
        "show_sort_button",
        "show_view_switch",
        "operations_button",
        "toolbar_order",
        "reduce_animations",
        "use_ssd",
        "show_folder_in_title",
        "color_scheme",
        "background_opacity",
        "corner_radius_scale",
        "directories_first",
        "hidden_last",
        "sort_by",
        "sort_descending",
        "group_by",
        "view_mode",
        "remember_folder_views",
        "grid_icon_size",
        "list_icon_size",
        "miller_icon_size",
        "density",
        "filename_truncation",
        "date_format",
        "time_format",
        "show_size_caption",
        "show_type_caption",
        "show_modified_caption",
        "show_emblems",
        "selection_gutters",
        "sidebar_width",
        "show_sidebar",
        "sidebar_tree",
        "show_drives",
        "show_network",
        "show_recent",
        "remember_recent",
        "expandable_folders",
        "calculate_folder_sizes",
        "folder_size_limit",
        "disk_usage_limit",
        "show_preview",
        "chooser_show_preview",
        "chooser_start_folder",
        "chooser_sort_by",
        "chooser_sort_descending",
        "chooser_directories_first",
        "chooser_hidden_last",
        "chooser_view_mode",
        "chooser_show_hidden",
        "chooser_grid_icon_size",
        "chooser_list_icon_size",
        "preview_width",
        "miller_column_width",
        "miller_show_parents",
        "show_type_column",
        "show_size_column",
        "show_modified_column",
        "show_accessed_column",
        "show_created_column",
        "show_owner_column",
        "show_group_column",
        "show_permissions_column",
        "show_location_column",
        "show_items_column",
        "column_order",
        "name_column_width",
        "type_column_width",
        "size_column_width",
        "modified_column_width",
        "accessed_column_width",
        "created_column_width",
        "owner_column_width",
        "group_column_width",
        "permissions_column_width",
        "location_column_width",
        "items_column_width",
        "thumbnail_policy",
        "thumbnail_max_file_mib",
        "thumbnail_cache_mib",
    }
)


@dataclass(frozen=True)
class ScrubEntry:
    path: str
    reason_code: str
    detail: str


@dataclass
class SanitizedAsset:
    asset_id: str
    kind: str  # "synced_wallpaper" | "repo_wallpaper" | "noctalia_asset"
    source_path: Path | None
    relative_path: str


@dataclass
class PolicyResult:
    sanitized: dict[str, Any]
    scrubbed: list[ScrubEntry] = field(default_factory=list)
    assets: dict[str, SanitizedAsset] = field(default_factory=dict)

    def add_scrub(self, path: str, code: str, detail: str) -> None:
        self.scrubbed.append(ScrubEntry(path=path, reason_code=code, detail=detail))


def discover_noctalia_asset_dir() -> Path | None:
    """Locate shipped static assets beside the active noctalia binary."""
    exe = shutil.which("noctalia")
    if not exe:
        return None
    try:
        prefix = Path(exe).resolve().parent.parent
    except OSError:
        return None
    for candidate in (prefix / "share" / "noctalia" / "assets", prefix / "share" / "noctalia"):
        if candidate.is_dir():
            return candidate
    return None


def _is_within(child: Path, parent: Path) -> Path | None:
    try:
        return child.relative_to(parent)
    except ValueError:
        return None


def _contains_symlink_component(root: Path, rel: Path) -> bool:
    cur = root
    for part in rel.parts:
        cur = cur / part
        if cur.is_symlink():
            return True
    return False


def _sanitize_relative_asset(rel: Path) -> bool:
    if not rel.parts:
        return False
    return all(part not in {"", ".", ".."} and "/" not in part and "\x00" not in part for part in rel.parts)


def _is_safe_image_token(text: str) -> bool:
    if not IMAGE_TOKEN_RE.match(text):
        return False
    _, _, rest = text.partition("/")
    return bool(rest) and _sanitize_relative_asset(Path(rest))


def classify_image_or_dir_path(
    raw: str,
    *,
    paths: SyncPaths,
    repo_wp_root: Path | None,
    noctalia_asset_root: Path | None,
    expect_dir: bool,
    result: PolicyResult,
    key_path: str,
) -> str | None:
    """Classify a wallpaper/image path or directory for safe portability."""
    text = raw.strip()
    if not text:
        return ""
    if not expect_dir and text.startswith("color:"):
        return text
    if _is_safe_image_token(text):
        return text

    expanded = Path(text).expanduser() if text.startswith("~") else Path(text)
    if not expanded.is_absolute():
        result.add_scrub(key_path, "DENY_RELATIVE_PATH", f"Relative path rejected for portability: {key_path}")
        return None

    # 1. Check repo /nix/store/...-wallpapers or live repo assets/wallpapers.
    candidate_roots: list[Path] = []
    if repo_wp_root is not None:
        candidate_roots.append(repo_wp_root)
    repo_assets_dir = paths.main_repo_dir / "assets" / "wallpapers"
    if repo_assets_dir.is_dir() and repo_assets_dir not in candidate_roots:
        candidate_roots.append(repo_assets_dir)

    for root in candidate_roots:
        for base in (root, root.resolve()):
            rel = _is_within(expanded, base)
            if rel is None and expanded.exists():
                try:
                    rel = _is_within(expanded.resolve(), base.resolve())
                except OSError:
                    rel = None
            if rel is not None:
                if not rel.parts:
                    return REPO_WALLPAPER_TOKEN
                if _sanitize_relative_asset(rel):
                    if not expect_dir:
                        resolved_target = root / rel
                        if not resolved_target.is_file():
                            result.add_scrub(key_path, "DENY_MISSING_ASSET", f"Repo asset missing: {rel}")
                            return None
                    asset_id = f"{REPO_WALLPAPER_TOKEN}/{rel.as_posix()}"
                    if not expect_dir:
                        result.assets[asset_id] = SanitizedAsset(
                            asset_id=asset_id,
                            kind="repo_wallpaper",
                            source_path=root / rel,
                            relative_path=rel.as_posix(),
                        )
                    return asset_id

    # Fallback: match Nix store wallpaper path from historical generation if filename matches current repo_wp_root.
    parts = expanded.parts
    if len(parts) >= 4 and parts[1] == "nix" and parts[2] == "store" and "-wallpapers" in parts[3] and repo_wp_root:
        rel = Path(*parts[4:]) if len(parts) > 4 else Path()
        if not rel.parts:
            return REPO_WALLPAPER_TOKEN
        if _sanitize_relative_asset(rel) and (repo_wp_root / rel).exists():
            asset_id = f"{REPO_WALLPAPER_TOKEN}/{rel.as_posix()}"
            if not expect_dir and (repo_wp_root / rel).is_file():
                result.assets[asset_id] = SanitizedAsset(
                    asset_id=asset_id,
                    kind="repo_wallpaper",
                    source_path=repo_wp_root / rel,
                    relative_path=rel.as_posix(),
                )
            return asset_id

    # 2. Check shipped Noctalia package asset directory.
    if noctalia_asset_root is not None:
        rel = _is_within(expanded, noctalia_asset_root)
        if rel is None and expanded.exists():
            try:
                rel = _is_within(expanded.resolve(), noctalia_asset_root.resolve())
            except OSError:
                rel = None
        if rel is not None and _sanitize_relative_asset(rel):
            token = f"{NOCTALIA_ASSET_TOKEN}/{rel.as_posix()}"
            if not expect_dir:
                result.assets[token] = SanitizedAsset(
                    asset_id=token,
                    kind="noctalia_asset",
                    source_path=noctalia_asset_root / rel,
                    relative_path=rel.as_posix(),
                )
            return token

    # 3. Check explicit approved synced-wallpapers directory under XDG_DATA_HOME/noctalia/synced-wallpapers.
    approved_root = paths.synced_wallpapers_dir
    if approved_root.exists():
        try:
            approved_real = approved_root.resolve()
        except OSError:
            approved_real = approved_root
        rel = _is_within(expanded, approved_root) or _is_within(expanded, approved_real)
        if rel is not None:
            if not rel.parts:
                return SYNCED_WALLPAPER_TOKEN
            if not _sanitize_relative_asset(rel) or _contains_symlink_component(approved_real, rel):
                result.add_scrub(key_path, "DENY_UNSAFE_SYMLINK", "Symlink or traversal in approved wallpaper dir")
                return None
            target = approved_real / rel
            if expect_dir:
                return f"{SYNCED_WALLPAPER_TOKEN}/{rel.as_posix()}" if target.is_dir() else None
            if not target.is_file() or target.is_symlink():
                result.add_scrub(key_path, "DENY_UNSAFE_ASSET", f"Approved wallpaper must be a regular file: {rel}")
                return None
            if target.suffix.lower() not in ALLOWED_WALLPAPER_EXTENSIONS:
                result.add_scrub(key_path, "DENY_UNSUPPORTED_IMAGE", f"Unsupported image extension: {target.suffix}")
                return None
            if target.stat().st_size > MAX_SYNCED_WALLPAPER_BYTES:
                result.add_scrub(key_path, "DENY_OVERSIZED_ASSET", f"Approved wallpaper exceeds 25 MiB limit: {rel}")
                return None
            token = f"{SYNCED_WALLPAPER_TOKEN}/{rel.as_posix()}"
            result.assets[token] = SanitizedAsset(
                asset_id=token,
                kind="synced_wallpaper",
                source_path=target,
                relative_path=rel.as_posix(),
            )
            return token

    # 4. Any other local path (e.g., ~/Pictures, ~/Downloads, /tmp) stays local-only!
    result.add_scrub(
        key_path,
        "DENY_LOCAL_PRIVATE_ASSET",
        f"Personal/unapproved {'directory' if expect_dir else 'image'} path kept local-only",
    )
    return None


def _is_exec_action(val: Any) -> bool:
    return isinstance(val, str) and bool(re.match(r"^\s*exec\b", val, re.IGNORECASE))


def _sanitize_widget_actions(actions: Any, key_path: str, result: PolicyResult) -> dict[str, Any] | None:
    if not isinstance(actions, dict):
        return None
    out: dict[str, Any] = {}
    for k, v in actions.items():
        child_path = f"{key_path}.{k}"
        if _is_exec_action(v):
            result.add_scrub(child_path, "DENY_EXECUTABLE_HOOK", "Custom 'exec' widget action kept local-only")
            continue
        if isinstance(v, str):
            out[k] = v
        else:
            result.add_scrub(child_path, "DENY_INVALID_TYPE", "Expected string action value")
    return out


def _sanitize_widget_tree(
    node: Any,
    key_path: str,
    *,
    paths: SyncPaths,
    repo_wp_root: Path | None,
    noctalia_asset_root: Path | None,
    result: PolicyResult,
) -> Any:
    if not isinstance(node, dict):
        return node
    out: dict[str, Any] = {}
    for k, v in node.items():
        child_path = f"{key_path}.{k}"
        if k in DANGEROUS_LEAF_KEYS:
            result.add_scrub(child_path, "DENY_EXECUTABLE_OR_SECRET", f"Key '{k}' cannot be synchronized publicly")
            continue
        if k == "actions":
            san = _sanitize_widget_actions(v, child_path, result)
            if san:
                out[k] = san
            continue
        if k in {"custom_image", "image_path"} and isinstance(v, str):
            classified = classify_image_or_dir_path(
                v,
                paths=paths,
                repo_wp_root=repo_wp_root,
                noctalia_asset_root=noctalia_asset_root,
                expect_dir=False,
                result=result,
                key_path=child_path,
            )
            if classified is not None:
                out[k] = classified
            continue
        if k == "path" and isinstance(v, str):
            home_str = str(paths.home)
            if v.startswith((home_str, "~")):
                result.add_scrub(child_path, "DENY_LOCAL_PRIVATE_PATH", "User home path in widget kept local-only")
                continue
            out[k] = v
            continue
        if isinstance(v, dict):
            nested = _sanitize_widget_tree(
                v,
                child_path,
                paths=paths,
                repo_wp_root=repo_wp_root,
                noctalia_asset_root=noctalia_asset_root,
                result=result,
            )
            if nested:
                out[k] = nested
        else:
            out[k] = v
    return out


def _sanitize_theme(tbl: dict[str, Any], paths: SyncPaths, result: PolicyResult) -> dict[str, Any]:
    out: dict[str, Any] = {}
    for k, v in tbl.items():
        kp = f"theme.{k}"
        if k == "templates":
            if not isinstance(v, dict):
                result.add_scrub(kp, "DENY_INVALID_TYPE", "Expected table for theme.templates")
                continue
            tpl_out: dict[str, Any] = {}
            for tk, tv in v.items():
                tkp = f"{kp}.{tk}"
                if tk in NOCTALIA_THEME_TEMPLATES_ALLOWED:
                    tpl_out[tk] = tv
                elif tk == "user":
                    result.add_scrub(tkp, "DENY_EXECUTABLE_HOOK", "User template hooks/paths kept local-only")
                else:
                    result.add_scrub(tkp, "DENY_UNKNOWN", f"Unrecognized template field: {tk}")
            if tpl_out:
                out["templates"] = tpl_out
        elif k in NOCTALIA_THEME_ALLOWED:
            if k == "custom_palette" and (not isinstance(v, str) or (v and not SAFE_PALETTE_NAME_RE.match(v))):
                result.add_scrub(kp, "DENY_UNSAFE_NAME", "Invalid custom palette name")
                continue
            out[k] = v
        else:
            result.add_scrub(kp, "DENY_UNKNOWN", f"Unrecognized theme field: {k}")
    return out


def _sanitize_wallpaper(
    tbl: dict[str, Any],
    paths: SyncPaths,
    repo_wp_root: Path | None,
    noctalia_asset_root: Path | None,
    result: PolicyResult,
) -> dict[str, Any]:
    out: dict[str, Any] = {}
    for k, v in tbl.items():
        kp = f"wallpaper.{k}"
        if k in NOCTALIA_WALLPAPER_ALLOWED_SCALARS:
            out[k] = v
        elif k in {"directory", "directory_light", "directory_dark"} and isinstance(v, str):
            c = classify_image_or_dir_path(
                v,
                paths=paths,
                repo_wp_root=repo_wp_root,
                noctalia_asset_root=noctalia_asset_root,
                expect_dir=True,
                result=result,
                key_path=kp,
            )
            if c is not None:
                out[k] = c
        elif k in {"default", "last"} and isinstance(v, dict):
            sub_out: dict[str, Any] = {}
            for sk, sv in v.items():
                if sk == "path" and isinstance(sv, str):
                    c = classify_image_or_dir_path(
                        sv,
                        paths=paths,
                        repo_wp_root=repo_wp_root,
                        noctalia_asset_root=noctalia_asset_root,
                        expect_dir=False,
                        result=result,
                        key_path=f"{kp}.path",
                    )
                    if c is not None:
                        sub_out["path"] = c
                else:
                    result.add_scrub(f"{kp}.{sk}", "DENY_UNKNOWN", f"Unsupported subkey {sk}")
            if sub_out:
                out[k] = sub_out
        elif k in {"monitors", "monitor"} and isinstance(v, dict):
            mon_map: dict[str, Any] = {}
            for mon_name, mon_val in v.items():
                if not isinstance(mon_val, dict):
                    continue
                m_out: dict[str, Any] = {}
                for mk, mv in mon_val.items():
                    mkp = f"{kp}.{mon_name}.{mk}"
                    if mk in {"match", "enabled", "fill_mode", "fill_color"}:
                        m_out[mk] = mv
                    elif mk == "path" and isinstance(mv, str):
                        c = classify_image_or_dir_path(
                            mv,
                            paths=paths,
                            repo_wp_root=repo_wp_root,
                            noctalia_asset_root=noctalia_asset_root,
                            expect_dir=False,
                            result=result,
                            key_path=mkp,
                        )
                        if c is not None:
                            m_out[mk] = c
                    elif mk in {"directory", "directory_light", "directory_dark"} and isinstance(mv, str):
                        c = classify_image_or_dir_path(
                            mv,
                            paths=paths,
                            repo_wp_root=repo_wp_root,
                            noctalia_asset_root=noctalia_asset_root,
                            expect_dir=True,
                            result=result,
                            key_path=mkp,
                        )
                        if c is not None:
                            m_out[mk] = c
                    else:
                        result.add_scrub(mkp, "DENY_UNKNOWN", f"Unsupported wallpaper monitor key: {mk}")
                if m_out:
                    mon_map[mon_name] = m_out
            if mon_map:
                out[k] = mon_map
        elif k == "automation" and isinstance(v, dict):
            auto_out: dict[str, Any] = {}
            for ak, av in v.items():
                akp = f"{kp}.{ak}"
                if ak in {"enabled", "interval_seconds", "order", "recursive", "pause_on_fullscreen"}:
                    auto_out[ak] = av
                elif ak == "directory" and isinstance(av, str):
                    c = classify_image_or_dir_path(
                        av,
                        paths=paths,
                        repo_wp_root=repo_wp_root,
                        noctalia_asset_root=noctalia_asset_root,
                        expect_dir=True,
                        result=result,
                        key_path=akp,
                    )
                    if c is not None:
                        auto_out[ak] = c
                else:
                    result.add_scrub(akp, "DENY_UNKNOWN", f"Unsupported automation key: {ak}")
            if auto_out:
                out[k] = auto_out
        elif k == "favorite" and isinstance(v, list):
            fav_out: list[dict[str, Any]] = []
            for idx, item in enumerate(v):
                if not isinstance(item, dict):
                    continue
                san_item: dict[str, Any] = {}
                drop_item = False
                for fk, fv in item.items():
                    fkp = f"{kp}[{idx}].{fk}"
                    if fk == "path" and isinstance(fv, str):
                        c = classify_image_or_dir_path(
                            fv,
                            paths=paths,
                            repo_wp_root=repo_wp_root,
                            noctalia_asset_root=noctalia_asset_root,
                            expect_dir=False,
                            result=result,
                            key_path=fkp,
                        )
                        if c is None:
                            drop_item = True
                            break
                        san_item["path"] = c
                    elif fk in NOCTALIA_WALLPAPER_FAVORITE_ALLOWED:
                        san_item[fk] = fv
                    else:
                        result.add_scrub(fkp, "DENY_UNKNOWN", f"Unsupported favorite key: {fk}")
                if not drop_item and san_item:
                    fav_out.append(san_item)
            if fav_out or v == []:
                out[k] = fav_out
        else:
            result.add_scrub(kp, "DENY_UNKNOWN", f"Unrecognized wallpaper field: {k}")
    return out


def _sanitize_lockscreen(
    tbl: dict[str, Any],
    paths: SyncPaths,
    repo_wp_root: Path | None,
    noctalia_asset_root: Path | None,
    result: PolicyResult,
) -> dict[str, Any]:
    out: dict[str, Any] = {}
    for k, v in tbl.items():
        kp = f"lockscreen.{k}"
        if k in NOCTALIA_LOCKSCREEN_DENIED:
            result.add_scrub(kp, "DENY_SYSTEM_SECURITY", f"Lockscreen security key '{k}' stays declarative")
        elif k == "wallpaper" and isinstance(v, str):
            c = classify_image_or_dir_path(
                v,
                paths=paths,
                repo_wp_root=repo_wp_root,
                noctalia_asset_root=noctalia_asset_root,
                expect_dir=False,
                result=result,
                key_path=kp,
            )
            if c is not None:
                out[k] = c
        elif k == "monitors" and isinstance(v, list):
            if all(isinstance(item, str) for item in v):
                out[k] = list(v)
            else:
                result.add_scrub(kp, "DENY_INVALID_TYPE", "Expected string list for lockscreen.monitors")
        elif k == "monitors" and isinstance(v, dict):
            mon_map: dict[str, Any] = {}
            for mname, mval in v.items():
                if not isinstance(mval, dict):
                    continue
                m_out: dict[str, Any] = {}
                for mk, mv in mval.items():
                    if mk in NOCTALIA_LOCKSCREEN_DENIED:
                        result.add_scrub(f"{kp}.{mname}.{mk}", "DENY_SYSTEM_SECURITY", "Lockscreen security stays Layer A")
                    elif mk == "wallpaper" and isinstance(mv, str):
                        c = classify_image_or_dir_path(
                            mv,
                            paths=paths,
                            repo_wp_root=repo_wp_root,
                            noctalia_asset_root=noctalia_asset_root,
                            expect_dir=False,
                            result=result,
                            key_path=f"{kp}.{mname}.{mk}",
                        )
                        if c is not None:
                            m_out[mk] = c
                    elif mk in {"blurred_desktop", "blur_intensity", "tint_intensity", "match"}:
                        m_out[mk] = mv
                    else:
                        result.add_scrub(f"{kp}.{mname}.{mk}", "DENY_UNKNOWN", f"Unknown lockscreen monitor field: {mk}")
                if m_out:
                    mon_map[mname] = m_out
            if mon_map:
                out[k] = mon_map
        elif k in NOCTALIA_LOCKSCREEN_ALLOWED:
            out[k] = v
        else:
            result.add_scrub(kp, "DENY_UNKNOWN", f"Unrecognized lockscreen field: {k}")
    return out


def _sanitize_shell(tbl: dict[str, Any], result: PolicyResult) -> dict[str, Any]:
    out: dict[str, Any] = {}
    for k, v in tbl.items():
        kp = f"shell.{k}"
        if any(k == p or k.startswith(p) for p in NOCTALIA_SHELL_DENIED_PREFIXES):
            result.add_scrub(kp, "DENY_SECURITY_OR_PRIVATE", f"Shell setting '{k}' excluded by privacy/security policy")
            continue
        if k in NOCTALIA_SHELL_ALLOWED_SCALARS:
            out[k] = v
            continue
        if k in NOCTALIA_SHELL_ALLOWED_TABLES:
            if not isinstance(v, dict):
                result.add_scrub(kp, "DENY_INVALID_TYPE", f"Expected table for {kp}")
                continue
            allowed_keys = NOCTALIA_SHELL_ALLOWED_TABLES[k]
            sub_out: dict[str, Any] = {}
            for sk, sv in v.items():
                skp = f"{kp}.{sk}"
                if any(f"{k}.{sk}".startswith(p) for p in NOCTALIA_SHELL_DENIED_PREFIXES) or sk in DANGEROUS_LEAF_KEYS:
                    result.add_scrub(skp, "DENY_SECURITY_OR_PRIVATE", f"Shell setting '{skp}' excluded")
                    continue
                if allowed_keys is None or sk in allowed_keys:
                    san_sv = _sanitize_cosmetic_tree(sv, skp, result)
                    if san_sv is not None:
                        sub_out[sk] = san_sv
                else:
                    result.add_scrub(skp, "DENY_UNKNOWN", f"Unrecognized shell field: {skp}")
            if sub_out:
                out[k] = sub_out
            continue
        result.add_scrub(kp, "DENY_UNKNOWN", f"Unrecognized shell field: {kp}")
    return out


def _sanitize_bar_dead_zone(bv: Any, bkp: str, result: PolicyResult) -> dict[str, Any] | None:
    if not isinstance(bv, dict):
        result.add_scrub(bkp, "DENY_INVALID_TYPE", "Expected table for dead_zone")
        return None
    dz_out: dict[str, Any] = {}
    for dk, dv in bv.items():
        if dk == "actions":
            san = _sanitize_widget_actions(dv, f"{bkp}.actions", result)
            if san:
                dz_out["actions"] = san
        elif dk == "click_through":
            dz_out[dk] = dv
        else:
            result.add_scrub(f"{bkp}.{dk}", "DENY_UNKNOWN", f"Unknown dead_zone key: {dk}")
    return dz_out or None


def _sanitize_bar_capsule_groups(bv: Any, bkp: str, result: PolicyResult) -> list[dict[str, Any]] | None:
    if not isinstance(bv, list):
        result.add_scrub(bkp, "DENY_INVALID_TYPE", "Expected array of tables for capsule_group")
        return None
    groups_out: list[dict[str, Any]] = []
    for idx, item in enumerate(bv):
        if not isinstance(item, dict):
            result.add_scrub(f"{bkp}[{idx}]", "DENY_INVALID_TYPE", "Expected table in capsule_group")
            continue
        g_out: dict[str, Any] = {}
        for gk, gv in item.items():
            gkp = f"{bkp}[{idx}].{gk}"
            if gk in DANGEROUS_LEAF_KEYS or _is_exec_action(gv):
                result.add_scrub(gkp, "DENY_EXECUTABLE_OR_SECRET", f"Key '{gk}' cannot be synchronized publicly")
            elif gk in NOCTALIA_BAR_CAPSULE_GROUP_FIELDS:
                g_out[gk] = gv
            else:
                result.add_scrub(gkp, "DENY_UNKNOWN", f"Unrecognized capsule_group key: {gk}")
        if g_out:
            groups_out.append(g_out)
    return groups_out if groups_out or bv == [] else None


def _sanitize_bar_table(
    tbl: dict[str, Any],
    kp: str,
    result: PolicyResult,
    *,
    allow_monitor: bool,
) -> dict[str, Any]:
    bar_out: dict[str, Any] = {}
    for bk, bv in tbl.items():
        bkp = f"{kp}.{bk}"
        if bk not in NOCTALIA_BAR_FIELDS or (not allow_monitor and bk == "monitor"):
            result.add_scrub(bkp, "DENY_UNKNOWN", f"Unrecognized bar key: {bk}")
            continue
        if bk == "actions":
            san = _sanitize_widget_actions(bv, bkp, result)
            if san:
                bar_out[bk] = san
        elif bk == "dead_zone":
            dz = _sanitize_bar_dead_zone(bv, bkp, result)
            if dz:
                bar_out[bk] = dz
        elif bk == "capsule_group":
            cg = _sanitize_bar_capsule_groups(bv, bkp, result)
            if cg is not None:
                bar_out[bk] = cg
        elif bk == "monitor" and isinstance(bv, dict):
            mon_out: dict[str, Any] = {}
            for mname, mval in bv.items():
                if not isinstance(mval, dict):
                    continue
                mo = _sanitize_bar_table(mval, f"{bkp}.{mname}", result, allow_monitor=False)
                if mo:
                    mon_out[mname] = mo
            if mon_out:
                bar_out[bk] = mon_out
        else:
            bar_out[bk] = bv
    return bar_out


def _sanitize_bar(tbl: dict[str, Any], result: PolicyResult) -> dict[str, Any]:
    out: dict[str, Any] = {}
    for k, v in tbl.items():
        kp = f"bar.{k}"
        if k == "order":
            out[k] = v
            continue
        if not isinstance(v, dict):
            result.add_scrub(kp, "DENY_INVALID_TYPE", "Expected bar table")
            continue
        bar_out = _sanitize_bar_table(v, kp, result, allow_monitor=True)
        if bar_out:
            out[k] = bar_out
    return out


def _sanitize_hot_corners(tbl: dict[str, Any], result: PolicyResult) -> dict[str, Any]:
    out: dict[str, Any] = {}
    for k, v in tbl.items():
        kp = f"hot_corners.{k}"
        if k in {"enabled", "delay_ms"}:
            out[k] = v
        elif k in {"top_left", "top_right", "bottom_left", "bottom_right"} and isinstance(v, dict):
            corner: dict[str, Any] = {}
            for ck, cv in v.items():
                if ck == "command":
                    result.add_scrub(f"{kp}.command", "DENY_EXECUTABLE_HOOK", "Hot corner command kept local-only")
                elif ck == "action":
                    if _is_exec_action(cv) or (isinstance(cv, str) and cv.strip() == "command"):
                        result.add_scrub(f"{kp}.action", "DENY_EXECUTABLE_HOOK", "Hot corner command action excluded")
                    else:
                        corner["action"] = cv
                else:
                    result.add_scrub(f"{kp}.{ck}", "DENY_UNKNOWN", f"Unknown hot corner key: {ck}")
            if corner:
                out[k] = corner
        else:
            result.add_scrub(kp, "DENY_UNKNOWN", f"Unrecognized hot_corners key: {kp}")
    return out


def _sanitize_system(tbl: dict[str, Any], result: PolicyResult) -> dict[str, Any]:
    out: dict[str, Any] = {}
    for k, v in tbl.items():
        kp = f"system.{k}"
        if k == "monitor" and isinstance(v, dict):
            mon_out: dict[str, Any] = {}
            for mk, mv in v.items():
                if mk == "cpu_temp_sensor_path":
                    result.add_scrub(f"{kp}.{mk}", "DENY_LOCAL_HARDWARE", "Hardware hwmon sysfs path kept local-only")
                else:
                    mon_out[mk] = mv
            if mon_out:
                out["monitor"] = mon_out
        else:
            result.add_scrub(kp, "DENY_UNKNOWN", f"Unrecognized system field: {kp}")
    return out


def _sanitize_cosmetic_tree(node: Any, kp: str, result: PolicyResult) -> Any:
    if isinstance(node, dict):
        out: dict[str, Any] = {}
        for k, v in node.items():
            ckp = f"{kp}.{k}"
            if k in DANGEROUS_LEAF_KEYS:
                result.add_scrub(ckp, "DENY_EXECUTABLE_OR_SECRET", f"Key '{k}' excluded for security")
                continue
            san = _sanitize_cosmetic_tree(v, ckp, result)
            if san is not None:
                out[k] = san
        return out
    if isinstance(node, list):
        items = [_sanitize_cosmetic_tree(item, kp, result) for item in node]
        return [item for item in items if item is not None]
    if _is_exec_action(node):
        result.add_scrub(kp, "DENY_EXECUTABLE_HOOK", "Arbitrary exec action excluded")
        return None
    return node


def sanitize_noctalia_settings(raw: dict[str, Any], paths: SyncPaths) -> PolicyResult:
    """Filter and normalize Noctalia Layer B settings according to default-deny policy."""
    result = PolicyResult(sanitized={})
    repo_wp_root = discover_repo_wallpapers_root(paths)
    noctalia_asset_root = discover_noctalia_asset_dir()

    for root_key, val in raw.items():
        if root_key == "config_version":
            if not isinstance(val, int) or isinstance(val, bool) or val < 1 or val > 10000:
                raise ValueError(f"Invalid Noctalia config_version: {val!r}")
            result.sanitized["config_version"] = val
            continue

        if root_key in NOCTALIA_DENIED_ROOTS:
            code, detail = NOCTALIA_DENIED_ROOTS[root_key]
            result.add_scrub(root_key, code, detail)
            continue

        if not isinstance(val, dict):
            result.add_scrub(root_key, "DENY_UNKNOWN", f"Unexpected non-table root key: {root_key}")
            continue

        if root_key == "theme":
            san = _sanitize_theme(val, paths, result)
        elif root_key == "wallpaper":
            san = _sanitize_wallpaper(val, paths, repo_wp_root, noctalia_asset_root, result)
        elif root_key == "lockscreen":
            san = _sanitize_lockscreen(val, paths, repo_wp_root, noctalia_asset_root, result)
        elif root_key == "shell":
            san = _sanitize_shell(val, result)
        elif root_key == "location":
            san = {}
            for lk, lv in val.items():
                if lk in NOCTALIA_LOCATION_ALLOWED:
                    san[lk] = lv
                else:
                    result.add_scrub(f"location.{lk}", "DENY_LOCAL_PRIVATE", "Exact address/coordinates kept local-only")
        elif root_key == "bar":
            san = _sanitize_bar(val, result)
        elif root_key == "hot_corners":
            san = _sanitize_hot_corners(val, result)
        elif root_key == "system":
            san = _sanitize_system(val, result)
        elif root_key in {"widget", "desktop_widgets", "lockscreen_widgets"}:
            # Drop plugin widgets containing ':' unless plugin sync is added explicitly later.
            filtered_root: dict[str, Any] = {}
            for wk, wv in val.items():
                if root_key == "widget" and ":" in wk:
                    result.add_scrub(f"widget.{wk}", "DENY_UNTRUSTED_PLUGIN_STATE", "Plugin widget settings kept local")
                    continue
                if root_key in {"desktop_widgets", "lockscreen_widgets"} and wk == "widget" and isinstance(wv, dict):
                    dw_clean: dict[str, Any] = {}
                    for inst_id, inst_val in wv.items():
                        wtype = inst_val.get("type") if isinstance(inst_val, dict) else None
                        if (isinstance(wtype, str) and ":" in wtype) or ":" in inst_id:
                            result.add_scrub(f"{root_key}.widget.{inst_id}", "DENY_UNTRUSTED_PLUGIN_STATE", "Plugin widget excluded")
                            continue
                        dw_clean[inst_id] = _sanitize_widget_tree(
                            inst_val,
                            f"{root_key}.widget.{inst_id}",
                            paths=paths,
                            repo_wp_root=repo_wp_root,
                            noctalia_asset_root=noctalia_asset_root,
                            result=result,
                        )
                    if dw_clean:
                        filtered_root["widget"] = dw_clean
                    continue
                filtered_root[wk] = _sanitize_widget_tree(
                    wv,
                    f"{root_key}.{wk}",
                    paths=paths,
                    repo_wp_root=repo_wp_root,
                    noctalia_asset_root=noctalia_asset_root,
                    result=result,
                )
            san = {k: v for k, v in filtered_root.items() if v is not None and (not isinstance(v, dict) or v)}
        elif root_key == "dock":
            san = _sanitize_widget_tree(
                _sanitize_cosmetic_tree(val, "dock", result),
                "dock",
                paths=paths,
                repo_wp_root=repo_wp_root,
                noctalia_asset_root=noctalia_asset_root,
                result=result,
            )
            if isinstance(san, dict) and isinstance(san.get("launcher_custom_image"), str):
                c_img = classify_image_or_dir_path(
                    san["launcher_custom_image"],
                    paths=paths,
                    repo_wp_root=repo_wp_root,
                    noctalia_asset_root=noctalia_asset_root,
                    expect_dir=False,
                    result=result,
                    key_path="dock.launcher_custom_image",
                )
                if c_img is None:
                    san.pop("launcher_custom_image", None)
                else:
                    san["launcher_custom_image"] = c_img
        elif root_key in NOCTALIA_COSMETIC_SECTIONS:
            san = _sanitize_cosmetic_tree(val, root_key, result)
        else:
            result.add_scrub(root_key, "DENY_UNKNOWN", f"Unrecognized root section '{root_key}' excluded")
            continue

        if san:
            result.sanitized[root_key] = san

    return result


def sanitize_luciole_settings(raw: dict[str, Any], paths: SyncPaths | None = None) -> PolicyResult:
    """Filter Luciole overrides using explicit allowlist (UI prefs only; no commands/keybinds)."""
    result = PolicyResult(sanitized={})
    home_str = str(paths.home).rstrip("/") if paths else "/home/minhqng"
    for root_key, val in raw.items():
        if root_key == "schema_version":
            if not isinstance(val, int) or isinstance(val, bool) or val != 1:
                raise ValueError(f"Unsupported Luciole schema_version: {val!r}")
            result.sanitized["schema_version"] = val
        elif root_key == "browser" and isinstance(val, dict):
            b_out: dict[str, Any] = {}
            for bk, bv in val.items():
                if bk in LUCIOLE_BROWSER_DENIED:
                    result.add_scrub(f"browser.{bk}", "DENY_COMMAND_OR_KEYBIND", f"Luciole browser.{bk} stays local/declarative")
                elif bk in {"default_folder", "chooser_start_folder"} and isinstance(bv, str) and (
                    bv.startswith(("~", "/")) or home_str in bv
                ):
                    result.add_scrub(
                        f"browser.{bk}",
                        "DENY_LOCAL_PRIVATE_PATH",
                        f"Local folder path in browser.{bk} kept local-only",
                    )
                elif bk in LUCIOLE_BROWSER_ALLOWED:
                    b_out[bk] = bv
                else:
                    result.add_scrub(f"browser.{bk}", "DENY_UNKNOWN", f"Unrecognized Luciole field: browser.{bk}")
            if b_out:
                result.sanitized["browser"] = b_out
        else:
            result.add_scrub(root_key, "DENY_UNKNOWN", f"Unrecognized Luciole key: {root_key}")
    return result


def collect_user_palettes(paths: SyncPaths, result: PolicyResult) -> dict[str, bytes]:
    """Collect user-created writable JSON palettes (never HM nix-store symlinks)."""
    collected: dict[str, bytes] = {}
    if not paths.noctalia_palettes_dir.is_dir():
        return collected
    for entry in sorted(paths.noctalia_palettes_dir.iterdir()):
        if entry.suffix != ".json":
            continue
        if entry.is_symlink():
            # HM declarative palettes point into /nix/store; skip unless broken non-store file.
            continue
        if not entry.is_file():
            continue
        stem = entry.stem
        if not SAFE_PALETTE_NAME_RE.match(stem):
            result.add_scrub(f"palettes/{entry.name}", "DENY_UNSAFE_NAME", "Unsafe palette filename")
            continue
        raw_bytes = entry.read_bytes()
        if len(raw_bytes) > MAX_CUSTOM_PALETTE_BYTES:
            result.add_scrub(f"palettes/{entry.name}", "DENY_OVERSIZED_ASSET", "Custom palette exceeds 256 KiB")
            continue
        try:
            parsed = json.loads(raw_bytes.decode("utf-8"))
        except (UnicodeDecodeError, json.JSONDecodeError):
            result.add_scrub(f"palettes/{entry.name}", "DENY_INVALID_JSON", "Malformed JSON palette file")
            continue
        if not isinstance(parsed, dict):
            result.add_scrub(f"palettes/{entry.name}", "DENY_INVALID_JSON", "Palette root must be a JSON object")
            continue
        canonical = (json.dumps(parsed, indent=2, sort_keys=True) + "\n").encode("utf-8")
        collected[entry.name] = canonical
    return collected


def scan_for_secrets_and_private_paths(data: Any, paths: SyncPaths, prefix: str = "") -> list[str]:
    """Fail-closed deep inspection across all serialized snapshot values."""
    findings: list[str] = []
    home_str = str(paths.home).rstrip("/")
    home_prefix = home_str + "/"
    if isinstance(data, dict):
        for k, v in data.items():
            findings.extend(scan_for_secrets_and_private_paths(v, paths, f"{prefix}.{k}" if prefix else str(k)))
    elif isinstance(data, list):
        for idx, item in enumerate(data):
            findings.extend(scan_for_secrets_and_private_paths(item, paths, f"{prefix}[{idx}]"))
    elif isinstance(data, str):
        for name, rx in SECRET_PATTERNS:
            if rx.search(data):
                findings.append(f"{prefix}: matched secret pattern '{name}'")
        if data == home_str or home_prefix in data or data == "/home/minhqng" or "/home/minhqng/" in data:
            findings.append(f"{prefix}: un-normalized home directory path leaked in public snapshot")
    return findings


def _safe_contained_target(root: Path, rel: str, *, allow_symlink: bool = True) -> Path | None:
    rel_path = Path(rel)
    if not _sanitize_relative_asset(rel_path):
        return None
    try:
        root_real = root.resolve()
        candidate = root / rel_path
        if not allow_symlink and (candidate.is_symlink() or _contains_symlink_component(root_real, rel_path)):
            return None
        cand_real = candidate.resolve()
        if cand_real != root_real and root_real not in cand_real.parents:
            return None
        if candidate.exists():
            return candidate
    except OSError:
        return None
    return None


def materialize_portable_tokens(
    data: Any,
    *,
    paths: SyncPaths,
    repo_wp_root: Path | None,
    noctalia_asset_root: Path | None,
    missing_assets: list[str],
) -> Any:
    """Resolve @REPO_WALLPAPERS@, @SYNCED_WALLPAPER@, and @NOCTALIA_ASSET@ tokens for target runtime."""
    if isinstance(data, dict):
        out: dict[str, Any] = {}
        for k, v in data.items():
            resolved = materialize_portable_tokens(
                v,
                paths=paths,
                repo_wp_root=repo_wp_root,
                noctalia_asset_root=noctalia_asset_root,
                missing_assets=missing_assets,
            )
            if resolved is not None:
                out[k] = resolved
        return out
    if isinstance(data, list):
        out_list: list[Any] = []
        for item in data:
            if isinstance(item, dict) and "path" in item:
                before_missing = len(missing_assets)
                resolved_item = materialize_portable_tokens(
                    item,
                    paths=paths,
                    repo_wp_root=repo_wp_root,
                    noctalia_asset_root=noctalia_asset_root,
                    missing_assets=missing_assets,
                )
                if len(missing_assets) > before_missing and "path" not in resolved_item:
                    continue
                out_list.append(resolved_item)
            else:
                resolved_item = materialize_portable_tokens(
                    item,
                    paths=paths,
                    repo_wp_root=repo_wp_root,
                    noctalia_asset_root=noctalia_asset_root,
                    missing_assets=missing_assets,
                )
                if resolved_item is not None:
                    out_list.append(resolved_item)
        return out_list
    if isinstance(data, str):
        if data == REPO_WALLPAPER_TOKEN:
            if repo_wp_root is not None:
                return str(repo_wp_root)
            missing_assets.append(data)
            return None
        if data.startswith(REPO_WALLPAPER_TOKEN + "/"):
            rel = data[len(REPO_WALLPAPER_TOKEN) + 1 :]
            target = _safe_contained_target(repo_wp_root, rel) if repo_wp_root is not None else None
            if target is not None:
                return str(target)
            missing_assets.append(data)
            return None
        if data == SYNCED_WALLPAPER_TOKEN:
            return str(paths.synced_wallpapers_dir)
        if data.startswith(SYNCED_WALLPAPER_TOKEN + "/"):
            rel = data[len(SYNCED_WALLPAPER_TOKEN) + 1 :]
            target = _safe_contained_target(paths.synced_wallpapers_dir, rel, allow_symlink=False)
            if target is not None:
                return str(target)
            missing_assets.append(data)
            return None
        if data.startswith(NOCTALIA_ASSET_TOKEN + "/"):
            rel = data[len(NOCTALIA_ASSET_TOKEN) + 1 :]
            target = _safe_contained_target(noctalia_asset_root, rel) if noctalia_asset_root is not None else None
            if target is not None:
                return str(target)
            missing_assets.append(data)
            return None
    return data
