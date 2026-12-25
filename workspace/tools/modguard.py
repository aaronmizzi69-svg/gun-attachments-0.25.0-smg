# Python copy of HoodModGuard's text rules (scripts/core/mod_guard.gd, RULES_VERSION 2).
import json, os, re, sys
RULES = [
 ("processes", r"\bOS\s*\.\s*(execute|execute_with_pipe|create_process|create_instance|kill|shell_open|shell_show_in_file_manager|set_restart_on_exit)\b"),
 ("network", r"\b(HTTPRequest|HTTPClient|StreamPeerTCP|StreamPeerTLS|TCPServer|PacketPeerUDP|UDPServer|PacketPeerDTLS|DTLSServer|WebSocketPeer|WebSocketMultiplayerPeer|WebRTC\w*|ENetConnection|ENetMultiplayerPeer|ENetPacketPeer|JavaScriptBridge)\b|\bIP\s*\.\s*resolve_hostname"),
 ("files", r"\bOS\s*\.\s*(get_environment|set_environment|unset_environment|has_environment|get_system_dir|get_executable_path|move_to_trash|get_cache_dir|get_config_dir|get_data_dir|get_user_data_dir|read_string_from_stdin|read_buffer_from_stdin)\b"),
 ("files", r"[\"'](?:[A-Za-z]:[\\/]|\\\\|~[\\/]|/(?:Users|home|etc|usr|var|tmp|private|Library|System|bin|opt|mnt)\b)"),
 ("files", r"(?i)%(appdata|localappdata|userprofile|temp|tmp|windir|systemroot|systemdrive|programdata|programfiles|homepath|homedrive|public|comspec|onedrive|username)%|\$env:|\.\.[\\/]"),
 ("files", r"globalize_path\s*\(\s*[\"']res://"),
 ("files", r"trust\.json|mod_states\.json|disabled_patches|hood_modloader/|\bengine\.cfg|\bsettings\.cfg"),
 ("hidden_code", r"\bExpression\b|\bGDScript\s*\.\s*new\b|\.\s*source_code\b|\b(str_to_var|bytes_to_var_with_objects|dict_to_inst|inst_to_dict)\b|\ballow_objects\b|\bMarshalls\b|\bEngine\s*\.\s*get_singleton\b|\bClassDB\s*\.\s*(instantiate|class_call_static)\b"),
 ("hidden_code", r"\bload\s*\(\s*[\"']user://[^\"']*\.(gd|gdc|tscn|scn|tres|res)\b"),
 ("packs", r"\b(load_resource_pack|mount_pack|PCKPacker|ZIPPacker)\b"),
 ("tamper", r"\bProjectSettings\s*\.\s*save\s*\(\s*\)"),
]
PROTECTED = r"override\.cfg|project\.godot|project\.binary|extension_list\.cfg|\bmods\.cfg|\bmod_cache\b|mods_booting|mod_blocklist|scripts/autoload/mod_loader|scripts/core/(hood_mods|mod_pack|mod_workshop|mod_guard|mod_patcher)|menu_mods_window|scripts/modding/"
WRITES = r"\bFileAccess\s*\.\s*open\w*\s*\([^\n]*\b(WRITE|READ_WRITE|WRITE_READ)\b|\.\s*store_\w+\s*\(|\b(remove_absolute|rename_absolute|copy_absolute|move_to_trash|take_over_path)\b|\.\s*(remove|rename|copy|save|save_custom|save_png|save_jpg|save_webp|save_exr|save_to_file|save_encrypted\w*)\s*\(|\bResourceSaver\b|\b(ZIPPacker|PCKPacker)\b"
HIDDEN = ["execute","create_process","create_instance","shell_open","execute_with_pipe","get_environment","HTTPRequest","HTTPClient","StreamPeerTCP","PacketPeerUDP","WebSocketPeer","load_resource_pack","move_to_trash","Expression","GDScript","source_code","get_singleton","str_to_var","bytes_to_var"]
NATIVE = "exe dll so dylib gdextension bat cmd ps1 psm1 vbs vbe js jse wsf wsh msi msp scr com pif jar lnk hta cpl reg sys sh app apk py pyw appref-ms cs csproj sln".split()
CODE = ["gd","tscn","tres","json","cfg"]
def strip_comment(line):
    q = ""; i = 0
    while i < len(line):
        c = line[i]
        if q:
            if c == "\\": i += 2; continue
            if c == q: q = ""
        elif c in "\"'": q = c
        elif c == "#": return line[:i]
        i += 1
    return line
