//! R51-C02 element Ultimates: shared rules, field primitives and shipped content.

use game_core::testing::TEST_PACK_JSON;
use game_core::Pack;
use serde_json::{json, Value};
use std::sync::Arc;

/// The test pack after an edit, loaded.
fn pack_with(edit: impl FnOnce(&mut Value)) -> Result<Arc<Pack>, game_core::PackError> {
    let mut v: Value = serde_json::from_str(TEST_PACK_JSON).unwrap();
    edit(&mut v);
    Pack::from_json(&v.to_string()).map(Arc::new)
}

fn push(v: &mut Value, key: &str, item: Value) {
    v[key].as_array_mut().unwrap().push(item);
}

fn action<'a>(v: &'a mut Value, id: &str) -> &'a mut Value {
    v["actions"]
        .as_array_mut()
        .unwrap()
        .iter_mut()
        .find(|a| a["id"] == id)
        .unwrap()
}

#[test]
fn variant_with_a_different_meter_cost_is_rejected() {
    let err = pack_with(|v| {
        push(
            v,
            "actions",
            json!({ "id": "free_ult", "windup": 2, "active": 2, "recovery": 2 }),
        );
        action(v, "ultimate")["variants"] = json!({ "fire": "free_ult" });
    })
    .unwrap_err();
    assert!(
        format!("{err:?}").contains("meter_cost must match"),
        "{err:?}"
    );
}
