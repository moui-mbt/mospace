///|
#derive(Eq, Debug, ToJson)
pub(all) enum ProposalKind {
  InsertAtCursor
  ReplaceSelection
  NewNote
}

///|
/// A model result prepared for explicit application. The proposal stores the
/// exact document revision it was generated against; applying it after any
/// edit is refused instead of silently overwriting newer text.
#derive(Eq, Debug, ToJson)
pub(all) struct EditProposal {
  kind : ProposalKind
  target_path : String
  base_revision : @domain.Revision
  from : Int32
  to : Int32
  text : String
  sources : Array[SourceSnippet]
}

///|
#derive(Eq, Debug, ToJson)
pub(all) enum ProposalResult {
  Applied(text~ : String, caret~ : Int32)
  StaleRevision
  InvalidRange
  NotApplicable
}

///|
/// Apply an insert/replace proposal to a text snapshot. New-note proposals are
/// handled by the file service, not by this function.
pub fn apply_proposal(
  current_text : String,
  current_revision : @domain.Revision,
  proposal : EditProposal,
) -> ProposalResult {
  if current_revision != proposal.base_revision {
    return StaleRevision
  }
  match proposal.kind {
    NewNote => NotApplicable
    InsertAtCursor | ReplaceSelection => {
      let length = current_text.length()
      let from = proposal.from
      let to = proposal.to
      if from < 0 || to < from || to > length {
        return InvalidRange
      }
      let chars = current_text.to_array()
      let out = StringBuilder()
      out.write_string(String::from_array(chars[:from]))
      out.write_string(proposal.text)
      out.write_string(String::from_array(chars[to:]))
      Applied(text=out.to_string(), caret=from + proposal.text.length())
    }
  }
}

///|
/// Build the body of a new note from a proposal. Sources are written as a
/// durable appendix so the note remains auditable after the chat is deleted.
pub fn new_note_body(proposal : EditProposal, title : String) -> String {
  let appendix = render_source_appendix(proposal.sources)
  "# " + title + "\n\n" + proposal.text + appendix
}
