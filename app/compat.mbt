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

///|
pub extend InspectorTab with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend InspectorTab with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend InspectorTab with Eq::{not_equal, equal}

///|
pub extend SidebarTab with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend SidebarTab with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend SidebarTab with Eq::{not_equal, equal}

///|
pub extend PaletteMode with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend PaletteMode with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend PaletteMode with Eq::{not_equal, equal}

///|
pub extend TagSummary with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend TagSummary with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend TagSummary with Eq::{not_equal, equal}

///|
pub extend FileViewMode with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend FileViewMode with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend FileViewMode with Eq::{not_equal, equal}

///|
pub extend ResizeTarget with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend ResizeTarget with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend ResizeTarget with Eq::{not_equal, equal}
