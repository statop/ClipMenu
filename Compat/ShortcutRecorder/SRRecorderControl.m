#import "SRRecorderControl.h"
#import "PTKeyCodeTranslator.h"
#import <Carbon/Carbon.h>

#define kRecordableFlags (NSEventModifierFlagCommand | NSEventModifierFlagOption | NSEventModifierFlagControl | NSEventModifierFlagShift)
#define kClearWidth 20.0

static const NSUInteger flagMap[4][2] = {
	{ cmdKey,     NSEventModifierFlagCommand },
	{ optionKey,  NSEventModifierFlagOption },
	{ controlKey, NSEventModifierFlagControl },
	{ shiftKey,   NSEventModifierFlagShift },
};

static BOOL isFunctionKey(NSInteger code)
{
	switch (code) {
		case kVK_F1: case kVK_F2: case kVK_F3: case kVK_F4: case kVK_F5:
		case kVK_F6: case kVK_F7: case kVK_F8: case kVK_F9: case kVK_F10:
		case kVK_F11: case kVK_F12: case kVK_F13: case kVK_F14: case kVK_F15:
		case kVK_F16: case kVK_F17: case kVK_F18: case kVK_F19: case kVK_F20:
			return YES;
	}
	return NO;
}

static NSString *nameOfKey(NSInteger code)
{
	/* Keys that don't produce a printable character */
	static const struct { short code; NSString *name; } names[] = {
		{ kVK_Return, @"\u21a9" }, { kVK_Tab, @"\u21e5" }, { kVK_Space, @"Space" },
		{ kVK_Delete, @"\u232b" }, { kVK_ForwardDelete, @"\u2326" }, { kVK_Escape, @"\u238b" },
		{ kVK_ANSI_KeypadEnter, @"\u2305" }, { kVK_ANSI_KeypadClear, @"\u2327" }, { kVK_Help, @"Help" },
		{ kVK_Home, @"\u2196" }, { kVK_End, @"\u2198" }, { kVK_PageUp, @"\u21de" }, { kVK_PageDown, @"\u21df" },
		{ kVK_LeftArrow, @"\u2190" }, { kVK_RightArrow, @"\u2192" }, { kVK_UpArrow, @"\u2191" }, { kVK_DownArrow, @"\u2193" },
		{ kVK_F1, @"F1" }, { kVK_F2, @"F2" }, { kVK_F3, @"F3" }, { kVK_F4, @"F4" }, { kVK_F5, @"F5" },
		{ kVK_F6, @"F6" }, { kVK_F7, @"F7" }, { kVK_F8, @"F8" }, { kVK_F9, @"F9" }, { kVK_F10, @"F10" },
		{ kVK_F11, @"F11" }, { kVK_F12, @"F12" }, { kVK_F13, @"F13" }, { kVK_F14, @"F14" }, { kVK_F15, @"F15" },
		{ kVK_F16, @"F16" }, { kVK_F17, @"F17" }, { kVK_F18, @"F18" }, { kVK_F19, @"F19" }, { kVK_F20, @"F20" },
	};
	for (size_t i = 0; i < sizeof(names) / sizeof(names[0]); i++) {
		if (names[i].code == code) return names[i].name;
	}
	return [[[PTKeyCodeTranslator currentTranslator] translateKeyCode:code] uppercaseString];
}

@interface SRRecorderControl ()
- (void)_startRecording;
- (void)_stopRecording;
- (void)_commitKeyCombo:(KeyCombo)newCombo;
- (NSEvent *)_handleRecordingEvent:(NSEvent *)event;
@end

@implementation SRRecorderCell
@end

@implementation SRRecorderControl

+ (Class)cellClass
{
	return [SRRecorderCell class];
}

- (id)initWithFrame:(NSRect)frame
{
	self = [super initWithFrame:frame];
	if (self) {
		keyCombo.code = -1;
	}
	return self;
}

- (id)initWithCoder:(NSCoder *)coder
{
	self = [super initWithCoder:coder];
	if (self) {
		keyCombo.code = -1;
	}
	return self;
}

- (void)dealloc
{
	[self _stopRecording];
	[super dealloc];
}

#pragma mark Accessors

- (id)delegate { return delegate; }
- (void)setDelegate:(id)aDelegate { delegate = aDelegate; }
- (void)setAnimates:(BOOL)flag {}
- (KeyCombo)keyCombo { return keyCombo; }

- (void)setKeyCombo:(KeyCombo)aKeyCombo
{
	/* "No key" is saved as -1, which PrefsWindowController reads back as an unsigned 32-bit value. */
	if (aKeyCombo.code < 0 || aKeyCombo.code > 0xFFFF) {
		aKeyCombo.code = -1;
		aKeyCombo.flags = 0;
	}
	keyCombo = aKeyCombo;
	[self setNeedsDisplay:YES];
}

- (NSUInteger)carbonToCocoaFlags:(NSUInteger)carbonFlags
{
	NSUInteger result = 0;
	for (int i = 0; i < 4; i++) {
		if (carbonFlags & flagMap[i][0]) result |= flagMap[i][1];
	}
	return result;
}

- (NSUInteger)cocoaToCarbonFlags:(NSUInteger)cocoaFlags
{
	NSUInteger result = 0;
	for (int i = 0; i < 4; i++) {
		if (cocoaFlags & flagMap[i][1]) result |= flagMap[i][0];
	}
	return result;
}

#pragma mark Drawing

- (NSRect)_clearRect
{
	NSRect bounds = [self bounds];
	return NSMakeRect(NSMaxX(bounds) - kClearWidth, NSMinY(bounds), kClearWidth, NSHeight(bounds));
}

