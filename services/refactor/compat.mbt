///|
// Explicit trait method re-exports for #derive, matching current MoonBit guidance.

///|
pub extend EditError with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend FileEdits with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend FileEdits with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend FileEdits with Eq::{not_equal, equal}

///|
pub extend RenameError with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend RenameError with Show::{to_string, output}

///|
pub extend RenamePlan with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend RenamePlan with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend RenamePlan with Eq::{not_equal, equal}

///|
pub extend TextEdit with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend TextEdit with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend TextEdit with Eq::{not_equal, equal}
