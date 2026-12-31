//
//  Stand-ins for the BWToolkit classes named in SnippetEditor.xib.
//  BWToolkit has no arm64 build; standard AppKit views cover what ClipMenu needs.
//

#import <Cocoa/Cocoa.h>

#define kMinPaneSize 80.0

@interface BWCustomView : NSView
@end
@implementation BWCustomView
@end

@interface BWSplitView : NSSplitView <NSSplitViewDelegate>
@end
@implementation BWSplitView

- (void)awakeFromNib
{
	if ([self delegate] == nil) {
		[self setDelegate:self];
	}
}

- (CGFloat)splitView:(NSSplitView *)splitView constrainMinCoordinate:(CGFloat)proposed ofSubviewAt:(NSInteger)index
{
	return proposed + kMinPaneSize;
}

- (CGFloat)splitView:(NSSplitView *)splitView constrainMaxCoordinate:(CGFloat)proposed ofSubviewAt:(NSInteger)index
{
	return proposed - kMinPaneSize;
}

@end

@interface BWAnchoredButtonBar : NSView
@end
@implementation BWAnchoredButtonBar

- (void)drawRect:(NSRect)dirtyRect
{
	NSRect bounds = [self bounds];
	[[NSColor windowBackgroundColor] set];
	NSRectFill(bounds);
	[[NSColor separatorColor] set];
	NSRectFillUsingOperation(NSMakeRect(NSMinX(bounds), NSMaxY(bounds) - 1, NSWidth(bounds), 1),
							 NSCompositingOperationSourceOver);
}

@end

@interface BWAnchoredButton : NSButton
@end
@implementation BWAnchoredButton

- (void)awakeFromNib
{
	[self setBordered:NO];
	[[self image] setTemplate:YES];		// the check mark is solid black
}

@end

@interface BWAnchoredButtonCell : NSButtonCell
@end
@implementation BWAnchoredButtonCell
@end

@interface BWAnchoredPopUpButton : NSPopUpButton
@end
@implementation BWAnchoredPopUpButton

- (void)awakeFromNib
{
	[self setBordered:NO];
}

@end

@interface BWAnchoredPopUpButtonCell : NSPopUpButtonCell
@end
@implementation BWAnchoredPopUpButtonCell
@end
