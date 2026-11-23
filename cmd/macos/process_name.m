#import <AppKit/AppKit.h>
#import <moonbit.h>

// `setProcessName:` is the documented-by-usage way to relabel the process; it
// is not in the public AppKit headers, so declare the category locally to keep
// the build warning-free.
@interface NSProcessInfo (MoSpaceProcessName)
- (void)setProcessName:(NSString *)name;
@end

// The native menu bar's application menu takes its title from the process
// name, which AppKit derives from the executable file name (`macos.exe` for a
// bare MoonBit build). Rename the process so the menu reads "MoSpace".
MOONBIT_FFI_EXPORT
void mospace_install_process_name(void) {
  [[NSProcessInfo processInfo] setProcessName:@"MoSpace"];
}

// Settings load asynchronously inside the app, after AppKit has already
// decided which menu bar survives launch completion. Read the persisted
// interface language synchronously so `on_ready` can install the right bar.
MOONBIT_FFI_EXPORT
int32_t mospace_saved_language_is_english(void) {
  NSString *text = [[NSUserDefaults standardUserDefaults]
      stringForKey:@"mospace:app-settings:v1"];
  if (text.length == 0) {
    return 0;
  }
  NSData *data = [text dataUsingEncoding:NSUTF8StringEncoding];
  if (data == nil) {
    return 0;
  }
  id decoded = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
  if (![decoded isKindOfClass:[NSDictionary class]]) {
    return 0;
  }
  id language = [(NSDictionary *)decoded objectForKey:@"language"];
  return [language isKindOfClass:[NSString class]] &&
                 [language isEqualToString:@"en"]
             ? 1
             : 0;
}

// A bare executable's application menu takes its title from the executable
// file name and AppKit will not re-read the process name for it. Rename the
// installed top-level item explicitly after `set_system_menus` built the bar.
// Every reinstall also recreates the standard app-menu entries with AppKit
// defaults, so the language flag restores them in the selected language.
MOONBIT_FFI_EXPORT
void mospace_rename_application_menu(int32_t english) {
  NSMenu *mainMenu = NSApp.mainMenu;
  if (mainMenu == nil || mainMenu.numberOfItems == 0) {
    return;
  }
  NSMenuItem *applicationItem = [mainMenu itemAtIndex:0];
  applicationItem.title = @"MoSpace";
  applicationItem.submenu.title = @"MoSpace";
  BOOL useEnglish = english != 0;
  for (NSMenuItem *item in applicationItem.submenu.itemArray) {
    NSString *title = nil;
    if (item.submenu != nil &&
        ([item.submenu.title isEqualToString:@"Services"] ||
         [item.submenu.title isEqualToString:@"服务"] ||
         item.submenu == NSApp.servicesMenu)) {
      // The Services entry is the only standard app-menu item that opens a
      // submenu instead of sending an action. Its menu may outlive the one
      // registered with `setServicesMenu:`, so its title is the stable marker.
      title = useEnglish ? @"Services" : @"服务";
    } else if (item.action == @selector(orderFrontStandardAboutPanel:)) {
      title = useEnglish ? @"About MoSpace" : @"关于 MoSpace";
    } else if (item.action == @selector(hide:)) {
      title = useEnglish ? @"Hide MoSpace" : @"隐藏 MoSpace";
    } else if (item.action == @selector(hideOtherApplications:)) {
      title = useEnglish ? @"Hide Others" : @"隐藏其他";
    } else if (item.action == @selector(unhideAllApplications:)) {
      title = useEnglish ? @"Show All" : @"全部显示";
    } else if (item.action == @selector(terminate:)) {
      title = useEnglish ? @"Quit MoSpace" : @"退出 MoSpace";
    }
    if (title != nil) {
      item.title = title;
      if (item.submenu != nil) {
        item.submenu.title = title;
      }
    }
  }
}

// The launch window's host applies the app's hidden/unified titlebar, but
// MoUI's scene-opened windows only get a transparent, full-size content view.
// That leaves a visible native titlebar above the app's own title row, so a
// second window looks like it has two stacked headers. Hide the native title
// and let its content extend under the titlebar once the window exists. The
// programmatic title stays set, which keeps the session-id lookup below
// deterministic.
static void mospace_unify_scene_window(NSWindow *window) {
  if (window == nil) {
    return;
  }
  if (![window.title hasPrefix:@"MoSpace "]) {
    return;
  }
  window.titleVisibility = NSWindowTitleHidden;
  window.titlebarAppearsTransparent = YES;
  window.styleMask |= NSWindowStyleMaskFullSizeContentView;
}

// Menu actions are global, but each window has its own runtime. The entry
// point titles the launch window `MoSpace` and additional windows
// `MoSpace N`; the suffix is the app-level session id (launch window = 0).
// Resolve the key window's title back to that id so a menu click or shortcut
// can be dispatched to the window the user is actually looking at.
MOONBIT_FFI_EXPORT
int32_t mospace_key_window_session_id(void) {
  NSWindow *window = NSApp.keyWindow ?: NSApp.mainWindow;
  if (window == nil) {
    return -1;
  }
  mospace_unify_scene_window(window);
  NSString *title = window.title;
  if ([title isEqualToString:@"MoSpace"]) {
    return 0;
  }
  if (![title hasPrefix:@"MoSpace "]) {
    return -1;
  }
  NSInteger suffix = [[title substringFromIndex:8] integerValue];
  return suffix >= 2 ? (int32_t)(suffix - 1) : -1;
}

// Close the window that invoked the command through AppKit's normal close
// path. `performClose:` runs the delegate's windowShouldClose, which is how
// MoUI disposes the matching runtime and leaves the remaining windows alive.
MOONBIT_FFI_EXPORT
int32_t mospace_close_key_window(void) {
  NSWindow *window = NSApp.keyWindow ?: NSApp.mainWindow;
  if (window == nil) {
    return 0;
  }
  [window performClose:nil];
  return 1;
}
