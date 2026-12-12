namespace container_volumes;
import std;
import os;
import json;
struct Attachment { instance: u8[..64], volume: u8[..63], target: u8[..512], readonly: bool, temporary: bool, base: u8[..4095] = "" }
fn volumes_diagnostic(rc: i64) -> const u8[:] {
    if rc == 0 { return "ok"; } if rc == 1 { return "invalid volume request"; } if rc == 2 { return "conflicting attachment"; }
    if rc == 3 { return "missing or unsafe directory"; } if rc == 4 { return "temporary directory already exists"; }
    if rc == 5 { return "directory operation failed"; } if rc == 6 { return "not attached"; } return "attachment limit";
}
fn name_ok(name: const u8[:]) -> bool {
    if name.len < 1 || name.len > 63 || name[0] == 45 || name[name.len - 1] == 45 { return false; }
    for c in name { if !(c >= 97 && c <= 122) && !(c >= 48 && c <= 57) && c != 45 { return false; } } return true;
}
fn target_ok(path: const u8[:]) -> bool {
    if path.len < 2 || path.len > 512 || path[0] != 47 || ends_with(path, "/") { return false; }
    for part in split(path[1..], 47) {
        if part.len == 0 || part.len > 255 || part == "." || part == ".." { return false; }
        for c in part { if c < 32 || c > 126 || c == 92 { return false; } }
    }
    return true;
}
fn overlap(a: const u8[:], b: const u8[:]) -> bool {
    return a == b || (a.len > b.len && a[b.len] == 47 && starts_with(a, b)) || (b.len > a.len && b[a.len] == 47 && starts_with(b, a));
}
// A table belongs to a single trusted, stable root. Calls are serialized.
// Persistent sources must already exist. Temporary sources are exclusive.
fn attach_volume(root: const u8[:], request: const Attachment&, table: Attachment[>..]&, changed: bool&) -> i64 {
    if !name_ok(request.instance) || !name_ok(request.volume) || !target_ok(request.target) { return 1; }
    if root.len == 0 || root.len > 3000 || contains(root, 0) || stat_kind(root, false) != 2 { return 3; }
    var directory = str(""); if !realpath(root, directory) || directory.len > 4095 { return 3; }
    let source = str(root, "/", request.volume); let kind = stat_kind(source, false);
    for old in table {
        if old.base[..] != directory[..] { return 3; }
        let same = old.volume[..] == request.volume[..];
        if old.instance[..] == request.instance[..] && overlap(old.target, request.target) {
            if !same || old.target[..] != request.target[..] || old.readonly != request.readonly || old.temporary != request.temporary { return 2; }
            if kind != 2 { return 3; } changed = false; return 0;
        }
        if same && (old.temporary || request.temporary || !old.readonly || !request.readonly) { return 2; }
    }
    if table.len >= 128 { return 7; }
    if request.temporary {
        if kind != 0 { return 4; }
        if !make_dir(source) { return 5; }
    } else if kind != 2 { return 3; }
    var saved = request; saved.base = directory; table.push(saved); changed = true; return 0;
}
fn detach(root: const u8[:], instance: const u8[:], target: const u8[:], table: Attachment[>..]&) -> i64 {
    if !name_ok(instance) || !target_ok(target) { return 1; }
    if root.len == 0 || contains(root, 0) || stat_kind(root, false) != 2 { return 3; }
    var directory = str(""); if !realpath(root, directory) { return 3; }
    for i in table.len {
        let old = table[i]; if old.base[..] != directory[..] { return 3; } if old.instance[..] != instance || old.target[..] != target { continue; }
        if !name_ok(old.volume) { return 1; }
        if old.temporary {
            let dir = str(root, "/", old.volume); if stat_kind(dir, false) != 2 { return 3; }
            if !delete_dir(dir) { return 5; }
        }
        for j in i + 1..table.len { table[j - 1] = table[j]; } table.pop(); return 0;
    }
    return 6;
}
fn mounts(root: const u8[:], instance: const u8[:], table: const Attachment[:], out: u8[>..]&) -> i64 {
    if !name_ok(instance) || root.len == 0 || contains(root, 0) || stat_kind(root, false) != 2 { return 3; }
    var base = str(""); if !realpath(root, base) { return 3; }
    var json_text = str("["); var first = true;
    for item in table {
        if item.base[..] != base[..] { return 3; }
        if item.instance[..] != instance { continue; }
        if !name_ok(item.volume) || !target_ok(item.target) { return 1; }
        let source = str(base, "/", item.volume); if stat_kind(source, false) != 2 { return 3; }
        if !first { json_text.push(44); } first = false;
        json_text.append("{\"type\":\"bind\",\"source\":"); json::format_string(json_text, source);
        json_text.append(",\"destination\":"); json::format_string(json_text, item.target);
        json_text.append(if item.readonly { ",\"options\":[\"bind\",\"ro\"]}" } else { ",\"options\":[\"bind\",\"rw\"]}" });
    }
    json_text.push(93); out.clear(); out.append(json_text); return 0;
}
