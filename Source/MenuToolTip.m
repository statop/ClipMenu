//
//  MenuToolTip.m
//  ClipMenu
//

#import "MenuToolTip.h"
#import <objc/runtime.h>

#define kDelay 0.8
#define kMaxTextWidth 320.0
#define kMaxTextHeight 400.0
#define kPadding 5.0

static char kTextKey;


@implementation MenuToolTip

+ (void)setText:(NSString *)text forMenuItem:(NSMenuItem *)item
{
	objc_setAssociatedObject(item, &kTextKey, text, OBJC_ASSOCIATION_COPY_NONATOMIC);
}

+ (NSString *)textForMenuItem:(NSMenuItem *)item
{
	return objc_getAssociatedObject(item, &kTextKey);
}

- (void)dealloc
{
	[self hide];
	[label release], label = nil;
	[panel release], panel = nil;
	[super dealloc];
}

- (void)scheduleForMenuItem:(NSMenuItem *)item
{
	[self hide];
	
	NSString *text = (item) ? [[self class] textForMenuItem:item] : nil;
	if ([text length] == 0) {
		return;
	}
	
	pendingText = [text copy];
	[self performSelector:@selector( _show )
			   withObject:nil
			   afterDelay:kDelay
				  inModes:[NSArray arrayWithObject:NSRunLoopCommonModes]];
}

- (void)hide
{
	[NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector( _show ) object:nil];
	[pendingText release], pendingText = nil;
	[panel orderOut:nil];
}

- (BOOL)isVisible
{
	return [panel isVisible];
}

- (void)_makePanel
{
	panel = [[NSPanel alloc] initWithContentRect:NSZeroRect
									   styleMask:(NSWindowStyleMaskBorderless | NSWindowStyleMaskNonactivatingPanel)
										 backing:NSBackingStoreBuffered
										   defer:YES];
	[panel setLevel:NSPopUpMenuWindowLevel + 1];
	[panel setIgnoresMouseEvents:YES];
	[panel setHidesOnDeactivate:NO];
	[panel setHasShadow:YES];
	[panel setOpaque:NO];
	[panel setBackgroundColor:[NSColor clearColor]];
	[panel setAnimationBehavior:NSWindowAnimationBehaviorNone];
	[panel setCollectionBehavior:(NSWindowCollectionBehaviorCanJoinAllSpaces
								  | NSWindowCollectionBehaviorFullScreenAuxiliary)];
	
	NSVisualEffectView *background = [[[NSVisualEffectView alloc] initWithFrame:NSZeroRect] autorelease];
	[background setMaterial:NSVisualEffectMaterialToolTip];
	[background setState:NSVisualEffectStateActive];
	[panel setContentView:background];
	
	label = [[NSTextField wrappingLabelWithString:@""] retain];
	[label setFont:[NSFont toolTipsFontOfSize:0]];
	[label setSelectable:NO];
	[background addSubview:label];
}

- (void)_show
{
	if (panel == nil) {
		[self _makePanel];
	}
	
	[label setStringValue:pendingText];
	NSSize size = [[label cell] cellSizeForBounds:NSMakeRect(0, 0, kMaxTextWidth, kMaxTextHeight)];
	size.width = ceil(size.width);
	size.height = MIN(ceil(size.height), kMaxTextHeight);
	[label setFrame:NSMakeRect(kPadding, kPadding, size.width, size.height)];
	size.width += kPadding * 2;
	size.height += kPadding * 2;
	
	/* Below the pointer, or above it when there's no room */
	NSPoint mouse = [NSEvent mouseLocation];
	NSRect visible = [[NSScreen mainScreen] visibleFrame];
	for (NSScreen *screen in [NSScreen screens]) {
		if (NSMouseInRect(mouse, [screen frame], NO)) {
			visible = [screen visibleFrame];
			break;
		}
	}
	
	NSRect frame = NSMakeRect(mouse.x + 4, mouse.y - 22 - size.height, size.width, size.height);
	if (NSMinY(frame) < NSMinY(visible)) {
		frame.origin.y = mouse.y + 12;
	}
	frame.origin.x = MAX(NSMinX(visible), MIN(NSMinX(frame), NSMaxX(visible) - size.width));
	
	[panel setFrame:frame display:YES];
	[panel orderFrontRegardless];
}

@end
