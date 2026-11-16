///|
// Explicit trait method re-exports for #derive, matching current MoonBit guidance.

///|
pub extend DraftRecord with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend DraftRecord with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend DraftRecord with Eq::{not_equal, equal}

///|
pub extend OperationRecord with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend OperationRecord with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend OperationRecord with Eq::{not_equal, equal}

///|
pub extend OperationState with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend OperationState with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend OperationState with Eq::{not_equal, equal}

///|
pub extend OperationStep with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend OperationStep with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend OperationStep with Eq::{not_equal, equal}
