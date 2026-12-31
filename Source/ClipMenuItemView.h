//
//  ClipMenuItemView.h
//  ClipMenu
//
//  A clip's row in the menu, with an X button that deletes the clip.
//  It takes its title, image and tag from the enclosing menu item.
//

#import <Cocoa/Cocoa.h>

@class ClipMenuItemView;

@protocol ClipMenuItemViewDelegate <NSObject>
- (void)clipMenuItemView:(ClipMenuItemView *)view didSelectWithEvent:(NSEvent *)event;
- (void)clipMenuItemViewDidClickDelete:(ClipMenuItemView *)view;
@end

@interface ClipMenuItemView : NSView
{
	NSMenuItem *menuItem;		// not retained; it owns this view
	id <ClipMenuItemViewDelegate> delegate;
	NSString *shortcut;
	BOOL highlighted;
	BOOL mouseOverDelete;
	NSTrackingArea *deleteTrackingArea;
}
@property (nonatomic, assign) BOOL highlighted;

/* shortcut is the digit to show after a Command symbol, or an empty string */
- (id)initWithMenuItem:(NSMenuItem *)anItem shortcut:(NSString *)aShortcut delegate:(id <ClipMenuItemViewDelegate>)aDelegate;
- (NSRect)deleteButtonRect;

@end
