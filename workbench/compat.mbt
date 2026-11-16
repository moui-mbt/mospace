///|
// Explicit trait method re-exports for #derive, matching current MoonBit guidance.

///|
pub extend CloseResult with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend CloseResult with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend CloseResult with Eq::{not_equal, equal}

///|
pub extend DocHistory with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend DocumentStore with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend DocumentStore with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend DocumentStore with Eq::{not_equal, equal}

///|
pub extend DocumentView with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend DocumentView with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend DocumentView with Eq::{not_equal, equal}

///|
pub extend EditorGroupState with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend EditorGroupState with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend EditorGroupState with Eq::{not_equal, equal}

///|
pub extend HistoryEntry with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend HistoryEntry with Eq::{not_equal, equal}

///|
pub extend LayoutState with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend LayoutState with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend LayoutState with Eq::{not_equal, equal}

///|
pub extend Location with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend Location with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend Location with Eq::{not_equal, equal}

///|
pub extend NavigationHistory with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend NavigationHistory with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend NavigationHistory with Eq::{not_equal, equal}

///|
pub extend OpenDocument with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend OpenDocument with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend OpenDocument with Eq::{not_equal, equal}

///|
pub extend Tab with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend Tab with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend Tab with Eq::{not_equal, equal}
