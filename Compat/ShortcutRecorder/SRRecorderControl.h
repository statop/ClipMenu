//
//  Minimal replacement for the parts of ShortcutRecorder 1.x that ClipMenu uses.
//  Click to record, Esc to cancel, Delete (or the x) to clear.
//

#import <Cocoa/Cocoa.h>

typedef struct _KeyCombo {
	NSUInteger flags;	// Cocoa modifier flags
	NSInteger code;		// virtual key code, -1 for none
} KeyCombo;

@interface SRRecorderControl : NSControl
{
	IBOutlet id delegate;
	KeyCombo keyCombo;
	BOOL recording;
	id eventMonitor;
}
- (id)delegate;
- (void)setDelegate:(id)aDelegate;
- (KeyCombo)keyCombo;
- (void)setKeyCombo:(KeyCombo)aKeyCombo;
- (void)setAnimates:(BOOL)flag;
- (NSUInteger)carbonToCocoaFlags:(NSUInteger)carbonFlags;
- (NSUInteger)cocoaToCarbonFlags:(NSUInteger)cocoaFlags;
@end

@interface SRRecorderCell : NSActionCell
@end

@interface NSObject (SRRecorderControlDelegate)
- (void)shortcutRecorder:(SRRecorderControl *)aRecorder keyComboDidChange:(KeyCombo)newKeyCombo;
@end
