///|
// Explicit trait method re-exports for #derive, matching current MoonBit guidance.

///|
pub extend DecodedText with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend DecodedText with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend DecodedText with Eq::{not_equal, equal}

///|
pub extend DirectoryEntry with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend DirectoryEntry with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend DirectoryEntry with Eq::{not_equal, equal}

///|
pub extend FsError with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend FsError with Show::{to_string, output}

///|
pub extend LineEnding with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend LineEnding with @moonbitlang/core/json.FromJson::{from_json}

///|
pub extend LineEnding with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend LineEnding with Eq::{not_equal, equal}

///|
pub extend LoadedFile with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend LoadedFile with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend LoadedFile with Eq::{not_equal, equal}

///|
pub extend SaveResult with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend SaveResult with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend SaveResult with Eq::{not_equal, equal}

///|
pub extend TextEncoding with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend TextEncoding with @moonbitlang/core/json.FromJson::{from_json}

///|
pub extend TextEncoding with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend TextEncoding with Eq::{not_equal, equal}

///|
pub extend WatchBatch with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend WatchBatch with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend WatchBatch with Eq::{not_equal, equal}

///|
pub extend WatchChange with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend WatchChange with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend WatchChange with Eq::{not_equal, equal}

///|
pub extend WatchEvent with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend WatchEvent with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend WatchEvent with Eq::{not_equal, equal}

///|
pub extend WatchKind with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend WatchKind with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend WatchKind with Eq::{not_equal, equal}

///|
pub extend WatcherState with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend WriteDecision with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend WriteDecision with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend WriteDecision with Eq::{not_equal, equal}

///|
pub extend ImportOutcome with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend ImportOutcome with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend ImportOutcome with Eq::{not_equal, equal}
