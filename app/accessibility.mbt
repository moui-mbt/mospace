///|
/// Keyboard focus chrome for custom-drawn controls.
///
/// A pointer tap already knows what it activates, but a Tab user needs two
/// things the painted row cannot provide by itself: a focus stop in the right
/// place and a visible ring on the current stop. `FocusFrame` owns exactly
/// those two jobs. The child keeps the pointer gesture and its semantics; the
/// frame only maps Enter/Space to the same message and paints a 2pt ring when
/// the runtime reports that this element is focused.
priv struct FocusFrame {
  message : Msg
  radius : Double
  key : String
  /// Keys the wrapped control handles itself before the Enter/Space fallback.
  /// A tree row returns `None` for every key it does not own, so typing and
  /// global shortcuts still fall through to the runtime.
  key_handler : ((@core.KeyboardEvent) -> Msg?)?
}

///|
impl @core.ViewNode for FocusFrame with fn identity(self) {
  @core.ViewIdentity::new(kind="FocusFrame", key=Some(self.key))
}

///|
impl @core.ViewNode for FocusFrame with fn declaration(_self) {
  // The ring is painted from `ctx.focused`, which is session state rather than
  // view data. Caching the no-ring frame would make the first Tab press reuse
  // an unringed layer.
  @core.ViewDeclaration::uncacheable()
}

///|
impl @core.ViewNode for FocusFrame with fn layout(_self, ctx) {
  let child_size = match ctx.child_sizes {
    [size, ..] => size
    [] => @core.Size::new(width=0.0, height=0.0)
  }
  let size = ctx.constraints.constrain(child_size)
  @core.ViewLayoutResult::new(size~, child_frames=[
    @core.Rect::new(x=0.0, y=0.0, width=size.width, height=size.height),
  ])
}

///|
impl @core.ViewNode for FocusFrame with fn focusable(_self) {
  true
}

///|
/// The last input source seen by the runtime. A focus ring is a navigation aid
/// for keyboard users: after a pointer press the user already knows where the
/// focus went, and a ring left behind reads as a selection. The event observer
/// flips this before the frame that follows the event, so the ring never lags a
/// keystroke by a frame.
let keyboard_focus_mode : Ref[Bool] = Ref(false)

///|
fn keyboard_focus_active() -> Bool {
  keyboard_focus_mode.val
}

///|
/// Record a keyboard event as the latest input source.
fn note_keyboard_input() -> Unit {
  keyboard_focus_mode.val = true
}

///|
/// Record a pointer press as the latest input source.
fn note_pointer_input() -> Unit {
  keyboard_focus_mode.val = false
}

///|
impl @core.ViewNode for FocusFrame with fn paint(self, ctx) {
  let commands : Array[@core.DrawCommand] = []
  if ctx.focused && keyboard_focus_active() {
    let inset = 1.0
    let width = (ctx.frame.size.width - inset * 2.0).max(0.0)
    let height = (ctx.frame.size.height - inset * 2.0).max(0.0)
    if width > 0.0 && height > 0.0 {
      commands.push(
        @core.DrawCommand::StrokeRoundedRect(
          @core.RoundedRect::new(
            rect=@core.Rect::new(x=inset, y=inset, width~, height~),
            // Keep the ring inside the control's own box. An outside stroke
            // would spill into the neighboring tab or tree row.
            radius=(self.radius - inset).max(1.0),
          ),
          ctx.environment.theme.palette.focus,
          2.0,
        ),
      )
    }
  }
  { ..@core.ViewPaintPlan::empty(), post_commands: commands, }
}

///|
/// Wrap a custom-drawn visual in a keyboard focus frame. The child is removed
/// from Tab traversal so there is still exactly one stop per control; pointer
/// taps, drags, context menus and descendant semantics stay on the child.
fn focus_frame(
  child : @core.View[Msg],
  message : Msg,
  key~ : String,
  radius~ : Double = 6.0,
  on_key~ : ((@core.KeyboardEvent) -> Msg?)? = None,
) -> @core.View[Msg] {
  let visual = child.focusable(focusable=false)
  @core.View::from_node(
    FocusFrame::{ message, radius, key, key_handler: on_key, },
    children=_node => [visual],
    event=(node, ctx) => {
      match ctx.event {
        @core.Keyboard(event) =>
          if !ctx.focused || !event.pressed {
            @core.ViewEventResult::ignored()
          } else {
            let handled = match node.key_handler {
              Some(handler) => handler(event)
              None => None
            }
            match handled {
              Some(message) => @core.ViewEventResult::message(message)
              None =>
                if event.key == "Enter" || event.key == " " {
                  @core.ViewEventResult::message(node.message)
                } else {
                  @core.ViewEventResult::ignored()
                }
            }
          }
        _ => @core.ViewEventResult::ignored()
      }
    },
  )
}

///|
/// A complete accessible action for a custom-drawn container: pointer tap,
/// keyboard Enter/Space, one semantics node with a role and label, and a focus
/// ring. The visual subtree's own semantics are hidden so a screen reader
/// announces "关闭标签" once instead of also hearing a nested generic Button.
fn action_control(
  child : @core.View[Msg],
  message : Msg,
  label : String,
  key~ : String,
  role~ : @core.SemanticsRole = @core.SemanticsRole::Button,
  selected~ : Bool? = None,
  expanded~ : Bool? = None,
  radius~ : Double = 6.0,
  disabled~ : Bool = false,
  on_key~ : ((@core.KeyboardEvent) -> Msg?)? = None,
) -> @core.View[Msg] {
  // Pointer activation must be transparent: `on_tap` would add its own
  // focusable Button element, duplicating this control's focus stop.
  let visual = child.on_tap_with_frame((_, _) => message).hide_semantics()
  let framed = focus_frame(visual, message, key~, radius~, on_key~)
  let view = framed.semantics_role(role).accessibility_label(label)
  let view = match selected {
    Some(value) => view.semantics_selected(selected=value)
    None => view
  }
  let view = match expanded {
    Some(value) => view.semantics_expanded(expanded=value)
    None => view
  }
  if disabled {
    view.disabled(disabled=true)
  } else {
    view
  }
}
