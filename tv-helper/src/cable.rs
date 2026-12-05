//! The power-on hook uses the same connected-HDMI selection policy as the dock.
//! Root is used only for the documented TV service calls; no system files are edited.
use crate::{Result, accepted, system::{self, System}};
use serde_json::{Value, json};

fn hdmi_id(id: &str) -> bool {
    id.strip_prefix("com.webos.app.hdmi")
        .and_then(|s| s.parse::<u8>().ok())
        .is_some_and(|n| n > 0 && n < 100 && id == format!("com.webos.app.hdmi{n}"))
}
fn choose(devices: &Value, preferred: Option<&str>) -> Option<String> {
    let mut candidates = Vec::new();
    let devices = devices.as_array()?;
    if devices.len() > 128 { return None; }
    for d in devices {
        let Some(id) = d["appId"].as_str().filter(|id| hdmi_id(id)) else { continue; };
        if d["hdmiPlugIn"].as_bool().or_else(|| d["connected"].as_bool()) != Some(true) { continue; }
        if devices.iter().filter(|entry| entry["appId"].as_str() == Some(id)).count() != 1 { continue; }
        candidates.push((id, d["hdmiSignalExist"].as_bool() == Some(true)));
    }
    if let Some(id) = preferred.filter(|id| candidates.iter().any(|(candidate, _)| candidate == id)) { return Some(id.into()); }
    if candidates.len() == 1 { return Some(candidates[0].0.into()); }
    let active: Vec<_> = candidates.iter().filter(|(_, signal)| *signal).collect();
    (active.len() == 1).then(|| active[0].0.to_owned())
}
fn preferred(system: &impl System) -> Option<String> {
    for path in [
        "/media/developer/com.ecklf.luma/preferences.json",
        "/media/developer/temp/com.ecklf.luma/preferences.json",
        "/media/internal/.com.ecklf.luma/preferences.json",
    ] {
        if let Ok(bytes) = system::read(system, path, 1024 * 1024) {
            if let Ok(value) = serde_json::from_slice::<Value>(&bytes) {
                if let Some(id) = value["cable_input"].as_str().filter(|id| hdmi_id(id)) {
                    return Some(id.into());
                }
            }
        }
    }
    None
}
pub fn switch(system: &impl System) -> Result<Value> {
    system::root(system)?;
    let power = accepted(system::luna(system, "com.webos.service.tvpower", "power/getPowerState", &json!({}))?)?;
    if power["state"] != "Active" {
        return Ok(json!({"returnValue":true,"skipped":"TV not active"}));
    }
    let reply = accepted(system::luna(system, "com.webos.service.eim", "getAllInputStatus", &json!({}))?)?;
    let Some(id) = choose(&reply["devices"], preferred(system).as_deref()) else {
        return Ok(json!({"returnValue":true,"skipped":"No unambiguous connected HDMI"}));
    };
    // If cable TV was restored normally, don't interrupt it or reload it.
    let foreground = accepted(system::luna(system, "com.webos.applicationManager", "getForegroundAppInfo", &json!({}))?)?;
    if foreground["appId"].as_str() == Some(id.as_str()) {
        return Ok(json!({"returnValue":true,"alreadyActive":id}));
    }
    accepted(system::luna(system, "com.webos.applicationManager", "launch", &json!({"id":id}))?)
}
#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn choose_connected_preferred_and_do_not_guess() {
        let single = json!([{"appId":"com.webos.app.hdmi2","hdmiPlugIn":true}, {"appId":"com.webos.app.hdmi1","hdmiPlugIn":false,"connected":true}]);
        assert_eq!(choose(&single, None).as_deref(), Some("com.webos.app.hdmi2"));
        let multiple = json!([{"appId":"com.webos.app.hdmi2","hdmiPlugIn":true},{"appId":"com.webos.app.hdmi1","hdmiPlugIn":true}]);
        assert_eq!(choose(&multiple, None), None);
        assert_eq!(choose(&multiple, Some("com.webos.app.hdmi1")).as_deref(), Some("com.webos.app.hdmi1"));
        assert_eq!(choose(&json!([]), None), None);
    }
}
