//
//  MenuToolTip.h
//  ClipMenu
//
//  Tool tips for menu items. AppKit's own can be left on screen after a menu
//  closes, with no way to dismiss them, so ClipMenu shows and hides its own.
//

#import <Cocoa/Cocoa.h>

@interface MenuToolTip : NSObject
{
	NSPanel *panel;
	NSTextField *label;
	NSString *pendingText;
}
+ (void)setText:(NSString *)text forMenuItem:(NSMenuItem *)item;
+ (NSString *)textForMenuItem:(NSMenuItem *)item;

- (void)scheduleForMenuItem:(NSMenuItem *)item;
- (void)hide;
- (BOOL)isVisible;
@end
