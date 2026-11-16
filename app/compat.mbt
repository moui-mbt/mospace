///|
// Explicit trait method re-exports for #derive, matching current MoonBit guidance.

///|
pub extend AiPanelState with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend AiTask with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend AiTask with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend AiTask with Eq::{not_equal, equal}

///|
pub extend AppViewMode with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend AppViewMode with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend AppViewMode with Eq::{not_equal, equal}

///|
pub extend TreeRow with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend TreeRow with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend TreeRow with Eq::{not_equal, equal}
