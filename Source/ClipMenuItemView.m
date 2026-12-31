//
//  ClipMenuItemView.m
//  ClipMenu
//

#import "ClipMenuItemView.h"
#import <Carbon/Carbon.h>

#define kMinHeight 24.0
#define kVerticalPadding 3.0
#define kSideMargin 14.0
#define kImageGap 6.0
#define kKeyWidth 34.0
#define kDeleteSize 16.0
#define kDeleteGap 8.0
#define kDeleteMargin 12.0
#define kSelectionInset 5.0
#define kSelectionRadius 5.0


@implementation ClipMenuItemView

@synthesize highlighted;

- (NSDictionary *)_titleAttributes
{
	NSFont *font = nil;
	NSAttributedString *attributedTitle = [menuItem attributedTitle];
	if ([attributedTitle length] > 0) {
		font = [attributedTitle attribute:NSFontAttributeName atIndex:0 effectiveRange:NULL];
	}
	if (font == nil) {
		font = [NSFont menuFontOfSize:0];
	}
	
	NSMutableParagraphStyle *style = [[[NSMutableParagraphStyle alloc] init] autorelease];
	[style setLineBreakMode:NSLineBreakByTruncatingTail];
	
	return [NSDictionary dictionaryWithObjectsAndKeys:
			font, NSFontAttributeName,
			(highlighted ? [NSColor selectedMenuItemTextColor] : [NSColor labelColor]), NSForegroundColorAttributeName,
			style, NSParagraphStyleAttributeName,
			nil];
}

- (id)initWithMenuItem:(NSMenuItem *)anItem shortcut:(NSString *)aShortcut delegate:(id <ClipMenuItemViewDelegate>)aDelegate
{
	self = [super initWithFrame:NSZeroRect];
	if (self) {
		menuItem = anItem;
		delegate = aDelegate;
		shortcut = [aShortcut copy];
		
		NSSize titleSize = [[menuItem title] sizeWithAttributes:[self _titleAttributes]];
		NSSize imageSize = [[menuItem image] size];
		CGFloat width = kSideMargin + ceil(titleSize.width) + kDeleteGap + kDeleteSize + kDeleteMargin;
		if ([menuItem image]) {
			width += imageSize.width + kImageGap;
		}
		if ([shortcut length] > 0) {
			width += kKeyWidth;
		}
		CGFloat height = MAX(kMinHeight, ceil(MAX(titleSize.height, imageSize.height)) + kVerticalPadding * 2);
		
		[self setFrameSize:NSMakeSize(width, height)];
		[self setAutoresizingMask:NSViewWidthSizable];
	}
	return self;
}

- (void)dealloc
{
	[deleteTrackingArea release], deleteTrackingArea = nil;
	[shortcut release], shortcut = nil;
	[super dealloc];
}

- (void)setHighlighted:(BOOL)flag
{
	highlighted = flag;
	if (flag) {
		[[self window] makeFirstResponder:self];
	}
	else {
		mouseOverDelete = NO;
	}
	[self setNeedsDisplay:YES];
}

- (NSRect)deleteButtonRect
{
	NSRect bounds = [self bounds];
	return NSMakeRect(NSMaxX(bounds) - kDeleteMargin - kDeleteSize,
					  floor(NSMidY(bounds) - kDeleteSize / 2),
					  kDeleteSize, kDeleteSize);
}

#pragma mark Drawing

