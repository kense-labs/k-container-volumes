import std;
import container_volumes from "..";
import os;
fn main() {
    let root = str("mount-", random_seed()); assert(make_dir(root)); let keep = str(root, "/persist"); assert(make_dir(keep));
    var table: container_volumes::Attachment[>..] = []; var change = false;
    let cfg = container_volumes::Attachment { "node", "persist", "/etc/config", true, false, "" };
    let tmp = container_volumes::Attachment { "node", "scratch", "/data", false, true, "" };
    assert(container_volumes::attach_volume(root, cfg, table, change) == 0 && change);
    assert(container_volumes::attach_volume(root, cfg, table, change) == 0 && !change);
    assert(container_volumes::attach_volume(root, tmp, table, change) == 0 && change);
    var plan = str(""); assert(container_volumes::mounts(root, "node", table, plan) == 0 && find(plan, "\"bind\",\"ro\"") >= 0 && find(plan, "\"bind\",\"rw\"") >= 0);
    let wrong = str(keep, "/scratch"); assert(make_dir(wrong));
    assert(container_volumes::detach(keep, "node", "/data", table) == 3 && is_dir(wrong) && table.len == 2 && delete_dir(wrong));
    let file = str(root, "/scratch/retain"); assert(write_file(file, "user"));
    assert(container_volumes::detach(root, "node", "/data", table) == 5 && table.len == 2 && stat_size(file, false) == 4);
    assert(delete_file(file) && container_volumes::detach(root, "node", "/data", table) == 0 && stat_kind(str(root, "/scratch"), false) == 0);
    assert(container_volumes::detach(root, "node", "/etc/config", table) == 0 && table.len == 0 && is_dir(keep));
    assert(container_volumes::attach_volume(root, tmp, table, change) == 0);
    let conflict = container_volumes::Attachment { "node", "other", "/data/log", false, true, "" };
    assert(container_volumes::attach_volume(root, conflict, table, change) == 2 && table.len == 1);
    assert(container_volumes::detach(root, "node", "/data", table) == 0 && delete_dir(keep) && delete_dir(root));
    assert(container_volumes::volumes_diagnostic(2) == "conflicting attachment"); print("E2E OK");
}
