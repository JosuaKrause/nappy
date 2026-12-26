use super::*;

fn keys(map: &OrderedMap<&'static str, i64>) -> Vec<&'static str> {
    map.keys().copied().collect()
}

#[test]
fn a_key_keeps_its_place_until_it_is_taken_out() {
    let mut map: OrderedMap<_, _> = [("north", 1), ("east", 2), ("south", 3)]
        .into_iter()
        .collect();
    map.insert("north", 4);
    assert_eq!(keys(&map), ["north", "east", "south"]);
    map.erase(&"north");
    assert_eq!(keys(&map), ["east", "south"]);
    map.insert("north", 5);
    assert_eq!(keys(&map), ["east", "south", "north"]);
}
