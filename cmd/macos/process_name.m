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

// A bare executable's application menu takes its title from the executable
// file name and AppKit will not re-read the process name for it. Rename the
// installed top-level item explicitly after `set_system_menus` built the bar.
MOONBIT_FFI_EXPORT
void mospace_rename_application_menu(void) {
  NSMenu *mainMenu = NSApp.mainMenu;
  if (mainMenu == nil || mainMenu.numberOfItems == 0) {
    return;
  }
  NSMenuItem *applicationItem = [mainMenu itemAtIndex:0];
  applicationItem.title = @"MoSpace";
  applicationItem.submenu.title = @"MoSpace";
  // The backend builds the standard app-menu entries with AppKit's English
  // defaults. Localize the titles; their native actions stay untouched.
  NSDictionary<NSString *, NSString *> *localized = @{
    @"About MoSpace" : @"关于 MoSpace",
    @"Services" : @"服务",
    @"Hide MoSpace" : @"隐藏 MoSpace",
    @"Hide Others" : @"隐藏其他",
    @"Show All" : @"全部显示",
    @"Quit MoSpace" : @"退出 MoSpace",
    @"About" : @"关于 MoSpace",
    @"Hide" : @"隐藏 MoSpace",
    @"Quit" : @"退出 MoSpace",
  };
  for (NSMenuItem *item in applicationItem.submenu.itemArray) {
    NSString *translated = localized[item.title];
    if (translated != nil) {
      item.title = translated;
    }
  }
}
