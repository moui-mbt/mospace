///|
// Explicit trait method re-exports for #derive, matching current MoonBit guidance.

///|
pub extend Backlink with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend Backlink with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend Backlink with Eq::{not_equal, equal}

///|
pub extend BrokenLink with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend BrokenLink with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend BrokenLink with Eq::{not_equal, equal}

///|
pub extend DocumentRecord with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend DocumentRecord with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend DocumentRecord with Eq::{not_equal, equal}

///|
pub extend HeadingRecord with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend HeadingRecord with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend HeadingRecord with Eq::{not_equal, equal}

///|
pub extend SearchHit with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend SearchHit with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend SearchHit with Eq::{not_equal, equal}

///|
pub extend SearchIndex with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend SearchQuery with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend SearchQuery with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend SearchQuery with Eq::{not_equal, equal}
