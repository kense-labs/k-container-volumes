import std;
import container_volumes from "..";
fn law(index: i64, expected: bool, actual: bool, post: bool) {
    print(index, " ", if expected { 1 } else { 0 }, " ", if actual { 1 } else { 0 }, " ", if post { 1 } else { 0 });
}
import os;
fn main() {
    var k = 0; let root = str("vol-", random_seed()); assert(make_dir(root));
    assert(make_dir(str(root, "/a")) && make_dir(str(root, "/b")));
    let targets = ["/data", "/data/sub", "/database", "/x", "/../x", "//x", "/x/"];
    for who in 2 { for source in 3 { for t in targets.len { for ro in 2 { for tmp in 2 { for prev in 2 {
        var table: container_volumes::Attachment[>..] = []; var made = false; let initial = container_volumes::Attachment { "one", "a", "/data", prev == 1, false, "" }; assert(container_volumes::attach_volume(root, initial, table, made) == 0 && made);
        let req = container_volumes::Attachment { if who == 0 { "one" } else { "two" }, if source == 0 { "a" } else if source == 1 { "b" } else { "c" }, targets[t], ro == 1, tmp == 1, "" };
        var changed = true;
        let rc = container_volumes::attach_volume(root, req, table, changed);
        let repeat = who == 0 && source == 0 && t == 0 && prev == ro && tmp == 0;
        let conflict = (who == 0 && t < 2) || (source == 0 && !(tmp == 0 && prev == 1 && ro == 1));
        let code = if t >= 4 { 1 } else if repeat { 0 } else if conflict { 2 } else if tmp == 1 && source < 2 { 4 } else if tmp == 0 && source == 2 { 3 } else { 0 };
        let added = code == 0 && !repeat;
        var post = table.len == (if added { 2 } else { 1 }) && changed == !repeat && table[0].volume[..] == "a" && table[0].readonly == (prev == 1);
        if rc == 0 && table.len == 2 { post = post && container_volumes::detach(root, req.instance, req.target, table) == 0; }
        post = post && table.len == 1 && stat_kind(str(root, "/c"), false) == 0;
        law(k, code == 0, rc == 0, post && rc == code); k += 1;
    } } } } } }
    assert(delete_dir(str(root, "/a")) && delete_dir(str(root, "/b")) && delete_dir(root));
}