- (void)drawRect:(NSRect)dirtyRect
{
	NSRect bounds = [self bounds];
	NSRect deleteRect = [self deleteButtonRect];
	NSDictionary *attributes = [self _titleAttributes];
	
	if (highlighted) {
		[[NSColor selectedContentBackgroundColor] set];
		[[NSBezierPath bezierPathWithRoundedRect:NSInsetRect(bounds, kSelectionInset, 0)
										 xRadius:kSelectionRadius
										 yRadius:kSelectionRadius] fill];
	}
	
	CGFloat x = kSideMargin;
	NSImage *image = [menuItem image];
	if (image) {
		NSSize size = [image size];
		[image drawInRect:NSMakeRect(x, floor(NSMidY(bounds) - size.height / 2), size.width, size.height)
				 fromRect:NSZeroRect
				operation:NSCompositingOperationSourceOver
				 fraction:1.0
		   respectFlipped:YES
					hints:nil];
		x += size.width + kImageGap;
	}
	
	CGFloat right = NSMinX(deleteRect) - kDeleteGap;
	if ([shortcut length] > 0) {
		NSString *key = [@"\u2318" stringByAppendingString:shortcut];
		NSSize size = [key sizeWithAttributes:attributes];
		right -= kKeyWidth;
		[key drawAtPoint:NSMakePoint(right + kKeyWidth - size.width, NSMidY(bounds) - size.height / 2)
		  withAttributes:attributes];
	}
	
	NSString *title = [menuItem title];
	CGFloat height = ceil([title sizeWithAttributes:attributes].height);
	[title drawInRect:NSMakeRect(x, floor(NSMidY(bounds) - height / 2), right - x, height)
	   withAttributes:attributes];
	
	if (highlighted) {
		NSColor *color = [NSColor selectedMenuItemTextColor];
		if (mouseOverDelete) {
			[[color colorWithAlphaComponent:0.3] set];
			[[NSBezierPath bezierPathWithOvalInRect:deleteRect] fill];
		}
		
		NSRect cross = NSInsetRect(deleteRect, 5, 5);
		NSBezierPath *path = [NSBezierPath bezierPath];
		[path moveToPoint:NSMakePoint(NSMinX(cross), NSMinY(cross))];
		[path lineToPoint:NSMakePoint(NSMaxX(cross), NSMaxY(cross))];
		[path moveToPoint:NSMakePoint(NSMinX(cross), NSMaxY(cross))];
		[path lineToPoint:NSMakePoint(NSMaxX(cross), NSMinY(cross))];
		[path setLineWidth:1.5];
		[path setLineCapStyle:NSLineCapStyleRound];
		[color set];
		[path stroke];
	}
}

#pragma mark Keyboard

- (BOOL)acceptsFirstResponder { return YES; }

/* AppKit doesn't choose items that have a view when Return is pressed, but sends the key here */
- (void)keyDown:(NSEvent *)event
{
	if (highlighted) {
		switch ([event keyCode]) {
			case kVK_Return:
			case kVK_ANSI_KeypadEnter:
			case kVK_Space:
				[delegate clipMenuItemView:self didSelectWithEvent:event];
				return;
			case kVK_Delete:
				if ([event modifierFlags] & NSEventModifierFlagCommand) {
					[delegate clipMenuItemViewDidClickDelete:self];
					return;
				}
				break;
		}
	}
	[super keyDown:event];
}

#pragma mark Mouse

- (void)updateTrackingAreas
{
	[super updateTrackingAreas];
	if (deleteTrackingArea) {
		[self removeTrackingArea:deleteTrackingArea];
		[deleteTrackingArea release];
	}
	deleteTrackingArea = [[NSTrackingArea alloc] initWithRect:[self deleteButtonRect]
													  options:(NSTrackingMouseEnteredAndExited | NSTrackingActiveAlways)
														owner:self
													 userInfo:nil];
	[self addTrackingArea:deleteTrackingArea];
}

- (void)mouseEntered:(NSEvent *)event
{
	mouseOverDelete = YES;
	[self setNeedsDisplay:YES];
}

- (void)mouseExited:(NSEvent *)event
{
	mouseOverDelete = NO;
	[self setNeedsDisplay:YES];
}

- (BOOL)acceptsFirstMouse:(NSEvent *)event
{
	return YES;
}

- (void)mouseDown:(NSEvent *)event {}
- (void)rightMouseDown:(NSEvent *)event {}

- (void)mouseUp:(NSEvent *)event
{
	NSPoint point = [self convertPoint:[event locationInWindow] fromView:nil];
	if (!NSPointInRect(point, [self bounds])) {
		return;
	}
	
	/* A little slack, so a near miss doesn't select the clip instead */
	if (NSPointInRect(point, NSInsetRect([self deleteButtonRect], -4, -4))) {
		[delegate clipMenuItemViewDidClickDelete:self];
	}
	else {
		[delegate clipMenuItemView:self didSelectWithEvent:event];
	}
}

- (void)rightMouseUp:(NSEvent *)event
{
	NSPoint point = [self convertPoint:[event locationInWindow] fromView:nil];
	if (NSPointInRect(point, [self bounds])) {
		[delegate clipMenuItemView:self didSelectWithEvent:event];
	}
}

#pragma mark Accessibility

- (BOOL)isAccessibilityElement { return YES; }
- (NSAccessibilityRole)accessibilityRole { return NSAccessibilityMenuItemRole; }
- (NSString *)accessibilityLabel { return [menuItem title]; }

- (BOOL)accessibilityPerformPress
{
	[delegate clipMenuItemView:self didSelectWithEvent:nil];
	return YES;
}

- (BOOL)accessibilityPerformDelete
{
	[delegate clipMenuItemViewDidClickDelete:self];
	return YES;
}

@end
