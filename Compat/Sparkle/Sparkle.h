//
//  No-op stand-in for Sparkle 1.x, which has no arm64 build.
//  ClipMenu's update feed is long gone, so nothing is ever fetched.
//

#import <Cocoa/Cocoa.h>

@interface SUUpdater : NSObject
+ (SUUpdater *)sharedUpdater;
- (NSDate *)lastUpdateCheckDate;	// bound in Preferences.xib
- (void)setFeedURL:(NSURL *)url;
- (void)setAutomaticallyChecksForUpdates:(BOOL)flag;
- (void)setUpdateCheckInterval:(NSTimeInterval)interval;
- (IBAction)checkForUpdates:(id)sender;
@end