- (NSString *)_displayString
{
	if (recording) {
		return NSLocalizedString(@"Type shortcut", nil);
	}
	if (keyCombo.code < 0) {
		return NSLocalizedString(@"Click to record shortcut", nil);
	}
	NSMutableString *string = [NSMutableString string];
	if (keyCombo.flags & NSEventModifierFlagControl) [string appendString:@"\u2303"];
	if (keyCombo.flags & NSEventModifierFlagOption) [string appendString:@"\u2325"];
	if (keyCombo.flags & NSEventModifierFlagShift) [string appendString:@"\u21e7"];
	if (keyCombo.flags & NSEventModifierFlagCommand) [string appendString:@"\u2318"];
	[string appendString:nameOfKey(keyCombo.code)];
	return string;
}

- (void)drawRect:(NSRect)dirtyRect
{
	NSRect bounds = NSInsetRect([self bounds], 0.5, 0.5);
	CGFloat radius = NSHeight(bounds) / 2;
	NSBezierPath *path = [NSBezierPath bezierPathWithRoundedRect:bounds xRadius:radius yRadius:radius];
	[[NSColor controlBackgroundColor] set];
	[path fill];
	[(recording ? [NSColor keyboardFocusIndicatorColor] : [NSColor tertiaryLabelColor]) set];
	[path setLineWidth:(recording ? 2 : 1)];
	[path stroke];

	NSMutableParagraphStyle *style = [[[NSMutableParagraphStyle alloc] init] autorelease];
	[style setAlignment:NSTextAlignmentCenter];
	[style setLineBreakMode:NSLineBreakByTruncatingTail];
	BOOL isPlaceholder = (recording || keyCombo.code < 0);
	NSDictionary *attributes = [NSDictionary dictionaryWithObjectsAndKeys:
								[NSFont systemFontOfSize:[NSFont smallSystemFontSize]], NSFontAttributeName,
								(isPlaceholder ? [NSColor secondaryLabelColor] : [NSColor labelColor]), NSForegroundColorAttributeName,
								style, NSParagraphStyleAttributeName,
								nil];

	NSString *string = [self _displayString];
	NSRect textRect = NSInsetRect([self bounds], 6, 0);
	CGFloat height = [string sizeWithAttributes:attributes].height;
	textRect.origin.y += (NSHeight(textRect) - height) / 2;
	textRect.size.height = height;
	[string drawInRect:textRect withAttributes:attributes];

	if (!isPlaceholder) {
		NSRect clearRect = [self _clearRect];
		NSSize size = [@"\u00d7" sizeWithAttributes:attributes];
		[@"\u00d7" drawAtPoint:NSMakePoint(NSMidX(clearRect) - size.width / 2, NSMidY(clearRect) - size.height / 2)
				withAttributes:attributes];
	}
}

#pragma mark Recording

- (BOOL)acceptsFirstResponder { return YES; }

- (void)mouseDown:(NSEvent *)event
{
	NSPoint point = [self convertPoint:[event locationInWindow] fromView:nil];

	if (recording) {
		[self _stopRecording];
	}
	else if (keyCombo.code >= 0 && NSPointInRect(point, [self _clearRect])) {
		KeyCombo empty = { 0, -1 };
		[self _commitKeyCombo:empty];
	}
	else {
		[self _startRecording];
	}
}

- (BOOL)resignFirstResponder
{
	[self _stopRecording];
	return [super resignFirstResponder];
}

- (void)viewWillMoveToWindow:(NSWindow *)newWindow
{
	[self _stopRecording];
	[super viewWillMoveToWindow:newWindow];
}

- (void)_startRecording
{
	[[self window] makeFirstResponder:self];
	recording = YES;
	__block SRRecorderControl *blockSelf = self;	// not retained; the monitor is removed in -dealloc
	eventMonitor = [[NSEvent addLocalMonitorForEventsMatchingMask:NSEventMaskKeyDown
														  handler:^NSEvent *(NSEvent *event) {
		return [blockSelf _handleRecordingEvent:event];
	}] retain];
	[self setNeedsDisplay:YES];
}

- (void)_stopRecording
{
	if (eventMonitor) {
		[NSEvent removeMonitor:eventMonitor];
		[eventMonitor release], eventMonitor = nil;
	}
	recording = NO;
	[self setNeedsDisplay:YES];
}

- (NSEvent *)_handleRecordingEvent:(NSEvent *)event
{
	if ([event window] != [self window]) {
		return event;
	}

	KeyCombo newCombo;
	newCombo.code = [event keyCode];
	newCombo.flags = [event modifierFlags] & kRecordableFlags;

	if (newCombo.flags == 0) {
		if (newCombo.code == kVK_Escape) {
			[self _stopRecording];
			return nil;
		}
		if (newCombo.code == kVK_Delete || newCombo.code == kVK_ForwardDelete) {
			newCombo.code = -1;
			[self _commitKeyCombo:newCombo];
			return nil;
		}
	}

	/* PTHotKey refuses combos with no modifier; Shift alone would swallow ordinary typing. */
	NSUInteger strongFlags = newCombo.flags & ~(NSUInteger)NSEventModifierFlagShift;
	if (strongFlags == 0 && !(newCombo.flags && isFunctionKey(newCombo.code))) {
		NSBeep();
		return nil;
	}

	[self _commitKeyCombo:newCombo];
	return nil;
}

- (void)_commitKeyCombo:(KeyCombo)newCombo
{
	[self _stopRecording];
	/* PrefsWindowController re-registers hot keys only when the saved value changes */
	if (newCombo.code == keyCombo.code && newCombo.flags == keyCombo.flags) {
		return;
	}
	[self setKeyCombo:newCombo];
	if ([delegate respondsToSelector:@selector( shortcutRecorder:keyComboDidChange: )]) {
		[delegate shortcutRecorder:self keyComboDidChange:keyCombo];
	}
}

@end
