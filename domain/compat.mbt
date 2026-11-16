///|
// Explicit trait method re-exports for #derive, matching current MoonBit guidance.

///|
pub extend ContentFingerprint with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend ContentFingerprint with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend ContentFingerprint with Eq::{not_equal, equal}

///|
pub extend DocumentSnapshot with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend DocumentSnapshot with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend DocumentSnapshot with Eq::{not_equal, equal}

///|
pub extend LinkKind with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend LinkKind with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend LinkKind with Eq::{not_equal, equal}

///|
pub extend LinkOccurrence with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend LinkOccurrence with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend LinkOccurrence with Eq::{not_equal, equal}

///|
pub extend LinkStatus with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend LinkStatus with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend LinkStatus with Eq::{not_equal, equal}

///|
pub extend ResolveResult with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend ResolveResult with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend ResolveResult with Eq::{not_equal, equal}

///|
pub extend ResourceEntry with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend ResourceEntry with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend ResourceEntry with Eq::{not_equal, equal}

///|
pub extend ResourceKind with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend ResourceKind with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend ResourceKind with Eq::{not_equal, equal}

///|
pub extend Revision with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend Revision with @moonbitlang/core/json.FromJson::{from_json}

///|
pub extend Revision with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend Revision with Eq::{not_equal, equal}

///|
pub extend WorkspaceConfig with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend WorkspaceConfig with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend WorkspaceConfig with Eq::{not_equal, equal}
