///|
// Explicit trait method re-exports for #derive, matching current MoonBit guidance.

///|
pub extend AiError with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend AiError with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend AiError with Eq::{not_equal, equal}

///|
pub extend AiSession with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend AiStatus with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend AiStatus with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend AiStatus with Eq::{not_equal, equal}

///|
pub extend ChatMessage with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend ChatMessage with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend ChatMessage with Eq::{not_equal, equal}

///|
pub extend ChatRole with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend ChatRole with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend ChatRole with Eq::{not_equal, equal}

///|
pub extend CitationReport with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend CitationReport with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend CitationReport with Eq::{not_equal, equal}

///|
pub extend ContextBundle with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend ContextBundle with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend ContextBundle with Eq::{not_equal, equal}

///|
pub extend EditProposal with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend EditProposal with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend EditProposal with Eq::{not_equal, equal}

///|
pub extend ProposalKind with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend ProposalKind with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend ProposalKind with Eq::{not_equal, equal}

///|
pub extend ProposalResult with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend ProposalResult with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend ProposalResult with Eq::{not_equal, equal}

///|
pub extend ProviderConfig with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend SourceSnippet with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub extend SourceSnippet with @moonbitlang/core/json.ToJson::{to_json}

///|
pub extend SourceSnippet with Eq::{not_equal, equal}