def scan_code(rel, text, out, strip=True):
    seen = set(); wrote = False
    for n, raw in enumerate(text.split("\n"), 1):
        code = strip_comment(raw) if strip else raw
        if not code.strip(): continue
        w = re.search(WRITES, code) is not None
        if w and not wrote: wrote = True; out.append(("_writes", rel, n, ""))
        m = re.search(PROTECTED, code)
        if m and ("name|" + m.group(0)) not in seen:
            seen.add("name|" + m.group(0)); out.append(("tamper" if w else "_mention", rel, n, m.group(0)))
        for perm, rx in RULES:
            m = re.search(rx, code)
            if m and (perm + "|" + m.group(0)) not in seen:
                seen.add(perm + "|" + m.group(0)); out.append((perm, rel, n, m.group(0).strip()[:80]))
        if '"' not in code and "'" not in code: continue
        glued = re.sub(r"[\"']\s*\+\s*[\"']", "", code)
        for sm in re.finditer(r"\"((?:[^\"\\]|\\.)*)\"|'((?:[^'\\]|\\.)*)'", glued):
            inside = (sm.group(1) or "") + (sm.group(2) or "")
            for h in HIDDEN:
                if h in inside and ("hidden|" + h) not in seen:
                    seen.add("hidden|" + h); out.append(("hidden_code", rel, n, '"%s" inside a string' % h))
    if text.count("char(") + text.count("String.chr(") > 12 or text.count("get_string_from_utf8") + text.count("get_string_from_ascii") > 4:
        out.append(("hidden_code", rel, 0, "builds text from character codes"))
def strings(v, acc):
    if isinstance(v, str): acc.append(v)
    elif isinstance(v, list): [strings(x, acc) for x in v]
    elif isinstance(v, dict):
        for k, x in v.items(): strings(k, acc); strings(x, acc)
def scan(root):
    out = []
    for dp, _, fs in os.walk(root):
        for f in sorted(fs):
            full = os.path.join(dp, f); rel = os.path.relpath(full, root); ext = f.rsplit(".", 1)[-1].lower()
            if ext in NATIVE: out.append(("native", rel, 0, ext)); continue
            if ext in ("zip", "pck"): out.append(("packs", rel, 0, "a pack inside the mod")); continue
            if ext not in CODE: continue
            text = open(full, encoding="utf-8").read()
            if ext == "json":
                data = json.loads(text)
                if f == "mod.json": data = data.get("patches", [])
                if isinstance(data, list):
                    for p in data:
                        if isinstance(p, dict) and isinstance(p.get("script"), str) and re.search(PROTECTED, p["script"]):
                            out.append(("tamper", rel, 0, p["script"]))
                acc = []; strings(data, acc); scan_code(rel, "\n".join(acc), out)
            else:
                scan_code(rel, text, out)
    wrote = any(x[0] == "_writes" for x in out)
    res = []
    for x in out:
        if x[0] == "_writes": continue
        if x[0] == "_mention":
            if wrote: res.append(("files", x[1], x[2], "names %s in a mod that writes files" % x[3]))
            continue
        res.append(x)
    return res
root = sys.argv[1]
declared = json.load(open(os.path.join(root, "mod.json"))).get("permissions", [])
found = scan(root)
perms = sorted(set(x[0] for x in found))
verdict = "blocked" if any(p in ("native", "tamper") for p in perms) else ("ask" if perms else "ok")
print("verdict:", verdict, "| found:", perms, "| declared:", declared, "| undeclared:", [p for p in perms if p not in declared])
for x in found[:30]: print("  ", x)
